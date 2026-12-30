-- =============================================================================
-- AMR Sentinel — Migration 0004: Consolidated Non-Destructive Setup Completion
-- =============================================================================
-- Purpose:
--   Safely completes missing constraints, triggers, indexes, privileges,
--   Row Level Security (RLS) policies, and the public read-only view on an
--   existing Supabase PostgreSQL database where all 7 core tables already exist.
--
-- Safety Guarantees:
--   - Does NOT drop, truncate, recreate, or modify existing tables or data.
--   - Does NOT rerun 20261230000001_initial_amr_schema.sql (no CREATE TABLE).
--   - Idempotent: safe to run even if parts of migrations 0002/0003 ran earlier.
--   - Preserves strict NULL semantics and aggregate-only surveillance model.
--   - Keeps ALL unpublished data private; denies ALL writes from anon/authenticated.
--   - Runs inside a single transaction (BEGIN ... COMMIT) so any error rolls back.
--
-- Live Diagnostic Summary (observed prior to preparing this file):
--   - All 7 tables exist in public schema:
--       regions, countries, organisms, antibiotics,
--       data_sources, datasets, resistance_observations
--   - All 7 returned HTTP 401 / PostgreSQL 42501 ("permission denied for table")
--     for the publishable/anon key (missing GRANT SELECT / migration 0003).
--   - public.published_resistance_observations returned HTTP 404 / PGRST205
--     (view missing from schema cache — migration 0003 not applied).
--   - Direct inspection of pg_indexes, pg_constraint, and pg_policies was not
--     possible over anon REST; therefore every constraint, trigger, index, and
--     RLS policy from migrations 0001–0003 is guarded idempotently below.
--
-- Do NOT execute automatically. Review carefully and run in Supabase SQL Editor.
-- =============================================================================

BEGIN;

-- -----------------------------------------------------------------------------
-- 1. Helper Trigger Function (search_path hardened)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at := timezone('utc', now());
  RETURN NEW;
END;
$$;

-- -----------------------------------------------------------------------------
-- 2. Missing updated_at Triggers (idempotent via pg_trigger)
-- -----------------------------------------------------------------------------
DO $$
DECLARE
  v_table text;
  v_trigger text;
  v_tables text[] := ARRAY[
    'regions',
    'countries',
    'organisms',
    'antibiotics',
    'data_sources',
    'datasets',
    'resistance_observations'
  ];
BEGIN
  FOREACH v_table IN ARRAY v_tables LOOP
    v_trigger := format('trg_%s_set_updated_at', v_table);
    IF NOT EXISTS (
      SELECT 1
      FROM pg_trigger
      WHERE tgrelid = format('public.%I', v_table)::regclass
        AND tgname = v_trigger
        AND NOT tgisinternal
    ) THEN
      EXECUTE format(
        'CREATE TRIGGER %I BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.set_updated_at()',
        v_trigger,
        v_table
      );
    END IF;
  END LOOP;
END;
$$;

