-- AMR Sentinel — Single-Table Unified Read-Only Verification for Combined 805 Rows (U1–U8)
-- Strictly SELECT-only. Zero writes, zero schema changes, zero publications.
-- Returns ONE result table so Supabase SQL Editor displays every check in a single run
-- after executing data/processed/step2d_icmr_2023_import_draft.sql.

WITH obs AS (
  SELECT
    ro.id,
    ro.dataset_id,
    d.slug,
    ro.country_id,
    ro.organism_id,
    ro.antibiotic_id,
    a.code AS antibiotic_code,
    ro.surveillance_year,
    ro.period_start_year,
    ro.period_end_year,
    ro.reported_measure_type,
    ro.specimen_scope,
    ro.specimen_category,
    ro.care_setting,
    ro.subnational_region,
    ro.age_group,
    ro.stratification_label,
    ro.number_tested,
    ro.reported_numerator,
    ro.reported_percentage,
    ro.number_resistant,
    ro.reported_resistance_pct,
    ro.source_table_ref,
    ro.data_quality_status,
    ro.publication_eligible,
    ro.is_published
  FROM public.resistance_observations ro
  JOIN public.datasets d ON d.id = ro.dataset_id
  JOIN public.antibiotics a ON a.id = ro.antibiotic_id
),
dup_groups AS (
  SELECT 1
  FROM obs
  GROUP BY
    dataset_id,
    country_id,
    organism_id,
    antibiotic_id,
    COALESCE(surveillance_year, -1),
    COALESCE(period_start_year, -1),
    COALESCE(period_end_year, -1),
    COALESCE(lower(btrim(reported_measure_type)), ''),
    COALESCE(lower(btrim(specimen_scope)), lower(btrim(specimen_category)), ''),
    COALESCE(lower(btrim(care_setting)), ''),
    COALESCE(lower(btrim(subnational_region)), ''),
    COALESCE(lower(btrim(age_group)), ''),
    COALESCE(lower(btrim(stratification_label)), '')
  HAVING COUNT(*) > 1
)
SELECT
  'U1_step2d_table_counts' AS check_id,
  'total=551 | T3.10=173 | T3.11=172 | T7.3=192 | T7.9=14' AS expected,
  format(
    'total=%s | T3.10=%s | T3.11=%s | T7.3=%s | T7.9=%s',
    COUNT(*),
    COUNT(*) FILTER (WHERE source_table_ref = 'Table 3.10'),
    COUNT(*) FILTER (WHERE source_table_ref = 'Table 3.11'),
    COUNT(*) FILTER (WHERE source_table_ref = 'Table 7.3'),
    COUNT(*) FILTER (WHERE source_table_ref = 'Table 7.9')
  ) AS actual,
  CASE
    WHEN COUNT(*) = 551
     AND COUNT(*) FILTER (WHERE source_table_ref = 'Table 3.10') = 173
     AND COUNT(*) FILTER (WHERE source_table_ref = 'Table 3.11') = 172
     AND COUNT(*) FILTER (WHERE source_table_ref = 'Table 7.3') = 192
     AND COUNT(*) FILTER (WHERE source_table_ref = 'Table 7.9') = 14
    THEN 'PASS' ELSE 'FAIL'
  END AS status
FROM obs
WHERE slug = 'icmr-amrsn-annual-report-2023'
  AND source_table_ref IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9')

UNION ALL

SELECT
  'U2_pilot_2023_unchanged',
  'total=164 | S=160 | I=4 | R=0',
  format(
    'total=%s | S=%s | I=%s | R=%s',
    COUNT(*),
    COUNT(*) FILTER (WHERE reported_measure_type = 'susceptible'),
    COUNT(*) FILTER (WHERE reported_measure_type = 'intermediate'),
    COUNT(*) FILTER (WHERE reported_measure_type = 'resistant')
  ),
  CASE
    WHEN COUNT(*) = 164
     AND COUNT(*) FILTER (WHERE reported_measure_type = 'susceptible') = 160
     AND COUNT(*) FILTER (WHERE reported_measure_type = 'intermediate') = 4
     AND COUNT(*) FILTER (WHERE reported_measure_type = 'resistant') = 0
    THEN 'PASS' ELSE 'FAIL'
  END
FROM obs
WHERE slug = 'icmr-amrsn-annual-report-2023'
  AND source_table_ref NOT IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9')

UNION ALL

