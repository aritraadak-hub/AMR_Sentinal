-- =============================================================================
-- AMR Sentinel — Migration 0007 (DRAFT): Dataset & Reference Publishing RPCs
-- =============================================================================
-- Purpose:
--   Completes Decision D1 (deferred from Migration 0006) so verified
--   observations approved by curator + admin can actually surface through
--   `public.published_surveillance_observations` and
--   `public.published_resistance_observations`, which require:
--     - datasets.is_published = true AND datasets.status = 'published'
--     - data_sources.is_published = true
--     - countries.is_published = true
--     - organisms.is_published = true
--     - antibiotics.is_published = true
--     - (regions.id IS NULL OR regions.is_published = true)
--
-- Depends on:
--   - Migrations 0001–0005 (core schema & views)
--   - Migration 0006 (public.has_role, public.has_any_role, public.audit_events)
--
-- Safety:
--   - DRAFT ONLY — DO NOT EXECUTE AUTOMATICALLY without Gate G2/G4 approval.
--   - Every mutating RPC is admin-only, validates non-blank rationale (>= 5 chars),
--     uses SECURITY DEFINER with SET search_path = '', revokes EXECUTE from
--     PUBLIC/anon, and appends an immutable row to public.audit_events.
-- =============================================================================

BEGIN;

