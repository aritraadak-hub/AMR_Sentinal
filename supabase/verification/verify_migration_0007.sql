-- =============================================================================
-- AMR Sentinel — Verification SQL for Migration 0007 (DRAFT — NOT Executed)
-- =============================================================================
-- Run ONLY after Migration 0006 and Migration 0007 are explicitly approved
-- and applied. Structural checks are SELECT-only; negative tests roll back.
-- =============================================================================

-- R1: Confirm all 3 RPC functions exist with SECURITY DEFINER
SELECT
  p.proname AS function_name,
  p.prosecdef AS security_definer,
  pg_catalog.pg_get_function_identity_arguments(p.oid) AS args
FROM pg_catalog.pg_proc p
JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'admin_set_reference_publication',
    'admin_set_dataset_publication',
    'review_dataset_publish_readiness'
  )
ORDER BY p.proname;

-- R2: Confirm PUBLIC and anon do NOT hold EXECUTE privileges
SELECT
  p.proname AS function_name,
  pg_catalog.has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_can_exec,
  pg_catalog.has_function_privilege('authenticated', p.oid, 'EXECUTE') AS auth_can_exec
FROM pg_catalog.pg_proc p
JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'admin_set_reference_publication',
    'admin_set_dataset_publication',
    'review_dataset_publish_readiness'
  )
ORDER BY p.proname;

-- R3–R6: Negative tests executed inside a transaction that ALWAYS rolls back
BEGIN;

DO $$
BEGIN
  -- R3: Anonymous / unauthenticated call must fail with 42501
  BEGIN
    PERFORM public.admin_set_reference_publication('countries', gen_random_uuid(), true, 'unauth test');
    RAISE EXCEPTION 'FAIL R3: unauthenticated reference publish succeeded';
  EXCEPTION WHEN SQLSTATE '42501' THEN
    RAISE NOTICE 'PASS R3: unauthenticated admin_set_reference_publication blocked (42501).';
  END;

  -- R4: Unauthenticated dataset publish must fail with 42501
  BEGIN
    PERFORM public.admin_set_dataset_publication(gen_random_uuid(), true, 'unauth test');
    RAISE EXCEPTION 'FAIL R4: unauthenticated dataset publish succeeded';
  EXCEPTION WHEN SQLSTATE '42501' THEN
    RAISE NOTICE 'PASS R4: unauthenticated admin_set_dataset_publication blocked (42501).';
  END;

  -- R5: Unauthenticated readiness check must fail with 42501
  BEGIN
    PERFORM public.review_dataset_publish_readiness(gen_random_uuid());
    RAISE EXCEPTION 'FAIL R5: unauthenticated readiness check succeeded';
  EXCEPTION WHEN SQLSTATE '42501' THEN
    RAISE NOTICE 'PASS R5: unauthenticated review_dataset_publish_readiness blocked (42501).';
  END;
END;
$$;

ROLLBACK;