SELECT
  'U3_narsnet_step2a_unchanged',
  'total=90 | 2019=36 | 2020=24 | 2021=30',
  format(
    'total=%s | 2019=%s | 2020=%s | 2021=%s',
    COUNT(*),
    COUNT(*) FILTER (WHERE slug = 'narsnet-india-annual-report-2019'),
    COUNT(*) FILTER (WHERE slug = 'narsnet-india-annual-report-2020'),
    COUNT(*) FILTER (WHERE slug = 'narsnet-india-annual-report-2021')
  ),
  CASE
    WHEN COUNT(*) = 90
     AND COUNT(*) FILTER (WHERE slug = 'narsnet-india-annual-report-2019') = 36
     AND COUNT(*) FILTER (WHERE slug = 'narsnet-india-annual-report-2020') = 24
     AND COUNT(*) FILTER (WHERE slug = 'narsnet-india-annual-report-2021') = 30
    THEN 'PASS' ELSE 'FAIL'
  END
FROM obs
WHERE slug IN (
  'narsnet-india-annual-report-2019',
  'narsnet-india-annual-report-2020',
  'narsnet-india-annual-report-2021'
)

UNION ALL

SELECT
  'U4_combined_totals_and_safety',
  'total=805 | R=90 | S=711 | I=4 | pub=0 | elig=0 | non_pending=0',
  format(
    'total=%s | R=%s | S=%s | I=%s | pub=%s | elig=%s | non_pending=%s',
    COUNT(*),
    COUNT(*) FILTER (WHERE reported_measure_type = 'resistant'),
    COUNT(*) FILTER (WHERE reported_measure_type = 'susceptible'),
    COUNT(*) FILTER (WHERE reported_measure_type = 'intermediate'),
    COUNT(*) FILTER (WHERE is_published = true),
    COUNT(*) FILTER (WHERE publication_eligible = true),
    COUNT(*) FILTER (WHERE data_quality_status <> 'pending')
  ),
  CASE
    WHEN COUNT(*) = 805
     AND COUNT(*) FILTER (WHERE reported_measure_type = 'resistant') = 90
     AND COUNT(*) FILTER (WHERE reported_measure_type = 'susceptible') = 711
     AND COUNT(*) FILTER (WHERE reported_measure_type = 'intermediate') = 4
     AND COUNT(*) FILTER (WHERE is_published = true) = 0
     AND COUNT(*) FILTER (WHERE publication_eligible = true) = 0
     AND COUNT(*) FILTER (WHERE data_quality_status <> 'pending') = 0
    THEN 'PASS' ELSE 'FAIL'
  END
FROM obs

UNION ALL

SELECT
  'U5_global_polarity_and_counts',
  'non_r_with_r_cols=0 | r_mismatch=0 | null_measure=0 | zero_denom=0',
  format(
    'non_r_with_r_cols=%s | r_mismatch=%s | null_measure=%s | zero_denom=%s',
    COUNT(*) FILTER (
      WHERE reported_measure_type IS DISTINCT FROM 'resistant'
        AND (number_resistant IS NOT NULL OR reported_resistance_pct IS NOT NULL)
    ),
    COUNT(*) FILTER (
      WHERE reported_measure_type = 'resistant'
        AND (
          number_resistant IS DISTINCT FROM reported_numerator
          OR reported_resistance_pct IS DISTINCT FROM reported_percentage
        )
    ),
    COUNT(*) FILTER (WHERE reported_measure_type IS NULL),
    COUNT(*) FILTER (WHERE number_tested IS NULL OR number_tested <= 0)
  ),
  CASE
    WHEN COUNT(*) FILTER (
      WHERE reported_measure_type IS DISTINCT FROM 'resistant'
        AND (number_resistant IS NOT NULL OR reported_resistance_pct IS NOT NULL)
    ) = 0
     AND COUNT(*) FILTER (
       WHERE reported_measure_type = 'resistant'
         AND (
           number_resistant IS DISTINCT FROM reported_numerator
           OR reported_resistance_pct IS DISTINCT FROM reported_percentage
         )
     ) = 0
     AND COUNT(*) FILTER (WHERE reported_measure_type IS NULL) = 0
     AND COUNT(*) FILTER (WHERE number_tested IS NULL OR number_tested <= 0) = 0
    THEN 'PASS' ELSE 'FAIL'
  END
FROM obs

UNION ALL

