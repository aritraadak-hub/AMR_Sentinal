-- =============================================================================
-- AMR Sentinel — Verification Script for Migration 0006 (V1–V13)
-- =============================================================================
-- Status: DRAFT ONLY — PENDING GATE G2 QUALIFIED HUMAN REVIEW.
--         Run manually in Supabase SQL Editor ONLY AFTER Migration 0006 has
--         been approved and applied.
--
-- Safety Guarantees:
--   - V1–V5 and V13 are strictly read-only inspection queries.
--   - V6–V12 run inside explicit BEGIN ... ROLLBACK; blocks using synthetic
--     RFC 2606 .invalid test UUIDs (never real accounts or emails) and
--     SET LOCAL ROLE so zero state persists and session role reverts cleanly.
--   - Expected post-run live state: 805 staged observations untouched
--     (711 susceptible + 4 intermediate + 90 resistant, 0 published, 0 eligible,
--      0 non-pending, 0 rows in public views) and 0 synthetic test rows left.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- V1: New tables exist with RLS enabled (expect 3 rows, all rls_enabled = true)
-- -----------------------------------------------------------------------------
SELECT
  c.relname AS table_name,
  c.relrowsecurity AS rls_enabled
FROM pg_class AS c
JOIN pg_namespace AS n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND c.relname IN ('user_profiles', 'user_roles', 'audit_events')
ORDER BY c.relname;

-- -----------------------------------------------------------------------------
-- V2: CHECK constraints active & validated (expect all convalidated = true)
-- -----------------------------------------------------------------------------
SELECT
  rel.relname AS table_name,
  con.conname AS constraint_name,
  con.convalidated AS is_validated,
  pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint AS con
JOIN pg_class AS rel ON rel.oid = con.conrelid
JOIN pg_namespace AS ns ON ns.oid = rel.relnamespace
WHERE ns.nspname = 'public'
  AND rel.relname IN ('user_profiles', 'user_roles', 'audit_events')
  AND con.contype = 'c'
ORDER BY rel.relname, con.conname;

-- -----------------------------------------------------------------------------
-- V3: Expected indexes & trigger present
-- -----------------------------------------------------------------------------
SELECT tablename, indexname
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN (
    'idx_user_roles_role',
    'idx_audit_events_entity',
    'idx_audit_events_actor'
  )
ORDER BY tablename, indexname;

SELECT
  c.relname AS table_name,
  t.tgname AS trigger_name,
  pg_get_triggerdef(t.oid) AS definition
FROM pg_trigger AS t
JOIN pg_class AS c ON c.oid = t.tgrelid
JOIN pg_namespace AS n ON n.oid = c.relnamespace
WHERE NOT t.tgisinternal
  AND (
    (n.nspname = 'public' AND c.relname = 'user_profiles' AND t.tgname = 'trg_user_profiles_set_updated_at')
    OR (n.nspname = 'auth' AND c.relname = 'users' AND t.tgname = 'on_auth_user_created')
  )
ORDER BY c.relname, t.tgname;

-- -----------------------------------------------------------------------------
-- V4: SECURITY DEFINER, empty search_path & revoked PUBLIC/anon EXECUTE
-- -----------------------------------------------------------------------------
SELECT
  p.proname AS function_name,
  pg_get_function_identity_arguments(p.oid) AS args,
  p.prosecdef AS is_security_definer,
  p.proconfig AS config,
  has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_can_execute,
  has_function_privilege('authenticated', p.oid, 'EXECUTE') AS auth_can_execute,
  has_function_privilege('public', p.oid, 'EXECUTE') AS public_can_execute
FROM pg_proc AS p
JOIN pg_namespace AS n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'has_role',
    'has_any_role',
    'handle_new_auth_user',
    'curator_review_observation',
    'admin_set_observation_publication',
    'admin_set_user_role'
  )
ORDER BY p.proname;

