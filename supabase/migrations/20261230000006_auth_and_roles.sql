-- =============================================================================
-- AMR Sentinel — Migration 0006: Authentication, RBAC & Audit Trail
-- =============================================================================
-- Status: DRAFT ONLY — PENDING GATE G2 QUALIFIED HUMAN REVIEW.
--         DO NOT EXECUTE AUTOMATICALLY.
--
-- Scope (Approved Baseline: D1–D8 & HD-1–HD-5):
--   1. New RLS-protected tables in public:
--        - public.user_profiles (1:1 with auth.users; reuses public.set_updated_at())
--        - public.user_roles    (researcher | curator | admin; mock viewer excluded per D8)
--        - public.audit_events  (append-only governance & curation audit trail)
--   2. Non-recursive SECURITY DEFINER role helpers (search_path = ''):
--        - public.has_role(text)
--        - public.has_any_role(text[])
--   3. Safe auth.users profile trigger (D3 — NEVER assigns roles):
--        - public.handle_new_auth_user()
--        - TRIGGER on_auth_user_created AFTER INSERT ON auth.users
--   4. Audited SECURITY DEFINER RPCs (search_path = '', PUBLIC/anon revoked):
--        - public.curator_review_observation(...)      (D2 — never touches is_published)
--        - public.admin_set_observation_publication(...) (D2 — single-row, obs_publication_gate)
--        - public.admin_set_user_role(...)             (D5 — FOR UPDATE last-admin guard)
--   5. Additive permissive SELECT policies on existing 7 AMR/reference tables
--      for authenticated curator/admin staging access ONLY.
--
-- Explicitly Out of Scope (Deferred):
--   - Dataset & reference publishing RPCs (D1).
--   - Bulk observation publishing (D2).
--   - Mandatory admin TOTP MFA enforcement (D7 — Phase 8).
--   - Initial admin account provisioning (HD-2 — manual Gate G3 bootstrap).
--
-- Safety Guarantees:
--   - Single atomic transaction (BEGIN ... COMMIT).
--   - Zero modifications to Migrations 0001–0005.
--   - Zero INSERT/UPDATE/DELETE/TRUNCATE/DDL on existing 7 AMR/reference tables.
--   - Zero credentials, emails, or real UUIDs embedded.
--   - All 164 staged 2023 pilot observations remain pending, ineligible, unpublished.
--   - Note on published_* views: Both security_invoker views retain their
--     is_published = true WHERE filters, so curator/admin continue to see 0 rows
--     in published_* views while querying base tables for unpublished staging rows.
--
-- Design Decisions Applied (Reviewer Defaults — Confirm at Gate G2):
--   - user_roles composite PK permits multi-role assignments (app precedence:
--     admin > curator > researcher).
--   - curator_review_observation() requires explicit non-null p_publication_eligible
--     boolean (no silent auto-reset) and rejects downgrades on published rows.
--   - admin_set_user_role() allows self-demotion ONLY when >= 2 admins exist (D5).
--   - No-op RPC calls return changed = false without writing duplicate audit_events.
--   - handle_new_auth_user() checks display_name -> full_name -> 'AMR Researcher'
--     and NEVER copies raw email into public.user_profiles.display_name.
-- =============================================================================

BEGIN;

-- -----------------------------------------------------------------------------
-- 1. Tables (public.user_profiles, public.user_roles, public.audit_events)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.user_profiles (
  user_id uuid PRIMARY KEY
    REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name text NOT NULL
    CONSTRAINT user_profiles_display_name_check
    CHECK (pg_catalog.btrim(display_name) <> '' AND pg_catalog.char_length(display_name) <= 100),
  institution text NULL
    CONSTRAINT user_profiles_institution_check
    CHECK (institution IS NULL OR pg_catalog.char_length(institution) <= 160),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.timezone('utc', pg_catalog.now()),
  updated_at timestamptz NOT NULL DEFAULT pg_catalog.timezone('utc', pg_catalog.now())
);

