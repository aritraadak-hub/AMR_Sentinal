-- AMR Sentinel — Post-Import Read-Only Verification for Step 2A (NARS-Net 90 % R)
-- Strictly SELECT-only. Zero writes, zero schema changes, zero publications.
-- Returns ONE unified table (A1–A6) so every check is visible in a single
-- Supabase SQL Editor execution.

WITH narsnet AS (
  SELECT
    ro.id,
    d.slug,
    a.code AS antibiotic_code,
    ro.reported_measure_type,
    ro.reported_numerator,
    ro.reported_percentage,
    ro.number_resistant,
    ro.reported_resistance_pct,
    ro.data_quality_status,
    ro.publication_eligible,
    ro.is_published
  FROM public.resistance_observations ro
  JOIN public.datasets d ON d.id = ro.dataset_id
  JOIN public.antibiotics a ON a.id = ro.antibiotic_id
  WHERE d.slug IN (
    'narsnet-india-annual-report-2019',
    'narsnet-india-annual-report-2020',
    'narsnet-india-annual-report-2021'
  )
),
pilot AS (
  SELECT
    ro.reported_measure_type,
    ro.data_quality_status,
    ro.publication_eligible,
    ro.is_published
  FROM public.resistance_observations ro
  JOIN public.datasets d ON d.id = ro.dataset_id
  WHERE d.slug = 'icmr-amrsn-annual-report-2023'
)
SELECT
  'A1_narsnet_counts_by_year' AS check_id,
  'total=90 | 2019=36 | 2020=24 | 2021=30' AS expected,
  format(
    'total=%s | 2019=%s | 2020=%s | 2021=%s',
    COUNT(*),
    COUNT(*) FILTER (WHERE slug = 'narsnet-india-annual-report-2019'),
    COUNT(*) FILTER (WHERE slug = 'narsnet-india-annual-report-2020'),
    COUNT(*) FILTER (WHERE slug = 'narsnet-india-annual-report-2021')
  ) AS actual,
  CASE
    WHEN COUNT(*) = 90
     AND COUNT(*) FILTER (WHERE slug = 'narsnet-india-annual-report-2019') = 36
     AND COUNT(*) FILTER (WHERE slug = 'narsnet-india-annual-report-2020') = 24
     AND COUNT(*) FILTER (WHERE slug = 'narsnet-india-annual-report-2021') = 30
    THEN 'PASS' ELSE 'FAIL'
  END AS status
FROM narsnet

UNION ALL

SELECT
  'A2_narsnet_safety_flags',
  'published=0 | eligible=0 | non_pending=0',
  format(
    'published=%s | eligible=%s | non_pending=%s',
    COUNT(*) FILTER (WHERE is_published = true),
    COUNT(*) FILTER (WHERE publication_eligible = true),
    COUNT(*) FILTER (WHERE data_quality_status <> 'pending')
  ),
  CASE
    WHEN COUNT(*) = 90
     AND COUNT(*) FILTER (WHERE is_published = true) = 0
     AND COUNT(*) FILTER (WHERE publication_eligible = true) = 0
     AND COUNT(*) FILTER (WHERE data_quality_status <> 'pending') = 0
    THEN 'PASS' ELSE 'FAIL'
  END
FROM narsnet

UNION ALL

SELECT
  'A3_narsnet_polarity_and_counts',
  'non_resistant=0 | count_or_pct_mismatch=0',
  format(
    'non_resistant=%s | count_or_pct_mismatch=%s',
    COUNT(*) FILTER (WHERE reported_measure_type IS DISTINCT FROM 'resistant'),
    COUNT(*) FILTER (
      WHERE number_resistant IS DISTINCT FROM reported_numerator
         OR reported_resistance_pct IS DISTINCT FROM reported_percentage
    )
  ),
  CASE
    WHEN COUNT(*) = 90
     AND COUNT(*) FILTER (WHERE reported_measure_type IS DISTINCT FROM 'resistant') = 0
     AND COUNT(*) FILTER (
       WHERE number_resistant IS DISTINCT FROM reported_numerator
          OR reported_resistance_pct IS DISTINCT FROM reported_percentage
     ) = 0
    THEN 'PASS' ELSE 'FAIL'
  END
FROM narsnet

UNION ALL

SELECT
  'A4_quarantine_2019_nitrofurantoin',
  'leaks=0',
  format(
    'leaks=%s',
    COUNT(*) FILTER (
      WHERE slug = 'narsnet-india-annual-report-2019'
        AND antibiotic_code = 'nitrofurantoin'
    )
  ),
  CASE
    WHEN COUNT(*) FILTER (
      WHERE slug = 'narsnet-india-annual-report-2019'
        AND antibiotic_code = 'nitrofurantoin'
    ) = 0
    THEN 'PASS' ELSE 'FAIL'
  END
FROM narsnet

UNION ALL

SELECT
  'A5_pilot_2023_unchanged',
  'total=164 | S=160 | I=4 | R=0 | pub=0 | elig=0 | non_pending=0',
  format(
    'total=%s | S=%s | I=%s | R=%s | pub=%s | elig=%s | non_pending=%s',
    COUNT(*),
    COUNT(*) FILTER (WHERE reported_measure_type = 'susceptible'),
    COUNT(*) FILTER (WHERE reported_measure_type = 'intermediate'),
    COUNT(*) FILTER (WHERE reported_measure_type = 'resistant'),
    COUNT(*) FILTER (WHERE is_published = true),
    COUNT(*) FILTER (WHERE publication_eligible = true),
    COUNT(*) FILTER (WHERE data_quality_status <> 'pending')
  ),
  CASE
    WHEN COUNT(*) = 164
     AND COUNT(*) FILTER (WHERE reported_measure_type = 'susceptible') = 160
     AND COUNT(*) FILTER (WHERE reported_measure_type = 'intermediate') = 4
     AND COUNT(*) FILTER (WHERE reported_measure_type = 'resistant') = 0
     AND COUNT(*) FILTER (WHERE is_published = true) = 0
     AND COUNT(*) FILTER (WHERE publication_eligible = true) = 0
     AND COUNT(*) FILTER (WHERE data_quality_status <> 'pending') = 0
    THEN 'PASS' ELSE 'FAIL'
  END
FROM pilot

UNION ALL

SELECT
  'A6_public_views_hidden',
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