-- -----------------------------------------------------------------------------
-- V5: Least-privilege grants (anon = 0 on new tables; authenticated = 0 writes
--     on all 7 AMR tables; UPDATE strictly scoped to display_name/institution)
-- -----------------------------------------------------------------------------
SELECT
  table_name,
  grantee,
  privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
  AND grantee IN ('anon', 'authenticated')
  AND table_name IN (
    'user_profiles',
    'user_roles',
    'audit_events',
    'regions',
    'countries',
    'organisms',
    'antibiotics',
    'data_sources',
    'datasets',
    'resistance_observations'
  )
ORDER BY table_name, grantee, privilege_type;

SELECT
  table_name,
  column_name,
  grantee,
  privilege_type
FROM information_schema.column_privileges
WHERE table_schema = 'public'
  AND table_name = 'user_profiles'
  AND grantee IN ('anon', 'authenticated')
  AND privilege_type = 'UPDATE'
ORDER BY grantee, column_name;

-- -----------------------------------------------------------------------------
-- V6–V12: Transactional Role Isolation, Negative Tests & Rollback Proof
--         Run as a single BEGIN ... ROLLBACK; block — ZERO data persists.
-- -----------------------------------------------------------------------------
BEGIN;

-- Create isolated synthetic auth.users rows (auto-exercises D3 trigger too)
DO $$
DECLARE
  v_res_id uuid := '00000000-0000-4000-8000-000000000001';
  v_cur_id uuid := '00000000-0000-4000-8000-000000000002';
  v_adm_id uuid := '00000000-0000-4000-8000-000000000003';
  v_profile_cnt integer;
  v_role_cnt integer;
BEGIN
  INSERT INTO auth.users (id, aud, role, email, raw_user_meta_data, created_at, updated_at)
  VALUES
    (v_res_id, 'authenticated', 'authenticated', 'verify-researcher@example.invalid', '{"display_name":"Verify Researcher"}'::jsonb, now(), now()),
    (v_cur_id, 'authenticated', 'authenticated', 'verify-curator@example.invalid',    '{"full_name":"Verify Curator"}'::jsonb,       now(), now()),
    (v_adm_id, 'authenticated', 'authenticated', 'verify-admin@example.invalid',      '{}'::jsonb,                                   now(), now());

  -- D3 check: trigger created 3 profiles (fallback 'AMR Researcher' for empty metadata) & 0 roles
  SELECT count(*) INTO v_profile_cnt
  FROM public.user_profiles
  WHERE user_id IN (v_res_id, v_cur_id, v_adm_id);

  SELECT count(*) INTO v_role_cnt
  FROM public.user_roles
  WHERE user_id IN (v_res_id, v_cur_id, v_adm_id);

  IF v_profile_cnt <> 3 THEN
    RAISE EXCEPTION 'FAIL D3: expected 3 auto-created profiles, got %', v_profile_cnt;
  END IF;

  IF v_role_cnt <> 0 THEN
    RAISE EXCEPTION 'FAIL D3: trigger must NEVER assign roles, got %', v_role_cnt;
  END IF;

  -- Assign synthetic roles inside this rolled-back transaction only
  INSERT INTO public.user_roles (user_id, role)
  VALUES
    (v_res_id, 'researcher'),
    (v_cur_id, 'curator'),
    (v_adm_id, 'admin');

  RAISE NOTICE 'PASS D3: 3 synthetic profiles auto-created with 0 trigger-assigned roles.';
END;
$$;

-- V6: Anonymous isolation (0 rows on observations & view; denied user_roles)
SET LOCAL ROLE anon;
SELECT set_config('request.jwt.claims', '{}', true);

DO $$
DECLARE
  v_obs integer;
  v_view integer;
  v_denied boolean := false;
