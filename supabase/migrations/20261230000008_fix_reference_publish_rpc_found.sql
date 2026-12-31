-- =============================================================================
-- AMR Sentinel — Migration 0008: Fix PL/pgSQL FOUND check in
-- public.admin_set_reference_publication()
-- =============================================================================
-- Root cause:
--   In PostgreSQL PL/pgSQL, `EXECUTE ... INTO` does NOT set the `FOUND`
--   variable, leaving `FOUND = false` and causing spurious `P0002: Reference
--   record not found in public.countries` errors even when the row exists.
--
-- Fix:
--   Use `EXECUTE ... INTO STRICT v_prev` with an explicit `EXCEPTION WHEN
--   no_data_found` handler raising `P0002`. Preserves SECURITY DEFINER,
--   empty search_path, PUBLIC/anon revokes, admin-only authorization,
--   rationale validation, and immutable audit_events logging.
--
-- Safety:
--   - Idempotent (`CREATE OR REPLACE FUNCTION`).
--   - Modifies ZERO tables, ZERO reference records, and ZERO observations.
--   - Do NOT rerun Migrations 0001–0007.
-- =============================================================================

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

  BEGIN
    EXECUTE pg_catalog.format(
      'SELECT t.is_published FROM public.%I AS t WHERE t.id = $1 FOR UPDATE',
      v_table
    )
    INTO STRICT v_prev
    USING p_id;
  EXCEPTION
    WHEN no_data_found THEN
      RAISE EXCEPTION 'Reference record % not found in public.%', p_id, v_table
        USING ERRCODE = 'P0002';
  END;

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

NOTIFY pgrst, 'reload schema';