-- -----------------------------------------------------------------------------
-- 3. Missing Foreign Key, CHECK & UNIQUE Constraints (idempotent, non-destructive)
--    Guards check pg_constraint so existing constraints are untouched.
-- -----------------------------------------------------------------------------
DO $$
BEGIN
  -- === regions ===
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c
    JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = ANY(c.conkey)
    WHERE c.contype = 'f'
      AND c.conrelid = 'public.regions'::regclass
      AND a.attname = 'parent_region_id'
      AND c.confrelid = 'public.regions'::regclass
  ) THEN
    ALTER TABLE public.regions
      ADD CONSTRAINT regions_parent_region_id_fkey
      FOREIGN KEY (parent_region_id) REFERENCES public.regions(id) ON DELETE RESTRICT;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.regions'::regclass AND conname = 'regions_code_not_blank') THEN
    ALTER TABLE public.regions ADD CONSTRAINT regions_code_not_blank CHECK (btrim(code) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.regions'::regclass AND conname = 'regions_name_not_blank') THEN
    ALTER TABLE public.regions ADD CONSTRAINT regions_name_not_blank CHECK (btrim(name) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.regions'::regclass AND conname = 'regions_scheme_check') THEN
    ALTER TABLE public.regions ADD CONSTRAINT regions_scheme_check CHECK (scheme IN ('who', 'un_m49', 'world_bank', 'custom'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.regions'::regclass AND conname = 'regions_no_self_parent') THEN
    ALTER TABLE public.regions ADD CONSTRAINT regions_no_self_parent CHECK (parent_region_id IS NULL OR parent_region_id <> id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.regions'::regclass AND conname = 'regions_code_scheme_unique') THEN
    ALTER TABLE public.regions ADD CONSTRAINT regions_code_scheme_unique UNIQUE (scheme, code);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.regions'::regclass AND conname = 'regions_name_scheme_unique') THEN
    ALTER TABLE public.regions ADD CONSTRAINT regions_name_scheme_unique UNIQUE (scheme, name);
  END IF;

  -- === countries ===
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c
    JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = ANY(c.conkey)
    WHERE c.contype = 'f'
      AND c.conrelid = 'public.countries'::regclass
      AND a.attname = 'region_id'
      AND c.confrelid = 'public.regions'::regclass
  ) THEN
    ALTER TABLE public.countries
      ADD CONSTRAINT countries_region_id_fkey
      FOREIGN KEY (region_id) REFERENCES public.regions(id) ON DELETE RESTRICT;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.countries'::regclass AND conname = 'countries_iso3_format') THEN
    ALTER TABLE public.countries ADD CONSTRAINT countries_iso3_format CHECK (iso3_code ~ '^[A-Z]{3}$');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.countries'::regclass AND conname = 'countries_iso2_format') THEN
    ALTER TABLE public.countries ADD CONSTRAINT countries_iso2_format CHECK (iso2_code IS NULL OR iso2_code ~ '^[A-Z]{2}$');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.countries'::regclass AND conname = 'countries_numeric_format') THEN
    ALTER TABLE public.countries ADD CONSTRAINT countries_numeric_format CHECK (numeric_code IS NULL OR numeric_code ~ '^[0-9]{3}$');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.countries'::regclass AND conname = 'countries_name_not_blank') THEN
    ALTER TABLE public.countries ADD CONSTRAINT countries_name_not_blank CHECK (btrim(name) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.countries'::regclass AND conname = 'countries_iso3_unique') THEN
    ALTER TABLE public.countries ADD CONSTRAINT countries_iso3_unique UNIQUE (iso3_code);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.countries'::regclass AND conname = 'countries_iso2_unique') THEN
    ALTER TABLE public.countries ADD CONSTRAINT countries_iso2_unique UNIQUE (iso2_code);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.countries'::regclass AND conname = 'countries_numeric_unique') THEN
    ALTER TABLE public.countries ADD CONSTRAINT countries_numeric_unique UNIQUE (numeric_code);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.countries'::regclass AND conname = 'countries_name_unique') THEN
    ALTER TABLE public.countries ADD CONSTRAINT countries_name_unique UNIQUE (name);
  END IF;

  -- === organisms ===
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.organisms'::regclass AND conname = 'organisms_code_not_blank') THEN
    ALTER TABLE public.organisms ADD CONSTRAINT organisms_code_not_blank CHECK (btrim(code) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.organisms'::regclass AND conname = 'organisms_scientific_name_not_blank') THEN
    ALTER TABLE public.organisms ADD CONSTRAINT organisms_scientific_name_not_blank CHECK (btrim(scientific_name) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.organisms'::regclass AND conname = 'organisms_taxonomic_rank_check') THEN
    ALTER TABLE public.organisms ADD CONSTRAINT organisms_taxonomic_rank_check CHECK (taxonomic_rank IN ('species', 'genus', 'group', 'complex', 'serovar', 'other'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.organisms'::regclass AND conname = 'organisms_gram_status_check') THEN
    ALTER TABLE public.organisms ADD CONSTRAINT organisms_gram_status_check CHECK (gram_status IS NULL OR gram_status IN ('gram_positive', 'gram_negative', 'acid_fast', 'atypical', 'fungal', 'other'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.organisms'::regclass AND conname = 'organisms_ncbi_taxon_positive') THEN
    ALTER TABLE public.organisms ADD CONSTRAINT organisms_ncbi_taxon_positive CHECK (ncbi_taxon_id IS NULL OR ncbi_taxon_id > 0);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.organisms'::regclass AND conname = 'organisms_who_priority_check') THEN
    ALTER TABLE public.organisms ADD CONSTRAINT organisms_who_priority_check CHECK (who_priority_tier IS NULL OR who_priority_tier IN ('critical', 'high', 'medium'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.organisms'::regclass AND conname = 'organisms_code_unique') THEN
    ALTER TABLE public.organisms ADD CONSTRAINT organisms_code_unique UNIQUE (code);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.organisms'::regclass AND conname = 'organisms_scientific_name_unique') THEN
    ALTER TABLE public.organisms ADD CONSTRAINT organisms_scientific_name_unique UNIQUE (scientific_name);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.organisms'::regclass AND conname = 'organisms_ncbi_taxon_unique') THEN
    ALTER TABLE public.organisms ADD CONSTRAINT organisms_ncbi_taxon_unique UNIQUE (ncbi_taxon_id);
  END IF;

  -- === antibiotics ===
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.antibiotics'::regclass AND conname = 'antibiotics_code_not_blank') THEN
    ALTER TABLE public.antibiotics ADD CONSTRAINT antibiotics_code_not_blank CHECK (btrim(code) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.antibiotics'::regclass AND conname = 'antibiotics_name_not_blank') THEN
    ALTER TABLE public.antibiotics ADD CONSTRAINT antibiotics_name_not_blank CHECK (btrim(name) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.antibiotics'::regclass AND conname = 'antibiotics_atc_format') THEN
    ALTER TABLE public.antibiotics ADD CONSTRAINT antibiotics_atc_format CHECK (atc_code IS NULL OR atc_code ~ '^[A-Z][0-9]{2}([A-Z]([A-Z]([0-9]{2})?)?)?$');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.antibiotics'::regclass AND conname = 'antibiotics_aware_check') THEN
    ALTER TABLE public.antibiotics ADD CONSTRAINT antibiotics_aware_check CHECK (aware_category IS NULL OR aware_category IN ('access', 'watch', 'reserve', 'not_classified'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.antibiotics'::regclass AND conname = 'antibiotics_code_unique') THEN
    ALTER TABLE public.antibiotics ADD CONSTRAINT antibiotics_code_unique UNIQUE (code);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.antibiotics'::regclass AND conname = 'antibiotics_name_unique') THEN
    ALTER TABLE public.antibiotics ADD CONSTRAINT antibiotics_name_unique UNIQUE (name);
  END IF;

  -- === data_sources ===
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.data_sources'::regclass AND conname = 'data_sources_code_not_blank') THEN
    ALTER TABLE public.data_sources ADD CONSTRAINT data_sources_code_not_blank CHECK (btrim(code) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.data_sources'::regclass AND conname = 'data_sources_name_not_blank') THEN
    ALTER TABLE public.data_sources ADD CONSTRAINT data_sources_name_not_blank CHECK (btrim(name) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.data_sources'::regclass AND conname = 'data_sources_source_type_check') THEN
    ALTER TABLE public.data_sources ADD CONSTRAINT data_sources_source_type_check CHECK (
      source_type IN ('international_agency', 'national_surveillance', 'academic_consortium', 'peer_reviewed_study', 'institutional_repository', 'other')
    );
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.data_sources'::regclass AND conname = 'data_sources_official_url_check') THEN
    ALTER TABLE public.data_sources ADD CONSTRAINT data_sources_official_url_check CHECK (official_url IS NULL OR official_url ~ '^https?://');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.data_sources'::regclass AND conname = 'data_sources_license_url_check') THEN
    ALTER TABLE public.data_sources ADD CONSTRAINT data_sources_license_url_check CHECK (license_url IS NULL OR license_url ~ '^https?://');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.data_sources'::regclass AND conname = 'data_sources_code_unique') THEN
    ALTER TABLE public.data_sources ADD CONSTRAINT data_sources_code_unique UNIQUE (code);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.data_sources'::regclass AND conname = 'data_sources_name_unique') THEN
    ALTER TABLE public.data_sources ADD CONSTRAINT data_sources_name_unique UNIQUE (name);
  END IF;

  -- === datasets ===
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c
    JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = ANY(c.conkey)
    WHERE c.contype = 'f'
      AND c.conrelid = 'public.datasets'::regclass
      AND a.attname = 'data_source_id'
      AND c.confrelid = 'public.data_sources'::regclass
  ) THEN
    ALTER TABLE public.datasets
      ADD CONSTRAINT datasets_data_source_id_fkey
      FOREIGN KEY (data_source_id) REFERENCES public.data_sources(id) ON DELETE RESTRICT;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_slug_not_blank') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_slug_not_blank CHECK (slug ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_title_not_blank') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_title_not_blank CHECK (btrim(title) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_version_not_blank') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_version_not_blank CHECK (btrim(version) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_source_url_check') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_source_url_check CHECK (source_url IS NULL OR source_url ~ '^https?://');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_start_year_check') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_start_year_check CHECK (coverage_start_year IS NULL OR coverage_start_year BETWEEN 1900 AND 2100);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_end_year_check') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_end_year_check CHECK (coverage_end_year IS NULL OR coverage_end_year BETWEEN 1900 AND 2100);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_year_range_check') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_year_range_check CHECK (coverage_start_year IS NULL OR coverage_end_year IS NULL OR coverage_end_year >= coverage_start_year);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_status_check') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_status_check CHECK (status IN ('draft', 'validating', 'validated', 'published', 'archived', 'deprecated'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_validation_status_check') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_validation_status_check CHECK (validation_status IN ('pending', 'passed', 'passed_with_warnings', 'failed'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_checksum_format') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_checksum_format CHECK (checksum_sha256 IS NULL OR checksum_sha256 ~ '^[a-fA-F0-9]{64}$');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_record_count_non_negative') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_record_count_non_negative CHECK (record_count IS NULL OR record_count >= 0);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_metadata_object') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_metadata_object CHECK (jsonb_typeof(metadata) = 'object');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_publish_consistency') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_publish_consistency CHECK (is_published = false OR (status = 'published' AND published_at IS NOT NULL));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_slug_unique') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_slug_unique UNIQUE (slug);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.datasets'::regclass AND conname = 'datasets_source_title_version_unique') THEN
    ALTER TABLE public.datasets ADD CONSTRAINT datasets_source_title_version_unique UNIQUE (data_source_id, title, version);
  END IF;

  -- === resistance_observations ===
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c
    JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = ANY(c.conkey)
    WHERE c.contype = 'f'
      AND c.conrelid = 'public.resistance_observations'::regclass
      AND a.attname = 'dataset_id'
      AND c.confrelid = 'public.datasets'::regclass
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT resistance_observations_dataset_id_fkey
      FOREIGN KEY (dataset_id) REFERENCES public.datasets(id) ON DELETE RESTRICT;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c
    JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = ANY(c.conkey)
    WHERE c.contype = 'f'
      AND c.conrelid = 'public.resistance_observations'::regclass
      AND a.attname = 'country_id'
      AND c.confrelid = 'public.countries'::regclass
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT resistance_observations_country_id_fkey
      FOREIGN KEY (country_id) REFERENCES public.countries(id) ON DELETE RESTRICT;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c
    JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = ANY(c.conkey)
    WHERE c.contype = 'f'
      AND c.conrelid = 'public.resistance_observations'::regclass
      AND a.attname = 'organism_id'
      AND c.confrelid = 'public.organisms'::regclass
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT resistance_observations_organism_id_fkey
      FOREIGN KEY (organism_id) REFERENCES public.organisms(id) ON DELETE RESTRICT;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c
    JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = ANY(c.conkey)
    WHERE c.contype = 'f'
      AND c.conrelid = 'public.resistance_observations'::regclass
      AND a.attname = 'antibiotic_id'
      AND c.confrelid = 'public.antibiotics'::regclass
  ) THEN
    ALTER TABLE public.resistance_observations
      ADD CONSTRAINT resistance_observations_antibiotic_id_fkey
      FOREIGN KEY (antibiotic_id) REFERENCES public.antibiotics(id) ON DELETE RESTRICT;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_surveillance_year_check') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_surveillance_year_check CHECK (surveillance_year BETWEEN 1900 AND 2100);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_specimen_not_blank') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_specimen_not_blank CHECK (specimen_category IS NULL OR btrim(specimen_category) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_care_setting_not_blank') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_care_setting_not_blank CHECK (care_setting IS NULL OR btrim(care_setting) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_age_group_not_blank') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_age_group_not_blank CHECK (age_group IS NULL OR btrim(age_group) <> '');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_number_tested_non_negative') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_number_tested_non_negative CHECK (number_tested IS NULL OR number_tested >= 0);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_number_resistant_non_negative') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_number_resistant_non_negative CHECK (number_resistant IS NULL OR number_resistant >= 0);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_number_intermediate_non_negative') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_number_intermediate_non_negative CHECK (number_intermediate IS NULL OR number_intermediate >= 0);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_number_susceptible_non_negative') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_number_susceptible_non_negative CHECK (number_susceptible IS NULL OR number_susceptible >= 0);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_resistant_lte_tested') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_resistant_lte_tested CHECK (number_tested IS NULL OR number_resistant IS NULL OR number_resistant <= number_tested);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_category_sum_lte_tested') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_category_sum_lte_tested CHECK (
      number_tested IS NULL OR (
        COALESCE(number_resistant, 0)
        + COALESCE(number_intermediate, 0)
        + COALESCE(number_susceptible, 0)
      ) <= number_tested
    );
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_reported_pct_range') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_reported_pct_range CHECK (reported_resistance_pct IS NULL OR (reported_resistance_pct >= 0 AND reported_resistance_pct <= 100));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_quality_status_check') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_quality_status_check CHECK (data_quality_status IN ('pending', 'verified', 'flagged', 'excluded'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.resistance_observations'::regclass AND conname = 'obs_metadata_object') THEN
    ALTER TABLE public.resistance_observations ADD CONSTRAINT obs_metadata_object CHECK (jsonb_typeof(metadata) = 'object');
  END IF;
END;
$$;

-- -----------------------------------------------------------------------------
-- 4. Uniqueness & Performance Indexes (idempotent via IF NOT EXISTS)
--    Equivalent to 20261230000002_indexes_and_constraints.sql
-- -----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_regions_parent_region_id
  ON public.regions (parent_region_id)
  WHERE parent_region_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_countries_region_id
  ON public.countries (region_id)
  WHERE region_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_datasets_data_source_id
  ON public.datasets (data_source_id);

CREATE INDEX IF NOT EXISTS idx_datasets_published_status
  ON public.datasets (status, published_at DESC)
  WHERE is_published = true;

CREATE INDEX IF NOT EXISTS idx_organisms_who_priority_tier
  ON public.organisms (who_priority_tier)
  WHERE who_priority_tier IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_antibiotics_aware_category
  ON public.antibiotics (aware_category)
  WHERE aware_category IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_antibiotics_class
  ON public.antibiotics (antibiotic_class)
  WHERE antibiotic_class IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uidx_resistance_observations_natural_key
  ON public.resistance_observations (
    dataset_id,
    country_id,
    organism_id,
    antibiotic_id,
    surveillance_year,
    COALESCE(lower(btrim(specimen_category)), ''),
    COALESCE(lower(btrim(care_setting)), ''),
    COALESCE(lower(btrim(age_group)), '')
  );

CREATE INDEX IF NOT EXISTS idx_obs_dataset_id
  ON public.resistance_observations (dataset_id);

CREATE INDEX IF NOT EXISTS idx_obs_country_year
  ON public.resistance_observations (country_id, surveillance_year DESC);

CREATE INDEX IF NOT EXISTS idx_obs_organism_antibiotic_year
  ON public.resistance_observations (organism_id, antibiotic_id, surveillance_year DESC);

CREATE INDEX IF NOT EXISTS idx_obs_antibiotic_id
  ON public.resistance_observations (antibiotic_id);

CREATE INDEX IF NOT EXISTS idx_obs_surveillance_year
  ON public.resistance_observations (surveillance_year DESC);

CREATE INDEX IF NOT EXISTS idx_obs_specimen_category
  ON public.resistance_observations (lower(btrim(specimen_category)))
  WHERE specimen_category IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_obs_published_verified_lookup
  ON public.resistance_observations (
    surveillance_year DESC,
    country_id,
    organism_id,
    antibiotic_id
  )
  WHERE is_published = true AND data_quality_status = 'verified';

CREATE INDEX IF NOT EXISTS idx_obs_quality_flags_gin
  ON public.resistance_observations
  USING gin (quality_flags);

-- -----------------------------------------------------------------------------
-- 5. Enable Row Level Security & Harden SQL Privileges
--    Equivalent to 20261230000003_rls_and_security.sql (sections 1–2)
-- -----------------------------------------------------------------------------
ALTER TABLE public.regions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.countries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.organisms ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.antibiotics ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.data_sources ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.datasets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.resistance_observations ENABLE ROW LEVEL SECURITY;

GRANT USAGE ON SCHEMA public TO anon, authenticated;

-- Defense-in-depth: revoke all write privileges from anon and authenticated
REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON TABLE
  public.regions,
  public.countries,
  public.organisms,
  public.antibiotics,
  public.data_sources,
  public.datasets,
  public.resistance_observations
FROM anon, authenticated;

-- Read-only SELECT grant (strictly gated by RLS policies below)
GRANT SELECT ON TABLE
  public.regions,
  public.countries,
  public.organisms,
  public.antibiotics,
  public.data_sources,
  public.datasets,
  public.resistance_observations
TO anon, authenticated;

-- -----------------------------------------------------------------------------
-- 6. Public Read-Only RLS Policies (published records only; zero write policies)
--    Idempotent via pg_policies existence checks.
-- -----------------------------------------------------------------------------
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'regions' AND policyname = 'regions_select_published'
  ) THEN
    CREATE POLICY regions_select_published
      ON public.regions
      FOR SELECT
      TO anon, authenticated
      USING (is_published = true);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'countries' AND policyname = 'countries_select_published'
  ) THEN
    CREATE POLICY countries_select_published
      ON public.countries
      FOR SELECT
      TO anon, authenticated
      USING (is_published = true);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'organisms' AND policyname = 'organisms_select_published'
  ) THEN
    CREATE POLICY organisms_select_published
      ON public.organisms
      FOR SELECT
      TO anon, authenticated
      USING (is_published = true);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'antibiotics' AND policyname = 'antibiotics_select_published'
  ) THEN
    CREATE POLICY antibiotics_select_published
      ON public.antibiotics
      FOR SELECT
      TO anon, authenticated
      USING (is_published = true);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'data_sources' AND policyname = 'data_sources_select_published'
  ) THEN
    CREATE POLICY data_sources_select_published
      ON public.data_sources
      FOR SELECT
      TO anon, authenticated
      USING (is_published = true);
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'datasets' AND policyname = 'datasets_select_published'
  ) THEN
    CREATE POLICY datasets_select_published
      ON public.datasets
      FOR SELECT
      TO anon, authenticated
      USING (is_published = true AND status = 'published');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'resistance_observations' AND policyname = 'resistance_observations_select_published'
  ) THEN
    CREATE POLICY resistance_observations_select_published
      ON public.resistance_observations
      FOR SELECT
      TO anon, authenticated
      USING (
        is_published = true
        AND data_quality_status = 'verified'
        AND EXISTS (
          SELECT 1
          FROM public.datasets AS d
          WHERE d.id = resistance_observations.dataset_id
            AND d.is_published = true
            AND d.status = 'published'
        )
      );
  END IF;
END;
$$;

-- -----------------------------------------------------------------------------
-- 7. Security-Invoker Public Read View
--    Ensures caller's RLS policies are always enforced (never SECURITY DEFINER).
-- -----------------------------------------------------------------------------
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
  AND o.data_quality_status = 'verified'
  AND d.is_published = true
  AND d.status = 'published'
  AND ds.is_published = true
  AND c.is_published = true
  AND org.is_published = true
  AND ab.is_published = true
  AND (r.id IS NULL OR r.is_published = true);

COMMENT ON VIEW public.published_resistance_observations IS
  'Security-invoker read-only view returning verified, published aggregate observations joined with published reference and provenance metadata.';

REVOKE ALL ON TABLE public.published_resistance_observations FROM anon, authenticated;
GRANT SELECT ON TABLE public.published_resistance_observations TO anon, authenticated;

-- -----------------------------------------------------------------------------
-- 8. Reload PostgREST Schema Cache
-- -----------------------------------------------------------------------------
NOTIFY pgrst, 'reload schema';

COMMIT;

-- =============================================================================
-- OPTIONAL POST-APPLY VERIFICATION QUERIES (run separately after COMMIT)
-- =============================================================================
-- 1. Confirm RLS is enabled on all 7 tables:
--    SELECT c.relname AS table_name, c.relrowsecurity AS rls_enabled
--    FROM pg_class c
--    JOIN pg_namespace n ON n.oid = c.relnamespace
--    WHERE n.nspname = 'public' AND c.relkind = 'r'
--    ORDER BY c.relname;
--
-- 2. Confirm all 7 SELECT-only RLS policies exist:
--    SELECT tablename, policyname, cmd, roles, qual
--    FROM pg_policies
--    WHERE schemaname = 'public'
--    ORDER BY tablename, policyname;
--
-- 3. Confirm all indexes exist (expect 16 custom indexes + PK/unique indexes):
--    SELECT tablename, indexname
--    FROM pg_indexes
--    WHERE schemaname = 'public'
--    ORDER BY tablename, indexname;
--
-- 4. Confirm view exists with security_invoker = true:
--    SELECT c.relname, c.reloptions
--    FROM pg_class c
--    JOIN pg_namespace n ON n.oid = c.relnamespace
--    WHERE n.nspname = 'public' AND c.relname = 'published_resistance_observations';
--
-- 5. Confirm anon/authenticated have SELECT only (no write privileges):
--    SELECT table_name, grantee, privilege_type
--    FROM information_schema.role_table_grants
--    WHERE table_schema = 'public'
--      AND grantee IN ('anon', 'authenticated')
--    ORDER BY table_name, grantee, privilege_type;
-- =============================================================================
