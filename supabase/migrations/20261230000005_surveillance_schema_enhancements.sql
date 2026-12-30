-- =============================================================================
-- AMR Sentinel — Migration 0005: Surveillance Schema Enhancements
-- =============================================================================
-- Purpose:
--   Extends the Phase 3 schema (without modifying migrations 0001–0004) to fix
--   scientific modeling gaps identified during Phase 04.3 validation:
--     1. Explicit reported_measure_type ('resistant', 'susceptible',
--        'intermediate', 'non_susceptible') with NO default to 'resistant'.
--     2. Separate reported_numerator / reported_percentage / derived column
--        and DB-level guard forbidding %S/%I/%NS inside resistance columns.
--     3. Multi-year surveillance period support (period_start_year,
--        period_end_year, period_label); allows surveillance_year to be NULL
--        only when a valid period range is supplied.
--     4. Subnational region & stratification_label columns.
--     5. Structured specimen_scope column alongside legacy specimen_category.
--     6. Organism phenotype subset hierarchy (is_phenotype_subset,
--        parent_organism_id) so MRSA/MSSA never double-count with S. aureus.
--     7. Report, table, PDF/printed page, footnote, and extraction_method
--        provenance fields.
--     8. Enhanced natural uniqueness index incorporating measure type, period,
--        specimen scope, subnational region, and stratification label.
--     9. Explicit publication_eligible flag + CHECK + hardened RLS policy
--        preventing publication of unverified or unknown-measure observations.
--
-- Safety:
--   - Additive, non-destructive column/constraint updates preserving existing
--     tables and rows.
--   - Wrapped in BEGIN ... COMMIT so any failure rolls back atomically.
--   - Do NOT execute automatically; apply manually in Supabase SQL Editor after
--     review.
-- =============================================================================

BEGIN;

-- -----------------------------------------------------------------------------
-- 1. Organism phenotype subset hierarchy (public.organisms)
-- -----------------------------------------------------------------------------
ALTER TABLE public.organisms
  ADD COLUMN IF NOT EXISTS is_phenotype_subset boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS parent_organism_id uuid NULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.organisms'::regclass
      AND conname = 'organisms_parent_organism_id_fkey'
  ) THEN
    ALTER TABLE public.organisms
      ADD CONSTRAINT organisms_parent_organism_id_fkey
      FOREIGN KEY (parent_organism_id) REFERENCES public.organisms(id)
      ON DELETE RESTRICT;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.organisms'::regclass
      AND conname = 'organisms_no_self_parent'
  ) THEN
    ALTER TABLE public.organisms
      ADD CONSTRAINT organisms_no_self_parent
      CHECK (parent_organism_id IS NULL OR parent_organism_id <> id);
  END IF;
END;
$$;

CREATE INDEX IF NOT EXISTS idx_organisms_parent_organism_id
  ON public.organisms (parent_organism_id)
  WHERE parent_organism_id IS NOT NULL;

COMMENT ON COLUMN public.organisms.is_phenotype_subset IS
  'True for phenotype subsets such as MRSA/MSSA that must not be double-counted with parent species totals.';

COMMENT ON COLUMN public.organisms.parent_organism_id IS
  'Optional parent species reference for phenotype subsets (e.g., MRSA -> Staphylococcus aureus).';

-- -----------------------------------------------------------------------------
-- 2. Enhance public.resistance_observations
--    Preserves existing columns and strictly forbids defaulting unknown measure
--    polarity to 'resistant'.
-- -----------------------------------------------------------------------------
ALTER TABLE public.resistance_observations
  -- Measure polarity (NO default — unknown MUST remain NULL until verified)
  ADD COLUMN IF NOT EXISTS reported_measure_type text NULL,
  ADD COLUMN IF NOT EXISTS number_non_susceptible integer NULL,
  ADD COLUMN IF NOT EXISTS reported_numerator integer NULL,
  ADD COLUMN IF NOT EXISTS reported_percentage numeric(6,3) NULL,

  -- Multi-year surveillance periods (e.g., 2017-18)
  ADD COLUMN IF NOT EXISTS period_start_year smallint NULL,
  ADD COLUMN IF NOT EXISTS period_end_year smallint NULL,
  ADD COLUMN IF NOT EXISTS period_label text NULL,

  -- Subnational regions, stratification, and structured specimen scope
  ADD COLUMN IF NOT EXISTS subnational_region text NULL,
  ADD COLUMN IF NOT EXISTS stratification_label text NULL,
  ADD COLUMN IF NOT EXISTS specimen_scope text NULL,

  -- Table/page/method provenance
  ADD COLUMN IF NOT EXISTS source_report_name text NULL,
  ADD COLUMN IF NOT EXISTS source_table_ref text NULL,
  ADD COLUMN IF NOT EXISTS pdf_page integer NULL,
  ADD COLUMN IF NOT EXISTS printed_page text NULL,
  ADD COLUMN IF NOT EXISTS extraction_method text NULL,
  ADD COLUMN IF NOT EXISTS source_footnote text NULL,

  -- Explicit publication eligibility gate
  ADD COLUMN IF NOT EXISTS publication_eligible boolean NOT NULL DEFAULT false;

