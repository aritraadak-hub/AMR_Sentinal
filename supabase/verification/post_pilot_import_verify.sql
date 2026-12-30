-- =============================================================================
-- AMR Sentinel — Phase 04.8: Read-Only Post-Import Verification SQL
-- =============================================================================
-- Purpose:
--   Strictly READ-ONLY verification queries to execute in Supabase SQL Editor
--   AFTER manually applying data/processed/pilot_2023_staged_import.sql.
--
-- Safety:
--   - SELECT statements ONLY. Zero writes, zero DDL, zero side effects.
--   - Run each query individually to inspect its result grid in Supabase.
-- =============================================================================

-- P1. Exact pilot row count & core safety invariants
--     Expect: total_rows=164, published=0, eligible=0, non_pending=0, r_col_leaks=0
SELECT
  count(*) AS total_rows,
  count(*) FILTER (WHERE ro.is_published = true) AS published,
  count(*) FILTER (WHERE ro.publication_eligible = true) AS eligible,
  count(*) FILTER (WHERE ro.data_quality_status <> 'pending') AS non_pending,
  count(*) FILTER (
    WHERE ro.reported_measure_type <> 'resistant'
      AND (ro.number_resistant IS NOT NULL OR ro.reported_resistance_pct IS NOT NULL)
  ) AS r_col_leaks,
  count(*) FILTER (WHERE ro.reported_measure_type IS NULL) AS null_measure_type
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023';

-- P2. Breakdown by source_table_ref and reported_measure_type
--     Expect:
--       Table 3.7 | susceptible  | 65
--       Table 4.1 | intermediate |  4
--       Table 4.1 | susceptible  | 32
--       Table 5.1 | susceptible  | 21
--       Table 5.2 | susceptible  | 42
SELECT
  ro.source_table_ref,
  ro.reported_measure_type,
  count(*) AS row_count,
  count(*) FILTER (WHERE ro.reported_percentage IS NULL) AS suppressed_pct_nulls,
  count(*) FILTER (WHERE ro.number_tested < 30) AS small_n_lt_30
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
GROUP BY ro.source_table_ref, ro.reported_measure_type
ORDER BY ro.source_table_ref, ro.reported_measure_type;

-- P3. Verify Table 3.7 preserves true surveillance years 2017–2023 (NOT report year 2023)
SELECT
  ro.surveillance_year,
  ro.period_start_year,
  ro.period_end_year,
  count(*) AS row_count
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
  AND ro.source_table_ref = 'Table 3.7'
GROUP BY ro.surveillance_year, ro.period_start_year, ro.period_end_year
ORDER BY ro.surveillance_year;

-- P4. Verify generated derived_reported_percentage accuracy vs PDF-reported percentage
--     Expect: rounding_outliers = 0
SELECT
  count(*) AS comparable_rows,
  count(*) FILTER (
    WHERE ABS(ro.derived_reported_percentage - ro.reported_percentage) > 0.25
  ) AS rounding_outliers,
  MAX(ABS(ro.derived_reported_percentage - ro.reported_percentage)) AS max_abs_diff_pp
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
  AND ro.reported_percentage IS NOT NULL;

-- P5. Verify provenance completeness and zero-denominator exclusion
--     Expect: all defect counts = 0
SELECT
  count(*) FILTER (WHERE ro.source_report_name IS NULL OR btrim(ro.source_report_name) = '') AS missing_report_name,
  count(*) FILTER (WHERE ro.source_table_ref IS NULL OR btrim(ro.source_table_ref) = '') AS missing_table_ref,
  count(*) FILTER (WHERE ro.pdf_page IS NULL OR ro.pdf_page <= 0) AS invalid_pdf_page,
  count(*) FILTER (WHERE ro.printed_page IS NULL OR btrim(ro.printed_page) = '') AS missing_printed_page,
  count(*) FILTER (WHERE ro.extraction_method <> 'pdf_table_verified') AS unexpected_method,
  count(*) FILTER (WHERE ro.source_row_ref IS NULL OR btrim(ro.source_row_ref) = '') AS missing_row_ref,
  count(*) FILTER (WHERE ro.number_tested IS NULL OR ro.number_tested <= 0) AS zero_or_null_denominator
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023';