BEGIN
  SELECT count(*) INTO v_obs FROM public.resistance_observations;
  SELECT count(*) INTO v_view FROM public.published_surveillance_observations;

  IF v_obs <> 0 OR v_view <> 0 THEN
    RAISE EXCEPTION 'FAIL V6: anon saw obs=% view=% (expected 0, 0)', v_obs, v_view;
  END IF;

  BEGIN
    PERFORM count(*) FROM public.user_roles;
  EXCEPTION WHEN insufficient_privilege THEN
    v_denied := true;
  END;

  IF NOT v_denied THEN
    RAISE EXCEPTION 'FAIL V6: anon was NOT denied SELECT on user_roles';
  END IF;

  RAISE NOTICE 'PASS V6: anon sees 0 observation/view rows and is denied user_roles.';
END;
$$;

-- V7 & V8: Researcher isolation & write/RPC denial
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-000000000001","role":"authenticated"}', true);

DO $$
DECLARE
  v_obs integer;
  v_audit integer;
  v_rpc_denied boolean := false;
  v_insert_denied boolean := false;
BEGIN
  SELECT count(*) INTO v_obs FROM public.resistance_observations;
  SELECT count(*) INTO v_audit FROM public.audit_events;

  IF v_obs <> 0 OR v_audit <> 0 THEN
    RAISE EXCEPTION 'FAIL V7: researcher saw obs=% audit=% (expected 0, 0)', v_obs, v_audit;
  END IF;

  BEGIN
    PERFORM public.curator_review_observation(
      '00000000-0000-4000-8000-000000000099'::uuid,
      'verified',
      false,
      'Should be denied for researcher'
    );
  EXCEPTION WHEN insufficient_privilege THEN
    v_rpc_denied := true;
  END;

  BEGIN
    INSERT INTO public.user_roles (user_id, role)
    VALUES ('00000000-0000-4000-8000-000000000001'::uuid, 'admin');
  EXCEPTION WHEN insufficient_privilege THEN
    v_insert_denied := true;
  END;

  IF NOT v_rpc_denied OR NOT v_insert_denied THEN
    RAISE EXCEPTION 'FAIL V8: researcher denials incomplete (rpc=%, insert=%)', v_rpc_denied, v_insert_denied;
  END IF;

  RAISE NOTICE 'PASS V7 & V8: researcher isolated (0 obs, 0 audit) and denied review RPC + direct role insert.';
END;
$$;

-- V9, V10, V11 (partial) & V12: Curator staging visibility, boundaries & atomic audit
SELECT set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-000000000002","role":"authenticated"}', true);

DO $$
DECLARE
  v_obs integer;
  v_view integer;
  v_countries integer;
  v_sources integer;
  v_datasets integer;
  v_organisms integer;
  v_antibiotics integer;
  v_sample_id uuid;
  v_pub_denied boolean := false;
  v_role_denied boolean := false;
  v_upd_denied boolean := false;
  v_blank_rejected boolean := false;
  v_premature_rejected boolean := false;
  v_res jsonb;
  v_audit_cnt integer;