COMMENT ON TABLE public.user_profiles IS
  'Non-sensitive researcher/curator profile metadata linked 1:1 with auth.users. Emails and credentials remain exclusively in auth.users.';

CREATE TABLE IF NOT EXISTS public.user_roles (
  user_id uuid NOT NULL
    REFERENCES auth.users(id) ON DELETE CASCADE,
  role text NOT NULL
    CONSTRAINT user_roles_role_check
    CHECK (role IN ('researcher', 'curator', 'admin')),
  granted_by uuid NULL
    REFERENCES auth.users(id) ON DELETE SET NULL,
  granted_at timestamptz NOT NULL DEFAULT pg_catalog.timezone('utc', pg_catalog.now()),
  PRIMARY KEY (user_id, role)
);

COMMENT ON TABLE public.user_roles IS
  'Explicit RBAC role assignments (researcher, curator, admin). Composite PK allows multi-role membership; mutations restricted strictly to admin_set_user_role().';

CREATE TABLE IF NOT EXISTS public.audit_events (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  actor_id uuid NULL
    REFERENCES auth.users(id) ON DELETE SET NULL,
  entity_type text NOT NULL
    CONSTRAINT audit_events_entity_type_check
    CHECK (entity_type IN ('observation', 'dataset', 'reference', 'user_role', 'user_profile')),
  entity_id text NOT NULL
    CONSTRAINT audit_events_entity_id_not_blank
    CHECK (pg_catalog.btrim(entity_id) <> ''),
  action text NOT NULL
    CONSTRAINT audit_events_action_not_blank
    CHECK (pg_catalog.btrim(action) <> ''),
  previous_state jsonb NULL
    CONSTRAINT audit_events_previous_state_object
    CHECK (previous_state IS NULL OR pg_catalog.jsonb_typeof(previous_state) = 'object'),
  next_state jsonb NOT NULL
    CONSTRAINT audit_events_next_state_object
    CHECK (pg_catalog.jsonb_typeof(next_state) = 'object'),
  rationale text NOT NULL
    CONSTRAINT audit_events_rationale_min_length
    CHECK (pg_catalog.char_length(pg_catalog.btrim(rationale)) >= 5),
  created_at timestamptz NOT NULL DEFAULT pg_catalog.timezone('utc', pg_catalog.now())
);

COMMENT ON TABLE public.audit_events IS
  'Append-only audit trail recording curation transitions, publication toggles, role grants/revocations, and manual initial admin bootstrap. Inserts occur exclusively inside SECURITY DEFINER RPCs (or manual Gate G3 bootstrap SQL).';

-- -----------------------------------------------------------------------------
-- 2. Indexes & updated_at Trigger (reuses public.set_updated_at() from Migration 0004)
-- -----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_user_roles_role
  ON public.user_roles (role);

CREATE INDEX IF NOT EXISTS idx_audit_events_entity
  ON public.audit_events (entity_type, entity_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_audit_events_actor
  ON public.audit_events (actor_id, created_at DESC);

DROP TRIGGER IF EXISTS trg_user_profiles_set_updated_at ON public.user_profiles;
CREATE TRIGGER trg_user_profiles_set_updated_at
  BEFORE UPDATE ON public.user_profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- -----------------------------------------------------------------------------
-- 3. Enable RLS & Harden Table Privileges (Least Privilege)
-- -----------------------------------------------------------------------------
ALTER TABLE public.user_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_events ENABLE ROW LEVEL SECURITY;

-- Ensure anon has zero access to any new auth/RBAC/audit table
REVOKE ALL ON TABLE
  public.user_profiles,
  public.user_roles,
  public.audit_events
FROM PUBLIC, anon, authenticated;

-- user_profiles: SELECT + column-scoped UPDATE (cannot alter user_id or created_at)
GRANT SELECT, UPDATE (display_name, institution)
  ON TABLE public.user_profiles
  TO authenticated;

-- user_roles & audit_events: read-only SELECT (all writes via SECURITY DEFINER RPCs)
GRANT SELECT
  ON TABLE public.user_roles, public.audit_events
  TO authenticated;

-- -----------------------------------------------------------------------------
-- 4. Non-Recursive Role Helpers (SECURITY DEFINER, search_path = '')
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.has_role(p_role text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    auth.uid() IS NOT NULL
    AND p_role IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.user_roles AS ur
      WHERE ur.user_id = auth.uid()
        AND ur.role = p_role
    );
$$;

CREATE OR REPLACE FUNCTION public.has_any_role(p_roles text[])
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    auth.uid() IS NOT NULL
    AND p_roles IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.user_roles AS ur
      WHERE ur.user_id = auth.uid()
        AND ur.role = ANY (p_roles)
    );