-- -----------------------------------------------------------------------------
-- 1. admin_set_reference_publication
--    Publishes or unpublishes one allow-listed reference row with audit log.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_set_reference_publication(
  p_table text,
  p_id uuid,
  p_publish boolean,
  p_rationale text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id uuid := auth.uid();
  v_rationale text;
  v_prev boolean;
  v_table text;
BEGIN
  IF v_actor_id IS NULL OR NOT public.has_role('admin') THEN
    RAISE EXCEPTION 'Only admin accounts may publish or unpublish reference records.'
      USING ERRCODE = '42501';
  END IF;

  v_table := pg_catalog.lower(pg_catalog.btrim(COALESCE(p_table, '')));
  IF v_table NOT IN ('countries', 'regions', 'organisms', 'antibiotics', 'data_sources') THEN
    RAISE EXCEPTION 'Unsupported reference table "%". Allowed: countries, regions, organisms, antibiotics, data_sources.', v_table
      USING ERRCODE = '22023';
  END IF;

  IF p_id IS NULL THEN
    RAISE EXCEPTION 'Reference record id is required.'
      USING ERRCODE = '22023';
  END IF;

  IF p_publish IS NULL THEN
    RAISE EXCEPTION 'p_publish boolean flag is required.'
      USING ERRCODE = '22023';
  END IF;

  v_rationale := pg_catalog.btrim(COALESCE(p_rationale, ''));
  IF pg_catalog.char_length(v_rationale) < 5 THEN
    RAISE EXCEPTION 'Rationale must be at least 5 non-whitespace characters.'
      USING ERRCODE = '22023';
  END IF;

  EXECUTE pg_catalog.format(
    'SELECT t.is_published FROM public.%I AS t WHERE t.id = $1 FOR UPDATE',
    v_table
  )
  INTO v_prev
  USING p_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Reference record % not found in public.%', p_id, v_table
      USING ERRCODE = 'P0002';
  END IF;

  IF v_prev = p_publish THEN
    RETURN pg_catalog.jsonb_build_object(
      'table', v_table,
      'id', p_id,
      'is_published', p_publish,
      'changed', false
    );
  END IF;

  EXECUTE pg_catalog.format(
    'UPDATE public.%I SET is_published = $1 WHERE id = $2',
    v_table
  )
  USING p_publish, p_id;

  INSERT INTO public.audit_events (
    actor_id,
    entity_type,
    entity_id,
    action,
    previous_state,
    next_state,
    rationale
  )
  VALUES (
    v_actor_id,
    'reference',
    v_table || ':' || p_id::text,
    CASE WHEN p_publish THEN 'admin_publish_reference' ELSE 'admin_unpublish_reference' END,
    pg_catalog.jsonb_build_object('table', v_table, 'is_published', v_prev),
    pg_catalog.jsonb_build_object('table', v_table, 'is_published', p_publish),
    v_rationale
  );

  RETURN pg_catalog.jsonb_build_object(
    'table', v_table,
    'id', p_id,
    'is_published', p_publish,
    'changed', true
  );
END;
$$;

REVOKE ALL ON FUNCTION public.admin_set_reference_publication(text, uuid, boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_set_reference_publication(text, uuid, boolean, text) TO authenticated;

-- -----------------------------------------------------------------------------
-- 2. admin_set_dataset_publication
--    Publishes or unpublishes one dataset while keeping datasets_publish_consistency
--    (is_published = true => status = 'published' AND published_at IS NOT NULL).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_set_dataset_publication(
  p_dataset_id uuid,
  p_publish boolean,
  p_rationale text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id uuid := auth.uid();
  v_rationale text;
  v_prev_pub boolean;
  v_prev_status text;
  v_prev_published_at timestamptz;
  v_next_status text;
  v_next_published_at timestamptz;
  v_source_published boolean;
  v_verified_obs integer;
BEGIN
  IF v_actor_id IS NULL OR NOT public.has_role('admin') THEN
    RAISE EXCEPTION 'Only admin accounts may publish or unpublish datasets.'
      USING ERRCODE = '42501';
  END IF;

  IF p_dataset_id IS NULL OR p_publish IS NULL THEN
    RAISE EXCEPTION 'Dataset id and p_publish boolean flag are required.'
      USING ERRCODE = '22023';
  END IF;

  v_rationale := pg_catalog.btrim(COALESCE(p_rationale, ''));
  IF pg_catalog.char_length(v_rationale) < 5 THEN
    RAISE EXCEPTION 'Rationale must be at least 5 non-whitespace characters.'
      USING ERRCODE = '22023';
  END IF;

  SELECT d.is_published, d.status, d.published_at, ds.is_published
  INTO v_prev_pub, v_prev_status, v_prev_published_at, v_source_published
  FROM public.datasets AS d
  INNER JOIN public.data_sources AS ds ON ds.id = d.data_source_id
  WHERE d.id = p_dataset_id
  FOR UPDATE OF d;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Dataset % not found.', p_dataset_id
      USING ERRCODE = 'P0002';
  END IF;

  IF p_publish = true THEN
    IF NOT v_source_published THEN
      RAISE EXCEPTION 'Cannot publish dataset while its parent data_source is unpublished.'
        USING ERRCODE = '22023';
    END IF;

    SELECT pg_catalog.count(*)
    INTO v_verified_obs
    FROM public.resistance_observations AS ro
    WHERE ro.dataset_id = p_dataset_id
      AND ro.data_quality_status = 'verified'
      AND ro.publication_eligible = true
      AND ro.is_published = true;

    IF v_verified_obs = 0 THEN
      RAISE EXCEPTION 'Cannot publish dataset with zero verified, publication-eligible published observations.'
        USING ERRCODE = '22023';
    END IF;

    v_next_status := 'published';
    v_next_published_at := COALESCE(v_prev_published_at, pg_catalog.timezone('utc', pg_catalog.now()));
  ELSE
    v_next_status := CASE WHEN v_prev_status = 'published' THEN 'validated' ELSE v_prev_status END;
    v_next_published_at := v_prev_published_at;
  END IF;

  IF v_prev_pub = p_publish AND v_prev_status = v_next_status THEN
    RETURN pg_catalog.jsonb_build_object(
      'dataset_id', p_dataset_id,
      'is_published', p_publish,
      'status', v_next_status,
      'changed', false
    );
  END IF;

  UPDATE public.datasets
  SET is_published = p_publish,
      status = v_next_status,
      published_at = v_next_published_at
  WHERE id = p_dataset_id;

  INSERT INTO public.audit_events (
    actor_id,
    entity_type,
    entity_id,
    action,
    previous_state,
    next_state,
    rationale
  )
  VALUES (
    v_actor_id,
    'dataset',
    p_dataset_id::text,
    CASE WHEN p_publish THEN 'admin_publish_dataset' ELSE 'admin_unpublish_dataset' END,
    pg_catalog.jsonb_build_object('is_published', v_prev_pub, 'status', v_prev_status),
    pg_catalog.jsonb_build_object('is_published', p_publish, 'status', v_next_status),
    v_rationale
  );

  RETURN pg_catalog.jsonb_build_object(
    'dataset_id', p_dataset_id,
    'is_published', p_publish,
    'status', v_next_status,
    'changed', true
  );
END;
$$;

REVOKE ALL ON FUNCTION public.admin_set_dataset_publication(uuid, boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_set_dataset_publication(uuid, boolean, text) TO authenticated;

-- -----------------------------------------------------------------------------
-- 3. review_dataset_publish_readiness
--    Read-only checker for curators & admins listing any unpublished parent or
--    reference rows blocking observations from appearing in public views.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.review_dataset_publish_readiness(
  p_dataset_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_dataset_pub boolean;
  v_dataset_status text;
  v_source_pub boolean;
  v_obs_total integer;
  v_obs_verified_pub integer;
  v_unpub_countries integer;
  v_unpub_organisms integer;
  v_unpub_antibiotics integer;
  v_unpub_regions integer;
BEGIN
  IF auth.uid() IS NULL OR NOT public.has_any_role(ARRAY['curator', 'admin']) THEN
    RAISE EXCEPTION 'Only curator or admin accounts may inspect dataset publish readiness.'
      USING ERRCODE = '42501';
  END IF;

  SELECT d.is_published, d.status, ds.is_published
  INTO v_dataset_pub, v_dataset_status, v_source_pub
  FROM public.datasets AS d
  INNER JOIN public.data_sources AS ds ON ds.id = d.data_source_id
  WHERE d.id = p_dataset_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Dataset % not found.', p_dataset_id
      USING ERRCODE = 'P0002';
  END IF;

  SELECT
    pg_catalog.count(*),
    pg_catalog.count(*) FILTER (
      WHERE ro.is_published = true
        AND ro.publication_eligible = true
        AND ro.data_quality_status = 'verified'
        AND ro.reported_measure_type IS NOT NULL
    ),
    pg_catalog.count(DISTINCT ro.country_id) FILTER (WHERE c.is_published = false),
    pg_catalog.count(DISTINCT ro.organism_id) FILTER (WHERE o.is_published = false),
    pg_catalog.count(DISTINCT ro.antibiotic_id) FILTER (WHERE a.is_published = false),
    pg_catalog.count(DISTINCT c.region_id) FILTER (WHERE r.id IS NOT NULL AND r.is_published = false)
  INTO
    v_obs_total,
    v_obs_verified_pub,
    v_unpub_countries,
    v_unpub_organisms,
    v_unpub_antibiotics,
    v_unpub_regions
  FROM public.resistance_observations AS ro
  INNER JOIN public.countries AS c ON c.id = ro.country_id
  LEFT JOIN public.regions AS r ON r.id = c.region_id
  INNER JOIN public.organisms AS o ON o.id = ro.organism_id
  INNER JOIN public.antibiotics AS a ON a.id = ro.antibiotic_id
  WHERE ro.dataset_id = p_dataset_id;

  RETURN pg_catalog.jsonb_build_object(
    'dataset_id', p_dataset_id,
    'dataset_is_published', v_dataset_pub,
    'dataset_status', v_dataset_status,
    'data_source_is_published', v_source_pub,
    'observations_total', v_obs_total,
    'observations_verified_published', v_obs_verified_pub,
    'unpublished_countries', v_unpub_countries,
    'unpublished_organisms', v_unpub_organisms,
    'unpublished_antibiotics', v_unpub_antibiotics,
    'unpublished_regions', v_unpub_regions,
    'ready_for_public_view', (
      v_dataset_pub
      AND v_dataset_status = 'published'
      AND v_source_pub
      AND v_obs_verified_pub > 0
      AND v_unpub_countries = 0
      AND v_unpub_organisms = 0
      AND v_unpub_antibiotics = 0
      AND v_unpub_regions = 0
    )
  );
END;
$$;

REVOKE ALL ON FUNCTION public.review_dataset_publish_readiness(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.review_dataset_publish_readiness(uuid) TO authenticated;

NOTIFY pgrst, 'reload schema';

COMMIT;

-- =============================================================================
-- NON-DESTRUCTIVE ROLLBACK REFERENCE (COMMENTED ONLY — NEVER AUTO-EXECUTE)
-- =============================================================================
-- BEGIN;
--   DROP FUNCTION IF EXISTS public.review_dataset_publish_readiness(uuid);
--   DROP FUNCTION IF EXISTS public.admin_set_dataset_publication(uuid, boolean, text);
--   DROP FUNCTION IF EXISTS public.admin_set_reference_publication(text, uuid, boolean, text);
--   NOTIFY pgrst, 'reload schema';
-- COMMIT;
-- =============================================================================