BEGIN
  SELECT count(*) INTO v_obs FROM public.resistance_observations;
  SELECT count(*) INTO v_view FROM public.published_surveillance_observations;
  SELECT count(*) INTO v_countries FROM public.countries;
  SELECT count(*) INTO v_sources FROM public.data_sources;
  SELECT count(*) INTO v_datasets FROM public.datasets;
  SELECT count(*) INTO v_organisms FROM public.organisms;
  SELECT count(*) INTO v_antibiotics FROM public.antibiotics;

  IF v_obs <> 805 OR v_countries <> 1 OR v_sources <> 2 OR v_datasets <> 4 OR v_organisms <> 7 OR v_antibiotics <> 35 THEN
    RAISE EXCEPTION 'FAIL V9: unexpected curator counts obs=% c=% ds=% d=% org=% ab=%',
      v_obs, v_countries, v_sources, v_datasets, v_organisms, v_antibiotics;
  END IF;

  IF v_view <> 0 THEN
    RAISE EXCEPTION 'FAIL V9: published_surveillance_observations returned % rows while unpublished (expected 0)', v_view;
  END IF;

  SELECT id INTO v_sample_id FROM public.resistance_observations LIMIT 1;

  -- V10: Curator denied admin RPCs and direct UPDATE
  BEGIN
    PERFORM public.admin_set_observation_publication(v_sample_id, true, 'Curator must be denied');
  EXCEPTION WHEN insufficient_privilege THEN
    v_pub_denied := true;
  END;

  BEGIN
    PERFORM public.admin_set_user_role(
      '00000000-0000-4000-8000-000000000001'::uuid, 'curator', true, 'Curator must be denied'
    );
  EXCEPTION WHEN insufficient_privilege THEN
    v_role_denied := true;
  END;

  BEGIN
    UPDATE public.resistance_observations SET is_published = true WHERE id = v_sample_id;
  EXCEPTION WHEN insufficient_privilege THEN
    v_upd_denied := true;
  END;

  IF NOT v_pub_denied OR NOT v_role_denied OR NOT v_upd_denied THEN
    RAISE EXCEPTION 'FAIL V10: curator denials incomplete (pub=%, role=%, upd=%)',
      v_pub_denied, v_role_denied, v_upd_denied;
  END IF;

  -- V11 (curator guards): blank rationale & premature publication_eligible
  BEGIN
    PERFORM public.curator_review_observation(v_sample_id, 'verified', false, '  ok ');
  EXCEPTION WHEN invalid_parameter_value THEN
    v_blank_rejected := true;
  END;

  BEGIN
    PERFORM public.curator_review_observation(v_sample_id, 'pending', true, 'Must reject premature eligibility');
  EXCEPTION WHEN invalid_parameter_value THEN
    v_premature_rejected := true;
  END;

  IF NOT v_blank_rejected OR NOT v_premature_rejected THEN
    RAISE EXCEPTION 'FAIL V11: curator guard failed (blank=%, premature=%)',
      v_blank_rejected, v_premature_rejected;
  END IF;

  -- V12: Valid review call updates status and writes 1 audit_events row (rolled back at end)
  v_res := public.curator_review_observation(v_sample_id, 'verified', false, 'V12 rollback proof review');
  SELECT count(*) INTO v_audit_cnt
  FROM public.audit_events
  WHERE entity_type = 'observation'
    AND entity_id = v_sample_id::text
    AND action = 'curator_review_observation';

  IF (v_res ->> 'changed')::boolean IS DISTINCT FROM true OR v_audit_cnt <> 1 THEN
    RAISE EXCEPTION 'FAIL V12: expected changed=true and 1 audit row, got res=% cnt=%', v_res, v_audit_cnt;
  END IF;

  RAISE NOTICE 'PASS V9, V10, V11(curator) & V12: staging counts exact, denials enforced, atomic audit verified.';
END;
$$;

-- V11 (admin guard): sole-admin removal blocked (D5)
SELECT set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-000000000003","role":"authenticated"}', true);

DO $$
DECLARE
  v_admin_count bigint;
  v_sole_admin_blocked boolean := false;
  v_res jsonb;
  v_sample_id uuid;
  v_downgrade_blocked boolean := false;
  v_hd1_audit_cnt integer;
