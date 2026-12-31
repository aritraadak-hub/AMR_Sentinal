-- =============================================================================
-- AMR Sentinel — Post-Import Read-Only Verification SQL (Step 2D)
-- =============================================================================
-- Strictly SELECT-only. Safe to execute in Supabase SQL Editor after manually
-- running data/processed/step2d_icmr_2023_import_draft.sql.
-- Zero modifications, zero writes, zero publications.
-- =============================================================================

-- D1: Exact Step 2D row counts by source table (expect 173 + 172 + 192 + 14 = 551)
SELECT
  ro.source_table_ref,
  o.scientific_name AS organism,
  COUNT(*) AS row_count,
  COUNT(*) FILTER (WHERE ro.reported_measure_type = 'susceptible') AS susceptible_count,
  COUNT(*) FILTER (WHERE ro.is_published = true) AS published_count,
  COUNT(*) FILTER (WHERE ro.publication_eligible = true) AS eligible_count,
  COUNT(*) FILTER (WHERE ro.data_quality_status <> 'pending') AS non_pending_count
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
JOIN public.organisms o ON o.id = ro.organism_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
  AND ro.source_table_ref IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9')
GROUP BY ro.source_table_ref, o.scientific_name
ORDER BY ro.source_table_ref;

-- D2: Resistance-column leak check (expect 0 rows)
SELECT COUNT(*) AS resistance_column_leaks
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
  AND ro.source_table_ref IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9')
  AND (
    ro.reported_measure_type IS DISTINCT FROM 'susceptible'
    OR ro.number_resistant IS NOT NULL
    OR ro.reported_resistance_pct IS NOT NULL
  );

-- D3: Quarantined PDF printing-error exclusion check (expect 0 rows)
SELECT COUNT(*) AS quarantined_pdf_error_leaks
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
JOIN public.antibiotics a ON a.id = ro.antibiotic_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
  AND (
    (ro.source_table_ref = 'Table 3.11' AND ro.subnational_region = 'RC7' AND a.code = 'levofloxacin')
    OR (ro.source_table_ref = 'Table 7.3' AND ro.subnational_region = 'RC2' AND a.code = 'tigecycline')
    OR (ro.source_table_ref = 'Table 7.3' AND ro.subnational_region = 'RC3' AND a.code = 'teicoplanin')
    OR (ro.source_table_ref IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9') AND (ro.number_tested IS NULL OR ro.number_tested <= 0))
  );

-- D4: Duplicate natural-key group check mirroring uidx_resistance_observations_v2_natural_key (expect 0 rows)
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
JOIN public.datasets d ON d.id = ro.dataset_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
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

-- D5: MRSA phenotype subset parent-link check (expect 1 row: is_phenotype_subset=true, parent='staphylococcus-aureus')
SELECT
  c.code AS organism_code,
  c.is_phenotype_subset,
  p.code AS parent_code,
  c.ncbi_taxon_id,
  c.is_published
FROM public.organisms c
LEFT JOIN public.organisms p ON p.id = c.parent_organism_id
WHERE c.code = 'mrsa';

-- D6: Combined staged observation counts across all networks (expect 805 if pilot + 2A + 2D all staged)
SELECT
  ds.code AS network_code,
  ro.reported_measure_type,
  COUNT(*) AS total_rows,
  COUNT(*) FILTER (WHERE ro.is_published = true) AS published_rows
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
JOIN public.data_sources ds ON ds.id = d.data_source_id
GROUP BY ds.code, ro.reported_measure_type
ORDER BY ds.code, ro.reported_measure_type;

-- D7: Public views safety check (expect 0 rows in both public views)
SELECT 'published_resistance_observations' AS view_name, COUNT(*) AS visible_rows
FROM public.published_resistance_observations
UNION ALL
SELECT 'published_surveillance_observations' AS view_name, COUNT(*) AS visible_rows
FROM public.published_surveillance_observations;
