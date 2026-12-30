-- =============================================================================
-- AMR Sentinel — Verification Queries for Migration 0005
-- =============================================================================
-- Purpose:
--   Read-only structural checks + rollback-only negative constraint tests to
--   run in Supabase SQL Editor AFTER manually applying
--   supabase/migrations/20261230000005_surveillance_schema_enhancements.sql.
--
-- Safety:
--   - Sections 1–5 are strictly read-only SELECT queries.
--   - Section 6 wraps negative constraint tests in BEGIN ... ROLLBACK so NO
--     rows are ever persisted.
-- =============================================================================

-- 1. Verify new columns on organisms and resistance_observations
--    Confirm reported_measure_type has column_default IS NULL (no default to 'resistant'!)
SELECT
  table_name,
  column_name,
  data_type,
  is_nullable,
  column_default,
  is_generated,
  generation_expression
FROM information_schema.columns
WHERE table_schema = 'public'
  AND (
    (table_name = 'organisms' AND column_name IN (
      'is_phenotype_subset', 'parent_organism_id'
    ))
    OR (table_name = 'resistance_observations' AND column_name IN (
      'surveillance_year',
      'reported_measure_type',
      'number_non_susceptible',
      'reported_numerator',
      'reported_percentage',
      'derived_reported_percentage',
      'period_start_year',
      'period_end_year',
      'period_label',
      'subnational_region',
      'stratification_label',
      'specimen_scope',
      'source_report_name',
      'source_table_ref',
      'pdf_page',
      'printed_page',
      'extraction_method',
      'source_footnote',
      'publication_eligible'
    ))
  )
ORDER BY table_name, ordinal_position;

-- 2. Verify all Migration 0005 CHECK and FK constraints exist
SELECT
  conrelid::regclass AS table_name,
  conname AS constraint_name,
  contype AS constraint_type,
  pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
  AND conname IN (
    'organisms_parent_organism_id_fkey',
    'organisms_no_self_parent',
    'obs_reported_measure_type_check',
    'obs_number_non_susceptible_non_negative',
    'obs_reported_numerator_non_negative',
    'obs_reported_numerator_lte_tested',
    'obs_reported_percentage_range',
    'obs_measure_polarity_isolation',
    'obs_period_start_year_check',
    'obs_period_end_year_check',
    'obs_period_range_check',
    'obs_year_or_period_required',
    'obs_subnational_region_not_blank',
    'obs_stratification_label_not_blank',
    'obs_specimen_scope_not_blank',
    'obs_pdf_page_positive',
    'obs_extraction_method_check',
    'obs_publication_gate'
  )
ORDER BY table_name, conname;

-- 3. Verify v2 natural key index exists and legacy narrow index was removed
SELECT tablename, indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN (
    'uidx_resistance_observations_natural_key',
    'uidx_resistance_observations_v2_natural_key',
    'idx_organisms_parent_organism_id',
    'idx_obs_measure_type',
    'idx_obs_subnational_region',
    'idx_obs_specimen_scope',
    'idx_obs_period_range',
    'idx_obs_published_eligible_v2'
  )
ORDER BY tablename, indexname;
-- Expect uidx_resistance_observations_natural_key NOT present; all 7 others present.

-- 4. Verify hardened RLS policy on resistance_observations
SELECT tablename, policyname, cmd, roles, qual
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'resistance_observations'
ORDER BY policyname;

-- 5. Verify both views exist with security_invoker = true
SELECT
  c.relname AS view_name,
  c.reloptions,
  pg_get_viewdef(c.oid, true) AS view_definition
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN (
    'published_resistance_observations',
    'published_surveillance_observations'
  )
ORDER BY c.relname;

-- 6. Rollback-only negative constraint tests (run individually in SQL Editor)
--    Each block MUST emit NOTICE 'PASS: ...' and leaves zero rows in the DB.
BEGIN;
DO $$
DECLARE
  v_ds uuid := gen_random_uuid();
  v_d uuid := gen_random_uuid();
  v_c uuid := gen_random_uuid();
  v_o uuid := gen_random_uuid();
  v_a uuid := gen_random_uuid();