BEGIN
  SELECT count(*) INTO v_admin_count FROM public.user_roles WHERE role = 'admin';

  IF v_admin_count = 1 THEN
    BEGIN
      PERFORM public.admin_set_user_role(
        '00000000-0000-4000-8000-000000000003'::uuid, 'admin', false, 'Must reject sole admin removal'
      );
    EXCEPTION WHEN invalid_parameter_value THEN
      v_sole_admin_blocked := true;
    END;

    IF NOT v_sole_admin_blocked THEN
      RAISE EXCEPTION 'FAIL V11 (D5): sole admin removal was NOT blocked';
    END IF;
    RAISE NOTICE 'PASS V11 (D5): sole remaining admin removal blocked.';
  ELSE
    RAISE NOTICE 'INFO V11 (D5): % admins present during test; test sole-admin guard separately when count = 1.', v_admin_count;
  END IF;

  -- Generate a real user_role audit event inside this rolled-back transaction
  -- so HD-1 positively proves curators cannot see user_role events.
  PERFORM public.admin_set_user_role(
    '00000000-0000-4000-8000-000000000001'::uuid,
    'curator',
    true,
    'HD-1 negative audit visibility test (rolled back)'
  );

  -- Test published-row downgrade guard & HD-1 curator visibility of admin publish event
  SELECT id INTO v_sample_id FROM public.resistance_observations WHERE data_quality_status = 'verified' LIMIT 1;
  PERFORM public.curator_review_observation(v_sample_id, 'verified', true, 'V11 eligibility test (rolled back)');
  v_res := public.admin_set_observation_publication(v_sample_id, true, 'V11 publish test (rolled back)');

  BEGIN
    PERFORM public.curator_review_observation(v_sample_id, 'flagged', false, 'Must reject downgrade on published row');
  EXCEPTION WHEN invalid_parameter_value THEN
    v_downgrade_blocked := true;
  END;

  IF NOT v_downgrade_blocked THEN
    RAISE EXCEPTION 'FAIL V11: downgrade on already-published row was NOT blocked';
  END IF;

  -- Switch to curator to verify HD-1 allows reading admin publish event on observation
  -- while strictly hiding the real user_role audit event created above.
  PERFORM set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-000000000002","role":"authenticated"}', true);
  SELECT count(*) INTO v_hd1_audit_cnt
  FROM public.audit_events
  WHERE entity_type = 'observation'
    AND entity_id = v_sample_id::text
    AND action = 'admin_publish_observation';

  IF v_hd1_audit_cnt <> 1 THEN
    RAISE EXCEPTION 'FAIL HD-1: curator expected to see 1 admin publish event, got %', v_hd1_audit_cnt;
  END IF;

  IF EXISTS (SELECT 1 FROM public.audit_events WHERE entity_type IN ('user_role', 'user_profile')) THEN
    RAISE EXCEPTION 'FAIL D4/HD-1: curator saw non-data audit event!';
  END IF;

  -- Switch back to admin to confirm the user_role event truly exists (non-vacuous test)
  PERFORM set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-8000-000000000003","role":"authenticated"}', true);
  IF NOT EXISTS (SELECT 1 FROM public.audit_events WHERE entity_type = 'user_role' AND action = 'admin_grant_role') THEN
    RAISE EXCEPTION 'FAIL HD-1 setup: expected synthetic user_role audit event to exist for admin';
  END IF;

  RAISE NOTICE 'PASS V11 (published downgrade) & HD-1 (curator sees observation publish event; user_role event hidden).';
END;
$$;

ROLLBACK;

-- -----------------------------------------------------------------------------
-- V13: Final 805-Row Staged Snapshot & Zero Persistent Test Artifacts (READ-ONLY)
--      Expect: total=805, susceptible=711, intermediate=4, resistant=90,
--              published=0, eligible=0, non_pending=0,
--              pub_res_view=0, pub_surv_view=0, test_users=0
-- -----------------------------------------------------------------------------
SELECT
  count(*) AS total_rows,
  count(*) FILTER (WHERE reported_measure_type = 'susceptible') AS susceptible_rows,
  count(*) FILTER (WHERE reported_measure_type = 'intermediate') AS intermediate_rows,
  count(*) FILTER (WHERE reported_measure_type = 'resistant') AS resistant_rows,
  count(*) FILTER (WHERE is_published = true) AS published_rows,
  count(*) FILTER (WHERE publication_eligible = true) AS eligible_rows,
  count(*) FILTER (WHERE data_quality_status <> 'pending') AS non_pending_rows,
  (SELECT count(*) FROM public.published_resistance_observations) AS pub_res_view_rows,
  (SELECT count(*) FROM public.published_surveillance_observations) AS pub_surv_view_rows,
  (SELECT count(*) FROM auth.users WHERE email LIKE '%@example.invalid') AS leftover_test_users
FROM public.resistance_observations;
