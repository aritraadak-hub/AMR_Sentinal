-- =============================================================================
-- AMR Sentinel — Pre-Import Read-Only Preflight SQL (Step 2F)
-- =============================================================================
-- Strictly SELECT-only. Run in Supabase SQL Editor BEFORE manually executing
-- data/processed/step2d_icmr_2023_import_draft.sql.
-- Zero modifications, zero writes, zero publications.
-- =============================================================================

-- P1: Confirm Migration 0005 schema columns & security-invoker views exist
-- Expected: 1 row with has_v2_cols = true AND has_both_views = true
SELECT
  (
    SELECT COUNT(*) = 6
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'resistance_observations'
      AND column_name IN (
        'reported_measure_type',
        'reported_numerator',
        'reported_percentage',
        'subnational_region',
        'specimen_scope',
        'publication_eligible'
      )
  ) AS has_v2_cols,
  (
    SELECT COUNT(*) = 2
    FROM information_schema.views
    WHERE table_schema = 'public'
      AND table_name IN (
        'published_resistance_observations',
        'published_surveillance_observations'
      )
  ) AS has_both_views;

-- P2: Baseline observation counts by dataset & measure type
-- Expected before Step 2D: icmr-amrsn-annual-report-2023 has 160 susceptible + 4 intermediate (0 published)
-- (narsnet rows appear only if Step 2A SQL was already run)
SELECT
  d.slug AS dataset_slug,
  ro.reported_measure_type,
  COUNT(*) AS existing_rows,
  COUNT(*) FILTER (WHERE ro.is_published = true) AS published_rows
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
GROUP BY d.slug, ro.reported_measure_type
ORDER BY d.slug, ro.reported_measure_type;

-- P3: Baseline dataset & organism status (icmr-amrsn dataset + staphylococcus-aureus / mrsa)
-- Expected: dataset exists (status='draft', is_published=false); mrsa absent or unpublished subset
SELECT
  d.slug,
  d.status,
  d.validation_status,
  d.is_published,
  (SELECT COUNT(*) FROM public.organisms o WHERE o.code = 'staphylococcus-aureus') AS s_aureus_count,
  (SELECT COUNT(*) FROM public.organisms o WHERE o.code = 'mrsa') AS mrsa_count
FROM public.datasets d
WHERE d.slug = 'icmr-amrsn-annual-report-2023';

-- P4: Conflict check — confirm ZERO Step 2D table rows already exist
-- Expected: step2d_existing_rows = 0
SELECT COUNT(*) AS step2d_existing_rows
FROM public.resistance_observations ro
JOIN public.datasets d ON d.id = ro.dataset_id
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
  AND ro.source_table_ref IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9');

-- P5: Public views baseline safety check
-- Expected: 0 visible rows in both public views
SELECT 'published_resistance_observations' AS view_name, COUNT(*) AS visible_rows
FROM public.published_resistance_observations
UNION ALL
SELECT 'published_surveillance_observations' AS view_name, COUNT(*) AS visible_rows
FROM public.published_surveillance_observations;
