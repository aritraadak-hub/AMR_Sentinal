-- =============================================================================
-- AMR Sentinel — Phase 04.6: Preflight & Post-Execution Verification Queries
-- =============================================================================
-- ALL queries in this file are strictly READ-ONLY (SELECT only).
-- Run Part A BEFORE Migration 0005, and Part B AFTER Migration 0005 +
-- data/processed/pilot_2023_staged_import.sql have been manually executed.
-- =============================================================================

-- =============================================================================
-- PART A — PRE-MIGRATION READ-ONLY PREFLIGHT (Run BEFORE Migration 0005)
-- =============================================================================

-- A1. Exact total row counts across all 7 tables (including unpublished rows)
SELECT 'regions' AS table_name, count(*) AS total_rows FROM public.regions
UNION ALL SELECT 'countries', count(*) FROM public.countries
UNION ALL SELECT 'organisms', count(*) FROM public.organisms
UNION ALL SELECT 'antibiotics', count(*) FROM public.antibiotics
UNION ALL SELECT 'data_sources', count(*) FROM public.data_sources
UNION ALL SELECT 'datasets', count(*) FROM public.datasets
UNION ALL SELECT 'resistance_observations', count(*) FROM public.resistance_observations
ORDER BY table_name;

-- A2. Check for existing pilot dataset, source, country, or reference key conflicts
SELECT 'country:IND' AS check_key, count(*) AS existing_rows
FROM public.countries WHERE iso3_code = 'IND'
UNION ALL
SELECT 'data_source:icmr-amrsn', count(*)
FROM public.data_sources WHERE code = 'icmr-amrsn'
UNION ALL
SELECT 'dataset:icmr-amrsn-annual-report-2023', count(*)
FROM public.datasets WHERE slug = 'icmr-amrsn-annual-report-2023'
UNION ALL
SELECT 'pilot_organisms_overlap', count(*)
FROM public.organisms WHERE code IN (
  'acinetobacter-baumannii',
  'klebsiella-pneumoniae',
  'salmonella-typhi',
  'salmonella-paratyphi-a'
)
UNION ALL
SELECT 'pilot_antibiotics_overlap', count(*)
FROM public.antibiotics WHERE code IN (
  'amikacin', 'ampicillin', 'azithromycin', 'cefepime', 'cefazolin',
  'cefixime', 'cefotaxime', 'ceftazidime', 'ceftriaxone', 'chloramphenicol',
  'ciprofloxacin', 'colistin', 'ertapenem', 'imipenem', 'levofloxacin',
  'meropenem', 'minocycline', 'ofloxacin', 'pefloxacin',
  'piperacillin-tazobactam', 'trimethoprim-sulfamethoxazole'
);

-- A3. Check whether any existing resistance_observations rows could fail new constraints
SELECT
  count(*) AS total_obs,
  count(*) FILTER (WHERE is_published = true) AS published_obs,
  count(*) FILTER (WHERE surveillance_year IS NULL) AS null_year_obs,
  count(*) FILTER (WHERE number_resistant IS NOT NULL OR reported_resistance_pct IS NOT NULL) AS rows_with_r_values
FROM public.resistance_observations;

-- A4. Confirm Migrations 0001–0004 RLS, index, and view state
SELECT c.relname AS table_name, c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relkind = 'r'
ORDER BY c.relname;

SELECT tablename, policyname, cmd, roles
FROM pg_policies
WHERE schemaname = 'public'
ORDER BY tablename, policyname;

-- =============================================================================
-- PART B — POST-MIGRATION & POST-IMPORT VERIFICATION (Run AFTER Step 3 below)
-- =============================================================================

-- B1. Confirm exact staged pilot row counts & safety invariants
--     Expect: total_rows=164, published=0, eligible=0, non_pending=0, r_col_leaks=0
SELECT
  count(*) AS total_rows,
  count(*) FILTER (WHERE ro.is_published = true) AS published,
  count(*) FILTER (WHERE ro.publication_eligible = true) AS eligible,
  count(*) FILTER (WHERE ro.data_quality_status <> 'pending') AS non_pending,
  count(*) FILTER (
    WHERE ro.reported_measure_type <> 'resistant'
      AND (ro.number_resistant IS NOT NULL OR ro.reported_resistance_pct IS NOT NULL)
  ) AS r_col_leaks
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023';

-- B2. Confirm exact breakdown by source_table_ref and reported_measure_type
--     Expect: Table 3.7 (susceptible=65), Table 4.1 (susceptible=32, intermediate=4),
--             Table 5.1 (susceptible=21), Table 5.2 (susceptible=42)
SELECT
  ro.source_table_ref,
  ro.reported_measure_type,
  count(*) AS row_count,
  count(*) FILTER (WHERE ro.reported_percentage IS NULL) AS suppressed_pct_nulls
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
GROUP BY ro.source_table_ref, ro.reported_measure_type
ORDER BY ro.source_table_ref, ro.reported_measure_type;

-- B3. Confirm Table 3.7 preserves true data years 2017–2023 (NOT report year 2023)
SELECT ro.surveillance_year, count(*) AS row_count
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
  AND ro.source_table_ref = 'Table 3.7'
GROUP BY ro.surveillance_year
ORDER BY ro.surveillance_year;

-- B4. Confirm generated derived_reported_percentage matches reported_percentage within 0.25 pp
SELECT count(*) AS rounding_outliers
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
  AND ro.reported_percentage IS NOT NULL
  AND ABS(ro.derived_reported_percentage - ro.reported_percentage) > 0.25;
-- Expect: 0

-- B5. Confirm both public security-invoker views return 0 rows (all staged rows private!)
SELECT 'published_resistance_observations' AS view_name, count(*) AS public_rows
FROM public.published_resistance_observations
UNION ALL
SELECT 'published_surveillance_observations', count(*)
FROM public.published_surveillance_observations;
-- Expect: 0 for both views

-- B6. Confirm idempotency after re-running pilot_2023_staged_import.sql a second time:
--     B1 MUST still return total_rows = 164 (0 duplicates inserted).