-- Allow multi-year observations to omit single surveillance_year when both
-- period_start_year and period_end_year are populated.
ALTER TABLE public.resistance_observations
  ALTER COLUMN surveillance_year DROP NOT NULL;

-- Derived reported percentage matching reported_measure_type (never converts S/I to R)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_attribute
    WHERE attrelid = 'public.resistance_observations'::regclass
      AND attname = 'derived_reported_percentage'
      AND NOT attisdropped
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD COLUMN derived_reported_percentage numeric(6,3) GENERATED ALWAYS AS (
        CASE
          WHEN number_tested IS NOT NULL
            AND number_tested > 0
            AND reported_numerator IS NOT NULL
          THEN ROUND((reported_numerator::numeric / number_tested::numeric) * 100, 3)
          ELSE reported_percentage
        END
      ) STORED;
  END IF;
END;
$$;

-- -----------------------------------------------------------------------------
-- 3. Scientific Validation Constraints (idempotent via pg_constraint)
-- -----------------------------------------------------------------------------
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_reported_measure_type_check'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_reported_measure_type_check
      CHECK (
        reported_measure_type IS NULL
        OR reported_measure_type IN (
          'resistant',
          'susceptible',
          'intermediate',
          'non_susceptible'
        )
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_number_non_susceptible_non_negative'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_number_non_susceptible_non_negative
      CHECK (number_non_susceptible IS NULL OR number_non_susceptible >= 0);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_reported_numerator_non_negative'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_reported_numerator_non_negative
      CHECK (reported_numerator IS NULL OR reported_numerator >= 0);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_reported_numerator_lte_tested'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_reported_numerator_lte_tested
      CHECK (
        number_tested IS NULL
        OR reported_numerator IS NULL
        OR reported_numerator <= number_tested
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_reported_percentage_range'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_reported_percentage_range
      CHECK (
        reported_percentage IS NULL
        OR (reported_percentage >= 0 AND reported_percentage <= 100)
      );
  END IF;

  -- Prevent storing S / I / non-susceptible values inside R-only columns
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_measure_polarity_isolation'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_measure_polarity_isolation
      CHECK (
        reported_measure_type IS NULL
        OR reported_measure_type = 'resistant'
        OR (number_resistant IS NULL AND reported_resistance_pct IS NULL)
      );
  END IF;

  -- Period checks: require either single surveillance_year OR complete range
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_period_start_year_check'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_period_start_year_check
      CHECK (period_start_year IS NULL OR period_start_year BETWEEN 1900 AND 2100);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_period_end_year_check'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_period_end_year_check
      CHECK (period_end_year IS NULL OR period_end_year BETWEEN 1900 AND 2100);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_period_range_check'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_period_range_check
      CHECK (
        period_start_year IS NULL
        OR period_end_year IS NULL
        OR period_end_year >= period_start_year
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_year_or_period_required'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_year_or_period_required
      CHECK (
        surveillance_year IS NOT NULL
        OR (period_start_year IS NOT NULL AND period_end_year IS NOT NULL)
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_subnational_region_not_blank'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_subnational_region_not_blank
      CHECK (subnational_region IS NULL OR btrim(subnational_region) <> '');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_stratification_label_not_blank'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_stratification_label_not_blank
      CHECK (stratification_label IS NULL OR btrim(stratification_label) <> '');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_specimen_scope_not_blank'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_specimen_scope_not_blank
      CHECK (specimen_scope IS NULL OR btrim(specimen_scope) <> '');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_pdf_page_positive'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_pdf_page_positive
      CHECK (pdf_page IS NULL OR pdf_page > 0);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_extraction_method_check'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_extraction_method_check
      CHECK (
        extraction_method IS NULL
        OR extraction_method IN (
          'manual_verified',
          'pdf_table_verified',
          'api_ingested',
          'automated_unverified',
          'legacy_import'
        )
      );
  END IF;

  -- Enforce strict publication gate: only verified, eligible rows with explicit measure polarity
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.resistance_observations'::regclass
      AND conname = 'obs_publication_gate'
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT obs_publication_gate
      CHECK (
        is_published = false
        OR (
          publication_eligible = true
          AND data_quality_status = 'verified'
          AND reported_measure_type IS NOT NULL
        )
      );
  END IF;
END;
$$;

-- -----------------------------------------------------------------------------
-- 4. Upgrade Natural Uniqueness & Supporting Indexes
--    Replaces narrow Phase 3 natural key with v2 key covering measure type,
--    multi-year periods, specimen scope, subnational region, and stratification.
-- -----------------------------------------------------------------------------
DROP INDEX IF EXISTS public.uidx_resistance_observations_natural_key;

CREATE UNIQUE INDEX IF NOT EXISTS uidx_resistance_observations_v2_natural_key
  ON public.resistance_observations (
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
  );

CREATE INDEX IF NOT EXISTS idx_obs_measure_type
  ON public.resistance_observations (reported_measure_type)
  WHERE reported_measure_type IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_obs_subnational_region
  ON public.resistance_observations (lower(btrim(subnational_region)))
  WHERE subnational_region IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_obs_specimen_scope
  ON public.resistance_observations (lower(btrim(specimen_scope)))
  WHERE specimen_scope IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_obs_period_range
  ON public.resistance_observations (period_start_year, period_end_year)
  WHERE period_start_year IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_obs_published_eligible_v2
  ON public.resistance_observations (
    surveillance_year DESC,
    reported_measure_type,
    country_id,
    organism_id,
    antibiotic_id
  )
  WHERE is_published = true
    AND publication_eligible = true
    AND data_quality_status = 'verified'
    AND reported_measure_type IS NOT NULL;

-- -----------------------------------------------------------------------------
-- 5. Tighten RLS Policy & Add Measure-Safe Security-Invoker Views
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS resistance_observations_select_published
  ON public.resistance_observations;

CREATE POLICY resistance_observations_select_published
  ON public.resistance_observations
  FOR SELECT
  TO anon, authenticated
  USING (
    is_published = true
    AND publication_eligible = true
    AND data_quality_status = 'verified'
    AND reported_measure_type IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.datasets AS d
      WHERE d.id = resistance_observations.dataset_id
        AND d.is_published = true
        AND d.status = 'published'
    )
  );

-- Update existing resistance-only view so it NEVER surfaces S, I, or non-susceptible rows
CREATE OR REPLACE VIEW public.published_resistance_observations
WITH (security_invoker = true)
AS
SELECT
  o.id,
  o.surveillance_year,
  o.specimen_category,
  o.care_setting,
  o.age_group,
  o.number_tested,
  o.number_resistant,
  o.number_intermediate,
  o.number_susceptible,
  o.reported_resistance_pct,
  o.resistance_percentage,
  o.breakpoint_standard,
  o.breakpoint_version,
  o.data_quality_status,
  o.quality_flags,
  o.source_row_ref,
  o.provenance_notes,
  c.id AS country_id,
  c.iso3_code AS country_iso3,
  c.name AS country_name,
  r.id AS region_id,
  r.code AS region_code,
  r.name AS region_name,
  org.id AS organism_id,
  org.code AS organism_code,
  org.scientific_name AS organism_name,
  ab.id AS antibiotic_id,
  ab.code AS antibiotic_code,
  ab.name AS antibiotic_name,
  ab.antibiotic_class,
  ab.aware_category,
  d.id AS dataset_id,
  d.slug AS dataset_slug,
  d.title AS dataset_title,
  d.version AS dataset_version,
  ds.id AS data_source_id,
  ds.code AS data_source_code,
  ds.name AS data_source_name,
  ds.acronym AS data_source_acronym
FROM public.resistance_observations AS o
INNER JOIN public.datasets AS d ON d.id = o.dataset_id
INNER JOIN public.data_sources AS ds ON ds.id = d.data_source_id
INNER JOIN public.countries AS c ON c.id = o.country_id
LEFT JOIN public.regions AS r ON r.id = c.region_id
INNER JOIN public.organisms AS org ON org.id = o.organism_id
INNER JOIN public.antibiotics AS ab ON ab.id = o.antibiotic_id
WHERE o.is_published = true
  AND o.publication_eligible = true
  AND o.data_quality_status = 'verified'
  AND o.reported_measure_type = 'resistant'
  AND d.is_published = true
  AND d.status = 'published'
  AND ds.is_published = true
  AND c.is_published = true
  AND org.is_published = true
  AND ab.is_published = true
  AND (r.id IS NULL OR r.is_published = true);

-- New v2 multi-measure security-invoker view preserving S / I / R / non-susceptible explicitly
CREATE OR REPLACE VIEW public.published_surveillance_observations
WITH (security_invoker = true)
AS
SELECT
  o.id,
  o.surveillance_year,
  o.period_start_year,
  o.period_end_year,
  o.period_label,
  o.reported_measure_type,
  o.number_tested,
  o.reported_numerator,
  o.reported_percentage,
  o.derived_reported_percentage,
  o.number_resistant,
  o.number_intermediate,
  o.number_susceptible,
  o.number_non_susceptible,
  o.reported_resistance_pct,
  o.resistance_percentage,
  o.specimen_category,
  o.specimen_scope,
  o.care_setting,
  o.subnational_region,
  o.age_group,
  o.stratification_label,
  o.breakpoint_standard,
  o.breakpoint_version,
  o.data_quality_status,
  o.publication_eligible,
  o.quality_flags,
  o.source_report_name,
  o.source_table_ref,
  o.pdf_page,
  o.printed_page,
  o.extraction_method,
  o.source_footnote,
  o.source_row_ref,
  o.provenance_notes,
  c.id AS country_id,
  c.iso3_code AS country_iso3,
  c.name AS country_name,
  r.id AS region_id,
  r.code AS region_code,
  r.name AS region_name,
  org.id AS organism_id,
  org.code AS organism_code,
  org.scientific_name AS organism_name,
  org.is_phenotype_subset,
  org.parent_organism_id,
  ab.id AS antibiotic_id,
  ab.code AS antibiotic_code,
  ab.name AS antibiotic_name,
  ab.antibiotic_class,
  ab.aware_category,
  d.id AS dataset_id,
  d.slug AS dataset_slug,
  d.title AS dataset_title,
  d.version AS dataset_version,
  ds.id AS data_source_id,
  ds.code AS data_source_code,
  ds.name AS data_source_name,
  ds.acronym AS data_source_acronym
FROM public.resistance_observations AS o
INNER JOIN public.datasets AS d ON d.id = o.dataset_id
INNER JOIN public.data_sources AS ds ON ds.id = d.data_source_id
INNER JOIN public.countries AS c ON c.id = o.country_id
LEFT JOIN public.regions AS r ON r.id = c.region_id
INNER JOIN public.organisms AS org ON org.id = o.organism_id
INNER JOIN public.antibiotics AS ab ON ab.id = o.antibiotic_id
WHERE o.is_published = true
  AND o.publication_eligible = true
  AND o.data_quality_status = 'verified'
  AND o.reported_measure_type IS NOT NULL
  AND d.is_published = true
  AND d.status = 'published'
  AND ds.is_published = true
  AND c.is_published = true
  AND org.is_published = true
  AND ab.is_published = true
  AND (r.id IS NULL OR r.is_published = true);

COMMENT ON VIEW public.published_surveillance_observations IS
  'Security-invoker read-only view returning verified, publication-eligible aggregate surveillance observations with explicit measure polarity (R, S, I, non_susceptible).';

REVOKE ALL ON TABLE public.published_surveillance_observations FROM anon, authenticated;
GRANT SELECT ON TABLE public.published_surveillance_observations TO anon, authenticated;

-- Reload PostgREST schema cache once applied
NOTIFY pgrst, 'reload schema';

COMMIT;