$$;

REVOKE ALL ON FUNCTION public.has_role(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_role(text) TO authenticated;

REVOKE ALL ON FUNCTION public.has_any_role(text[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_any_role(text[]) TO authenticated;

-- -----------------------------------------------------------------------------
-- 5. RLS Policies on New Tables
-- -----------------------------------------------------------------------------
-- user_profiles
DROP POLICY IF EXISTS user_profiles_select_own ON public.user_profiles;
CREATE POLICY user_profiles_select_own
  ON public.user_profiles
  FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS user_profiles_select_admin ON public.user_profiles;
CREATE POLICY user_profiles_select_admin
  ON public.user_profiles
  FOR SELECT
  TO authenticated
  USING (public.has_role('admin'));

DROP POLICY IF EXISTS user_profiles_update_own ON public.user_profiles;
CREATE POLICY user_profiles_update_own
  ON public.user_profiles
  FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- user_roles (zero direct INSERT/UPDATE/DELETE policies)
DROP POLICY IF EXISTS user_roles_select_own ON public.user_roles;
CREATE POLICY user_roles_select_own
  ON public.user_roles
  FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS user_roles_select_admin ON public.user_roles;
CREATE POLICY user_roles_select_admin
  ON public.user_roles
  FOR SELECT
  TO authenticated
  USING (public.has_role('admin'));

-- audit_events (D4 & HD-1: curator reads scientific data events only)
DROP POLICY IF EXISTS audit_events_select_admin ON public.audit_events;
CREATE POLICY audit_events_select_admin
  ON public.audit_events
  FOR SELECT
  TO authenticated
  USING (public.has_role('admin'));

DROP POLICY IF EXISTS audit_events_select_curator_data ON public.audit_events;
CREATE POLICY audit_events_select_curator_data
  ON public.audit_events
  FOR SELECT
  TO authenticated
  USING (
    public.has_role('curator')
    AND entity_type IN ('observation', 'dataset', 'reference')
  );

-- -----------------------------------------------------------------------------
-- 6. Additive Permissive SELECT Policies on Existing 7 AMR/Reference Tables
--    Grants curator/admin staging visibility ONLY. All existing write revokes
--    and published-only policies for anon/researcher remain untouched.
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS regions_select_staging_roles ON public.regions;
CREATE POLICY regions_select_staging_roles
  ON public.regions
  FOR SELECT
  TO authenticated
  USING (public.has_any_role(ARRAY['curator', 'admin']));

DROP POLICY IF EXISTS countries_select_staging_roles ON public.countries;
CREATE POLICY countries_select_staging_roles
  ON public.countries
  FOR SELECT
  TO authenticated
  USING (public.has_any_role(ARRAY['curator', 'admin']));

DROP POLICY IF EXISTS organisms_select_staging_roles ON public.organisms;
CREATE POLICY organisms_select_staging_roles
  ON public.organisms
  FOR SELECT
  TO authenticated
  USING (public.has_any_role(ARRAY['curator', 'admin']));

DROP POLICY IF EXISTS antibiotics_select_staging_roles ON public.antibiotics;
CREATE POLICY antibiotics_select_staging_roles
  ON public.antibiotics
  FOR SELECT
  TO authenticated
  USING (public.has_any_role(ARRAY['curator', 'admin']));

DROP POLICY IF EXISTS data_sources_select_staging_roles ON public.data_sources;
CREATE POLICY data_sources_select_staging_roles
  ON public.data_sources
  FOR SELECT
  TO authenticated
  USING (public.has_any_role(ARRAY['curator', 'admin']));

DROP POLICY IF EXISTS datasets_select_staging_roles ON public.datasets;
CREATE POLICY datasets_select_staging_roles
  ON public.datasets
  FOR SELECT
  TO authenticated
  USING (public.has_any_role(ARRAY['curator', 'admin']));

DROP POLICY IF EXISTS resistance_observations_select_staging_roles ON public.resistance_observations;
CREATE POLICY resistance_observations_select_staging_roles
  ON public.resistance_observations
  FOR SELECT
  TO authenticated
  USING (public.has_any_role(ARRAY['curator', 'admin']));

-- -----------------------------------------------------------------------------
-- 7. Automatic Profile Creation Trigger (D3 — NEVER assigns roles)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_raw_name text;
  v_display_name text;
BEGIN
  v_raw_name := COALESCE(
    NULLIF(pg_catalog.btrim(NEW.raw_user_meta_data ->> 'display_name'), ''),
    NULLIF(pg_catalog.btrim(NEW.raw_user_meta_data ->> 'full_name'), '')
  );

  IF v_raw_name IS NULL THEN
    v_display_name := 'AMR Researcher';
  ELSE
    v_display_name := pg_catalog.left(v_raw_name, 100);
    IF pg_catalog.btrim(v_display_name) = '' THEN
      v_display_name := 'AMR Researcher';
    END IF;
  END IF;

  INSERT INTO public.user_profiles (user_id, display_name)
  VALUES (NEW.id, v_display_name)
  ON CONFLICT (user_id) DO NOTHING;

  -- Intentionally NEVER inserts into public.user_roles (D3).
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.handle_new_auth_user() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_auth_user();

-- -----------------------------------------------------------------------------
-- 8. Audited RPC: curator_review_observation (D2 — never modifies is_published)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.curator_review_observation(
  p_observation_id uuid,
  p_data_quality_status text,
  p_publication_eligible boolean,
  p_rationale text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id uuid;
  v_rationale text;
  v_obs public.resistance_observations%ROWTYPE;
BEGIN
  v_actor_id := auth.uid();
  IF v_actor_id IS NULL OR NOT public.has_any_role(ARRAY['curator', 'admin']) THEN
    RAISE EXCEPTION 'Forbidden: curator or admin role required.'
      USING ERRCODE = '42501';
  END IF;

  IF p_observation_id IS NULL THEN
    RAISE EXCEPTION 'observation_id is required.'
      USING ERRCODE = '22023';
  END IF;

  v_rationale := pg_catalog.btrim(COALESCE(p_rationale, ''));
  IF pg_catalog.char_length(v_rationale) < 5 THEN
    RAISE EXCEPTION 'Rationale must be at least 5 non-whitespace characters.'
      USING ERRCODE = '22023';
  END IF;

  IF p_data_quality_status IS NULL
    OR p_data_quality_status NOT IN ('pending', 'verified', 'flagged', 'excluded') THEN
    RAISE EXCEPTION 'Invalid data_quality_status. Allowed: pending, verified, flagged, excluded.'
      USING ERRCODE = '22023';
  END IF;

  IF p_publication_eligible IS NULL THEN
    RAISE EXCEPTION 'publication_eligible must be explicitly specified (true or false).'
      USING ERRCODE = '22023';
  END IF;

  SELECT *
  INTO v_obs
  FROM public.resistance_observations AS ro
  WHERE ro.id = p_observation_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Observation % not found.', p_observation_id
      USING ERRCODE = 'P0002';
  END IF;

  IF p_publication_eligible = true AND p_data_quality_status <> 'verified' THEN
    RAISE EXCEPTION 'Cannot mark observation publication_eligible unless data_quality_status is verified.'
      USING ERRCODE = '22023';
  END IF;

  IF p_publication_eligible = true AND v_obs.reported_measure_type IS NULL THEN
    RAISE EXCEPTION 'Cannot mark observation publication_eligible when reported_measure_type is NULL.'
      USING ERRCODE = '22023';
  END IF;

  IF v_obs.is_published = true AND (
    p_data_quality_status <> 'verified'
    OR p_publication_eligible = false
  ) THEN
    RAISE EXCEPTION 'Cannot downgrade data_quality_status or publication_eligible on an already-published observation; unpublish as admin first.'
      USING ERRCODE = '22023';
  END IF;

  -- Idempotent no-op guard: avoid duplicate audit_events when nothing changes
  IF v_obs.data_quality_status = p_data_quality_status
    AND v_obs.publication_eligible = p_publication_eligible THEN
    RETURN pg_catalog.jsonb_build_object(
      'observation_id', v_obs.id,
      'changed', false,
      'data_quality_status', v_obs.data_quality_status,
      'publication_eligible', v_obs.publication_eligible,
      'is_published', v_obs.is_published
    );
  END IF;

  -- Intentionally updates ONLY data_quality_status and publication_eligible.
  -- Never updates is_published, counts, percentages, polarity, or provenance.
  UPDATE public.resistance_observations
  SET
    data_quality_status = p_data_quality_status,
    publication_eligible = p_publication_eligible
  WHERE id = v_obs.id;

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
    'observation',
    v_obs.id::text,
    'curator_review_observation',
    pg_catalog.jsonb_build_object(
      'data_quality_status', v_obs.data_quality_status,
      'publication_eligible', v_obs.publication_eligible,
      'is_published', v_obs.is_published
    ),
    pg_catalog.jsonb_build_object(
      'data_quality_status', p_data_quality_status,
      'publication_eligible', p_publication_eligible,
      'is_published', v_obs.is_published
    ),
    v_rationale
  );

  RETURN pg_catalog.jsonb_build_object(
    'observation_id', v_obs.id,
    'changed', true,
    'data_quality_status', p_data_quality_status,
    'publication_eligible', p_publication_eligible,
    'is_published', v_obs.is_published
  );
END;
$$;

REVOKE ALL ON FUNCTION public.curator_review_observation(uuid, text, boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.curator_review_observation(uuid, text, boolean, text) TO authenticated;

-- -----------------------------------------------------------------------------
-- 9. Audited RPC: admin_set_observation_publication (D2 — single-row, admin only)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_set_observation_publication(
  p_observation_id uuid,
  p_is_published boolean,
  p_rationale text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id uuid;
  v_rationale text;
  v_obs public.resistance_observations%ROWTYPE;
BEGIN
  v_actor_id := auth.uid();
  IF v_actor_id IS NULL OR NOT public.has_role('admin') THEN
    RAISE EXCEPTION 'Forbidden: admin role required.'
      USING ERRCODE = '42501';
  END IF;

  IF p_observation_id IS NULL THEN
    RAISE EXCEPTION 'observation_id is required.'
      USING ERRCODE = '22023';
  END IF;

  IF p_is_published IS NULL THEN
    RAISE EXCEPTION 'is_published must be explicitly specified (true or false).'
      USING ERRCODE = '22023';
  END IF;

  v_rationale := pg_catalog.btrim(COALESCE(p_rationale, ''));
  IF pg_catalog.char_length(v_rationale) < 5 THEN
    RAISE EXCEPTION 'Rationale must be at least 5 non-whitespace characters.'
      USING ERRCODE = '22023';
  END IF;

  SELECT *
  INTO v_obs
  FROM public.resistance_observations AS ro
  WHERE ro.id = p_observation_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Observation % not found.', p_observation_id
      USING ERRCODE = 'P0002';
  END IF;

  -- Enforce obs_publication_gate preconditions explicitly before update
  IF p_is_published = true AND (
    v_obs.data_quality_status <> 'verified'
    OR v_obs.publication_eligible IS DISTINCT FROM true
    OR v_obs.reported_measure_type IS NULL
  ) THEN
    RAISE EXCEPTION 'Cannot publish observation: requires data_quality_status = verified, publication_eligible = true, and non-null reported_measure_type.'
      USING ERRCODE = '22023';
  END IF;

  -- Idempotent no-op guard
  IF v_obs.is_published = p_is_published THEN
    RETURN pg_catalog.jsonb_build_object(
      'observation_id', v_obs.id,
      'changed', false,
      'is_published', v_obs.is_published
    );
  END IF;

  UPDATE public.resistance_observations
  SET is_published = p_is_published
  WHERE id = v_obs.id;

  -- Visible to curators under HD-1 (entity_type = 'observation')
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
    'observation',
    v_obs.id::text,
    CASE WHEN p_is_published THEN 'admin_publish_observation' ELSE 'admin_unpublish_observation' END,
    pg_catalog.jsonb_build_object(
      'data_quality_status', v_obs.data_quality_status,
      'publication_eligible', v_obs.publication_eligible,
      'is_published', v_obs.is_published
    ),
    pg_catalog.jsonb_build_object(
      'data_quality_status', v_obs.data_quality_status,
      'publication_eligible', v_obs.publication_eligible,
      'is_published', p_is_published
    ),
    v_rationale
  );

  RETURN pg_catalog.jsonb_build_object(
    'observation_id', v_obs.id,
    'changed', true,
    'is_published', p_is_published
  );
END;
$$;

REVOKE ALL ON FUNCTION public.admin_set_observation_publication(uuid, boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_set_observation_publication(uuid, boolean, text) TO authenticated;

-- -----------------------------------------------------------------------------
-- 10. Audited RPC: admin_set_user_role (D5 — FOR UPDATE last-admin guard)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_set_user_role(
  p_user_id uuid,
  p_role text,
  p_granted boolean,
  p_rationale text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_actor_id uuid;
  v_rationale text;
  v_has_role boolean;
  v_admin_count bigint;
BEGIN
  v_actor_id := auth.uid();
  IF v_actor_id IS NULL OR NOT public.has_role('admin') THEN
    RAISE EXCEPTION 'Forbidden: admin role required.'
      USING ERRCODE = '42501';
  END IF;

  IF p_user_id IS NULL THEN
    RAISE EXCEPTION 'user_id is required.'
      USING ERRCODE = '22023';
  END IF;

  IF p_role IS NULL OR p_role NOT IN ('researcher', 'curator', 'admin') THEN
    RAISE EXCEPTION 'Invalid role. Allowed: researcher, curator, admin.'
      USING ERRCODE = '22023';
  END IF;

  IF p_granted IS NULL THEN
    RAISE EXCEPTION 'granted flag must be explicitly specified (true or false).'
      USING ERRCODE = '22023';
  END IF;

  v_rationale := pg_catalog.btrim(COALESCE(p_rationale, ''));
  IF pg_catalog.char_length(v_rationale) < 5 THEN
    RAISE EXCEPTION 'Rationale must be at least 5 non-whitespace characters.'
      USING ERRCODE = '22023';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM auth.users AS u WHERE u.id = p_user_id) THEN
    RAISE EXCEPTION 'Target user % not found.', p_user_id
      USING ERRCODE = 'P0002';
  END IF;

  -- Serialize concurrent admin revocations in deterministic order (D5)
  IF p_role = 'admin' AND p_granted = false THEN
    PERFORM 1
    FROM public.user_roles AS ur
    WHERE ur.role = 'admin'
    ORDER BY ur.user_id
    FOR UPDATE;
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.user_roles AS ur
    WHERE ur.user_id = p_user_id
      AND ur.role = p_role
  )
  INTO v_has_role;

  IF p_granted = true THEN
    IF v_has_role THEN
      RETURN pg_catalog.jsonb_build_object(
        'user_id', p_user_id,
        'role', p_role,
        'granted', true,
        'changed', false
      );
    END IF;

    INSERT INTO public.user_roles (user_id, role, granted_by)
    VALUES (p_user_id, p_role, v_actor_id)
    ON CONFLICT (user_id, role) DO NOTHING;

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
      'user_role',
      p_user_id::text,
      'admin_grant_role',
      pg_catalog.jsonb_build_object('role', p_role, 'granted', false),
      pg_catalog.jsonb_build_object('role', p_role, 'granted', true),
      v_rationale
    );

    RETURN pg_catalog.jsonb_build_object(
      'user_id', p_user_id,
      'role', p_role,
      'granted', true,
      'changed', true
    );
  ELSE
    IF NOT v_has_role THEN
      RETURN pg_catalog.jsonb_build_object(
        'user_id', p_user_id,
        'role', p_role,
        'granted', false,
        'changed', false
      );
    END IF;

    IF p_role = 'admin' THEN
      SELECT pg_catalog.count(*)
      INTO v_admin_count
      FROM public.user_roles AS ur
      WHERE ur.role = 'admin';

      IF v_admin_count <= 1 THEN
        RAISE EXCEPTION 'Cannot remove the last remaining admin account (D5).'
          USING ERRCODE = '22023';
      END IF;
    END IF;

    DELETE FROM public.user_roles
    WHERE user_id = p_user_id
      AND role = p_role;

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
      'user_role',
      p_user_id::text,
      'admin_revoke_role',
      pg_catalog.jsonb_build_object('role', p_role, 'granted', true),
      pg_catalog.jsonb_build_object('role', p_role, 'granted', false),
      v_rationale
    );

    RETURN pg_catalog.jsonb_build_object(
      'user_id', p_user_id,
      'role', p_role,
      'granted', false,
      'changed', true
    );
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.admin_set_user_role(uuid, text, boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_set_user_role(uuid, text, boolean, text) TO authenticated;

-- -----------------------------------------------------------------------------
-- 11. Reload PostgREST Schema Cache
-- -----------------------------------------------------------------------------
NOTIFY pgrst, 'reload schema';

COMMIT;

-- =============================================================================
-- NON-DESTRUCTIVE ROLLBACK REFERENCE (COMMENTED ONLY — NEVER AUTO-EXECUTE)
-- =============================================================================
-- Preserves Migrations 0001–0005, auth.users, and all 164 pilot observations.
--
-- BEGIN;
--   DROP FUNCTION IF EXISTS public.admin_set_user_role(uuid, text, boolean, text);
--   DROP FUNCTION IF EXISTS public.admin_set_observation_publication(uuid, boolean, text);
--   DROP FUNCTION IF EXISTS public.curator_review_observation(uuid, text, boolean, text);
--
--   DROP POLICY IF EXISTS resistance_observations_select_staging_roles ON public.resistance_observations;
--   DROP POLICY IF EXISTS datasets_select_staging_roles ON public.datasets;
--   DROP POLICY IF EXISTS data_sources_select_staging_roles ON public.data_sources;
--   DROP POLICY IF EXISTS antibiotics_select_staging_roles ON public.antibiotics;
--   DROP POLICY IF EXISTS organisms_select_staging_roles ON public.organisms;
--   DROP POLICY IF EXISTS countries_select_staging_roles ON public.countries;
--   DROP POLICY IF EXISTS regions_select_staging_roles ON public.regions;
--
--   DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
--   DROP FUNCTION IF EXISTS public.handle_new_auth_user();
--   DROP FUNCTION IF EXISTS public.has_any_role(text[]);
--   DROP FUNCTION IF EXISTS public.has_role(text);
--
--   DROP TABLE IF EXISTS public.audit_events;
--   DROP TABLE IF EXISTS public.user_roles;
--   DROP TABLE IF EXISTS public.user_profiles;
--
--   NOTIFY pgrst, 'reload schema';
-- COMMIT;
-- =============================================================================
