-- =============================================================================
-- AMR Sentinel — Unified Read-Only Post-Staging Verification SQL (C1–C6)
-- =============================================================================
-- Strictly SELECT-only. Run in Supabase SQL Editor AFTER manually executing:
--   1. Pilot 2023 (already staged live: 164 rows = 160 S + 4 I)
--   2. data/processed/narsnet_step2a_staged_import.sql   (90 R rows)
--   3. data/processed/step2d_icmr_2023_import_draft.sql  (551 S rows)
-- Expected combined total: 805 unpublished, pending, ineligible observations.
-- Zero modifications, zero writes, zero publications.
-- =============================================================================

-- C1: Per-dataset & per-measure breakdown + safety flags
-- Expected:
--   icmr-amrsn-annual-report-2023 | intermediate | 4   | 0 | 0 | 0
--   icmr-amrsn-annual-report-2023 | susceptible  | 711 | 0 | 0 | 0
--   narsnet-india-annual-report-2019 | resistant | 36  | 0 | 0 | 0
--   narsnet-india-annual-report-2020 | resistant | 24  | 0 | 0 | 0
--   narsnet-india-annual-report-2021 | resistant | 30  | 0 | 0 | 0
SELECT
  d.slug AS dataset_slug,
  ro.reported_measure_type,
  COUNT(*) AS row_count,
  COUNT(*) FILTER (WHERE ro.is_published = true) AS published_count,
  COUNT(*) FILTER (WHERE ro.publication_eligible = true) AS eligible_count,
  COUNT(*) FILTER (WHERE ro.data_quality_status <> 'pending') AS non_pending_count
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
GROUP BY d.slug, ro.reported_measure_type
ORDER BY d.slug, ro.reported_measure_type;

-- C2: Global measure-polarity isolation & count consistency (expect all 0)
SELECT
  COUNT(*) FILTER (
    WHERE ro.reported_measure_type IS DISTINCT FROM 'resistant'
      AND (ro.number_resistant IS NOT NULL OR ro.reported_resistance_pct IS NOT NULL)
  ) AS non_resistant_with_r_cols,
  COUNT(*) FILTER (
    WHERE ro.reported_measure_type = 'resistant'
      AND (
        ro.number_resistant IS DISTINCT FROM ro.reported_numerator
        OR ro.reported_resistance_pct IS DISTINCT FROM ro.reported_percentage
      )
  ) AS resistant_count_mismatches,
  COUNT(*) FILTER (WHERE ro.reported_measure_type IS NULL) AS null_measure_types
FROM public.resistance_observations ro;

-- C3: Combined quarantine exclusion check across NARS-Net (2) & Step 2D (61) (expect 0)
SELECT
  COUNT(*) FILTER (
    WHERE d.slug = 'narsnet-india-annual-report-2019'
      AND a.code = 'nitrofurantoin'
  ) AS narsnet_2019_nitrofurantoin_leaks,
  COUNT(*) FILTER (
    WHERE d.slug = 'icmr-amrsn-annual-report-2023'
      AND (
        (ro.source_table_ref = 'Table 3.11' AND ro.subnational_region = 'RC7' AND a.code = 'levofloxacin')
        OR (ro.source_table_ref = 'Table 7.3' AND ro.subnational_region = 'RC2' AND a.code = 'tigecycline')
        OR (ro.source_table_ref = 'Table 7.3' AND ro.subnational_region = 'RC3' AND a.code = 'teicoplanin')
      )
  ) AS step2d_pdf_error_leaks,
  COUNT(*) FILTER (
    WHERE ro.number_tested IS NULL OR ro.number_tested <= 0
  ) AS zero_or_null_denominators
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
JOIN public.antibiotics a ON a.id = ro.antibiotic_id;

-- C4: Global duplicate v2 natural-key check across all 805 rows (expect 0 rows)
SELECT
  ro.dataset_id,
  ro.country_id,
  ro.organism_id,
  ro.antibiotic_id,
  COALESCE(ro.surveillance_year, -1) AS eff_year,
  COALESCE(ro.period_start_year, -1) AS eff_start,
  COALESCE(ro.period_end_year, -1) AS eff_end,
  COALESCE(lower(btrim(ro.reported_measure_type)), '') AS eff_measure,
  COALESCE(lower(btrim(ro.specimen_scope)), lower(btrim(ro.specimen_category)), '') AS eff_specimen,
  COALESCE(lower(btrim(ro.care_setting)), '') AS eff_care,
  COALESCE(lower(btrim(ro.subnational_region)), '') AS eff_region,
  COALESCE(lower(btrim(ro.age_group)), '') AS eff_age,
  COALESCE(lower(btrim(ro.stratification_label)), '') AS eff_strat,
  COUNT(*) AS dup_count
FROM public.resistance_observations ro
GROUP BY
  ro.dataset_id,
  ro.country_id,
  ro.organism_id,
  ro.antibiotic_id,
  COALESCE(ro.surveillance_year, -1),
  COALESCE(ro.period_start_year, -1),
  COALESCE(ro.period_end_year, -1),
  COALESCE(lower(btrim(ro.reported_measure_type)), ''),
  COALESCE(lower(btrim(ro.specimen_scope)), lower(btrim(ro.specimen_category)), ''),
  COALESCE(lower(btrim(ro.care_setting)), ''),
  COALESCE(lower(btrim(ro.subnational_region)), ''),
  COALESCE(lower(btrim(ro.age_group)), ''),
  COALESCE(lower(btrim(ro.stratification_label)), '')
HAVING COUNT(*) > 1;

-- C5: Combined total + unpublished reference check (expect total_observations = 805, all published = 0)
SELECT
  (SELECT COUNT(*) FROM public.resistance_observations) AS total_observations,
  (SELECT COUNT(*) FROM public.resistance_observations WHERE is_published = true) AS published_observations,
  (SELECT COUNT(*) FROM public.datasets WHERE is_published = true) AS published_datasets,
  (SELECT COUNT(*) FROM public.data_sources WHERE is_published = true) AS published_sources,
  (SELECT COUNT(*) FROM public.organisms WHERE is_published = true) AS published_organisms,
  (SELECT COUNT(*) FROM public.antibiotics WHERE is_published = true) AS published_antibiotics,
  (SELECT COUNT(*) FROM public.countries WHERE is_published = true) AS published_countries,
  (
    SELECT p.code
    FROM public.organisms c
    LEFT JOIN public.organisms p ON p.id = c.parent_organism_id
    WHERE c.code = 'mrsa'
  ) AS mrsa_parent_code;

-- C6: Public views exposure guard (expect 0 rows in both views)
SELECT 'published_resistance_observations' AS view_name, COUNT(*) AS visible_rows
FROM public.published_resistance_observations
UNION ALL
SELECT 'published_surveillance_observations' AS view_name, COUNT(*) AS visible_rows
FROM public.published_surveillance_observations;