BEGIN
  -- Temporary test fixtures (rolled back at end of block)
  INSERT INTO public.data_sources (id, code, name, source_type, is_published)
  VALUES (v_ds, 'tmp-verify-src', 'Temp Verify Source', 'other', false);

  INSERT INTO public.datasets (id, data_source_id, slug, title, version, status, is_published)
  VALUES (v_d, v_ds, 'tmp-verify-ds', 'Temp Verify Dataset', 'v0', 'draft', false);

  INSERT INTO public.countries (id, iso3_code, name, is_published)
  VALUES (v_c, 'ZZZ', 'Temp Verify Country', false);

  INSERT INTO public.organisms (id, code, scientific_name, is_published)
  VALUES (v_o, 'tmp-verify-org', 'Temp Verify Organism', false);

  INSERT INTO public.antibiotics (id, code, name, is_published)
  VALUES (v_a, 'tmp-verify-abx', 'Temp Verify Antibiotic', false);

  -- Test A: % Susceptible row MUST NOT accept number_resistant
  BEGIN
    INSERT INTO public.resistance_observations (
      dataset_id, country_id, organism_id, antibiotic_id,
      surveillance_year, reported_measure_type,
      number_tested, number_resistant
    ) VALUES (v_d, v_c, v_o, v_a, 2023, 'susceptible', 100, 20);
    RAISE EXCEPTION 'FAIL: obs_measure_polarity_isolation allowed susceptible + number_resistant!';
  EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS: Test A rejected susceptible + number_resistant (%)', SQLERRM;
  END;

  -- Test B: is_published=true MUST NOT be allowed when publication_eligible=false
  BEGIN
    INSERT INTO public.resistance_observations (
      dataset_id, country_id, organism_id, antibiotic_id,
      surveillance_year, reported_measure_type,
      data_quality_status, publication_eligible, is_published
    ) VALUES (v_d, v_c, v_o, v_a, 2023, 'susceptible', 'verified', false, true);
    RAISE EXCEPTION 'FAIL: obs_publication_gate allowed is_published without publication_eligible!';
  EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS: Test B rejected is_published=true with publication_eligible=false (%)', SQLERRM;
  END;

  -- Test C: Unknown reported_measure_type MUST NOT publish even if verified
  BEGIN
    INSERT INTO public.resistance_observations (
      dataset_id, country_id, organism_id, antibiotic_id,
      surveillance_year, reported_measure_type,
      data_quality_status, publication_eligible, is_published
    ) VALUES (v_d, v_c, v_o, v_a, 2023, NULL, 'verified', true, true);
    RAISE EXCEPTION 'FAIL: obs_publication_gate allowed NULL reported_measure_type!';
  EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS: Test C rejected is_published=true with NULL measure type (%)', SQLERRM;
  END;

  -- Test D: Neither surveillance_year nor period range MUST fail
  BEGIN
    INSERT INTO public.resistance_observations (
      dataset_id, country_id, organism_id, antibiotic_id,
      reported_measure_type
    ) VALUES (v_d, v_c, v_o, v_a, 'susceptible');
    RAISE EXCEPTION 'FAIL: obs_year_or_period_required allowed row without year or period!';
  EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'PASS: Test D rejected row without year or period (%)', SQLERRM;
  END;

  -- Test E: Valid multi-year unpublished S row MUST succeed and compute derived_reported_percentage
  INSERT INTO public.resistance_observations (
    dataset_id, country_id, organism_id, antibiotic_id,
    period_start_year, period_end_year, period_label,
    reported_measure_type, number_tested, reported_numerator,
    data_quality_status, publication_eligible, is_published
  ) VALUES (v_d, v_c, v_o, v_a, 2017, 2018, '2017-18', 'susceptible', 200, 150, 'pending', false, false);

  IF (
    SELECT derived_reported_percentage
    FROM public.resistance_observations
    WHERE dataset_id = v_d
  ) <> 75.000 THEN
    RAISE EXCEPTION 'FAIL: derived_reported_percentage did not compute 75.000!';
  END IF;
  RAISE NOTICE 'PASS: Test E inserted valid multi-year S row and derived 75.000%%';
END;
$$;
ROLLBACK;