SELECT
  'U6_quarantine_and_pdf_errors',
  'narsnet_2019_nitro=0 | step2d_pdf_errors=0 | dup_groups=0',
  format(
    'narsnet_2019_nitro=%s | step2d_pdf_errors=%s | dup_groups=%s',
    COUNT(*) FILTER (
      WHERE slug = 'narsnet-india-annual-report-2019'
        AND antibiotic_code = 'nitrofurantoin'
    ),
    COUNT(*) FILTER (
      WHERE slug = 'icmr-amrsn-annual-report-2023'
        AND (
          (source_table_ref = 'Table 3.11' AND subnational_region = 'RC7' AND antibiotic_code = 'levofloxacin')
          OR (source_table_ref = 'Table 7.3' AND subnational_region = 'RC2' AND antibiotic_code = 'tigecycline')
          OR (source_table_ref = 'Table 7.3' AND subnational_region = 'RC3' AND antibiotic_code = 'teicoplanin')
        )
    ),
    (SELECT COUNT(*) FROM dup_groups)
  ),
  CASE
    WHEN COUNT(*) FILTER (
      WHERE slug = 'narsnet-india-annual-report-2019'
        AND antibiotic_code = 'nitrofurantoin'
    ) = 0
     AND COUNT(*) FILTER (
       WHERE slug = 'icmr-amrsn-annual-report-2023'
         AND (
           (source_table_ref = 'Table 3.11' AND subnational_region = 'RC7' AND antibiotic_code = 'levofloxacin')
           OR (source_table_ref = 'Table 7.3' AND subnational_region = 'RC2' AND antibiotic_code = 'tigecycline')
           OR (source_table_ref = 'Table 7.3' AND subnational_region = 'RC3' AND antibiotic_code = 'teicoplanin')
         )
     ) = 0
     AND (SELECT COUNT(*) FROM dup_groups) = 0
    THEN 'PASS' ELSE 'FAIL'
  END
FROM obs

UNION ALL

SELECT
  'U7_mrsa_hierarchy_and_refs',
  'mrsa_parent=staphylococcus-aureus | mrsa_taxon=NULL | published_refs=0',
  format(
    'mrsa_parent=%s | mrsa_taxon=%s | published_refs=%s',
    COALESCE((
      SELECT p.code
      FROM public.organisms c
      LEFT JOIN public.organisms p ON p.id = c.parent_organism_id
      WHERE c.code = 'mrsa'
    ), 'MISSING'),
    COALESCE((
      SELECT ncbi_taxon_id::text
      FROM public.organisms
      WHERE code = 'mrsa'
    ), 'NULL'),
    (
      (SELECT COUNT(*) FROM public.datasets WHERE is_published = true)
      + (SELECT COUNT(*) FROM public.data_sources WHERE is_published = true)
      + (SELECT COUNT(*) FROM public.organisms WHERE is_published = true)
      + (SELECT COUNT(*) FROM public.antibiotics WHERE is_published = true)
      + (SELECT COUNT(*) FROM public.countries WHERE is_published = true)
    )
  ),
  CASE
    WHEN (
      SELECT p.code
      FROM public.organisms c
      LEFT JOIN public.organisms p ON p.id = c.parent_organism_id
      WHERE c.code = 'mrsa'
    ) = 'staphylococcus-aureus'
     AND (
       SELECT ncbi_taxon_id
       FROM public.organisms
       WHERE code = 'mrsa'
     ) IS NULL
     AND (
       (SELECT COUNT(*) FROM public.datasets WHERE is_published = true)
       + (SELECT COUNT(*) FROM public.data_sources WHERE is_published = true)
       + (SELECT COUNT(*) FROM public.organisms WHERE is_published = true)
       + (SELECT COUNT(*) FROM public.antibiotics WHERE is_published = true)
       + (SELECT COUNT(*) FROM public.countries WHERE is_published = true)
     ) = 0
    THEN 'PASS' ELSE 'FAIL'
  END

UNION ALL

SELECT
  'U8_public_views_hidden',
  'published_resistance=0 | published_surveillance=0',
  format(
    'published_resistance=%s | published_surveillance=%s',
    (SELECT COUNT(*) FROM public.published_resistance_observations),
    (SELECT COUNT(*) FROM public.published_surveillance_observations)
  ),
  CASE
    WHEN (SELECT COUNT(*) FROM public.published_resistance_observations) = 0
     AND (SELECT COUNT(*) FROM public.published_surveillance_observations) = 0
    THEN 'PASS' ELSE 'FAIL'
  END

ORDER BY check_id;