-- P6. Verify reference records staged cleanly and remain unpublished
SELECT 'countries (IND)' AS entity, count(*) AS total_rows, count(*) FILTER (WHERE is_published) AS published_rows
FROM public.countries WHERE iso3_code = 'IND'
UNION ALL
SELECT 'data_sources (icmr-amrsn)', count(*), count(*) FILTER (WHERE is_published)
FROM public.data_sources WHERE code = 'icmr-amrsn'
UNION ALL
SELECT 'datasets (2023 pilot)', count(*), count(*) FILTER (WHERE is_published)
FROM public.datasets WHERE slug = 'icmr-amrsn-annual-report-2023'
UNION ALL
SELECT 'organisms (pilot 4)', count(*), count(*) FILTER (WHERE is_published)
FROM public.organisms WHERE code IN (
  'acinetobacter-baumannii', 'klebsiella-pneumoniae', 'salmonella-typhi', 'salmonella-paratyphi-a'
)
UNION ALL
SELECT 'antibiotics (pilot 21)', count(*), count(*) FILTER (WHERE is_published)
FROM public.antibiotics WHERE code IN (
  'amikacin', 'ampicillin', 'azithromycin', 'cefepime', 'cefazolin',
  'cefixime', 'cefotaxime', 'ceftazidime', 'ceftriaxone', 'chloramphenicol',
  'ciprofloxacin', 'colistin', 'ertapenem', 'imipenem', 'levofloxacin',
  'meropenem', 'minocycline', 'ofloxacin', 'pefloxacin',
  'piperacillin-tazobactam', 'trimethoprim-sulfamethoxazole'
);

-- P7. Verify both public security-invoker views return ZERO rows (all pilot rows private)
SELECT 'published_resistance_observations' AS view_name, count(*) AS public_rows
FROM public.published_resistance_observations
UNION ALL
SELECT 'published_surveillance_observations', count(*)
FROM public.published_surveillance_observations;

-- P8. Verify duplicate natural keys remain zero
SELECT count(*) AS duplicate_key_groups
FROM (
  SELECT
    ro.dataset_id, ro.country_id, ro.organism_id, ro.antibiotic_id,
    COALESCE(ro.surveillance_year, -1),
    COALESCE(ro.period_start_year, -1),
    COALESCE(ro.period_end_year, -1),
    COALESCE(lower(btrim(ro.reported_measure_type)), ''),
    COALESCE(lower(btrim(ro.specimen_scope)), lower(btrim(ro.specimen_category)), ''),
    COALESCE(lower(btrim(ro.care_setting)), ''),
    COALESCE(lower(btrim(ro.subnational_region)), ''),
    COALESCE(lower(btrim(ro.age_group)), ''),
    COALESCE(lower(btrim(ro.stratification_label)), '')
  FROM public.resistance_observations ro
  JOIN public.datasets d ON d.id = ro.dataset_id
  WHERE d.slug = 'icmr-amrsn-annual-report-2023'
  GROUP BY 1,2,3,4,5,6,7,8,9,10,11,12,13
  HAVING count(*) > 1
) dup;
-- Expect: 0

-- P9. Confirm key Migration 0005 CHECK constraints backing negative tests A–E are active
--     (read-only confirmation since Supabase SQL Editor sometimes hides RAISE NOTICE output)
SELECT
  conname AS constraint_name,
  CASE WHEN convalidated THEN 'ACTIVE_VALIDATED' ELSE 'NOT_VALIDATED' END AS status,
  pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
  AND conname IN (
    'obs_measure_polarity_isolation',
    'obs_publication_gate',
    'obs_year_or_period_required',
    'obs_reported_measure_type_check',
    'obs_reported_numerator_lte_tested'
  )
ORDER BY conname;
