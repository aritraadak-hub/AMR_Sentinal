-- =============================================================================
-- AMR Sentinel — Migration 0001: Initial AMR Surveillance Schema
-- =============================================================================
-- Scope:
--   Aggregate antimicrobial resistance (AMR) surveillance data ONLY.
--   No individual patient records or personally identifiable information (PII).
--
-- Design Principles:
--   1. Preserve missing values strictly as NULL — never replace missing data with 0.
--   2. Derive resistance_percentage automatically from counts when
--      number_tested > 0 and number_resistant IS NOT NULL; fall back to
--      reported_resistance_pct when counts are unavailable; otherwise NULL.
--   3. Restrict deletions with ON DELETE RESTRICT to protect cited scientific data.
--   4. Store full source provenance and data quality status on every dataset
--      and observation row.
-- =============================================================================

-- Ensure UUID generation is available
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- -----------------------------------------------------------------------------
-- Shared trigger function to maintain updated_at timestamps safely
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
-- 1. regions
--    Geographic or public health regions (e.g., WHO regions, UN M49 regions).
-- -----------------------------------------------------------------------------
CREATE TABLE public.regions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL,
  name text NOT NULL,
  scheme text NOT NULL DEFAULT 'who',
  parent_region_id uuid NULL REFERENCES public.regions(id) ON DELETE RESTRICT,
  description text NULL,
  is_published boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT timezone('utc', now()),
  updated_at timestamptz NOT NULL DEFAULT timezone('utc', now()),

  CONSTRAINT regions_code_not_blank CHECK (btrim(code) <> ''),
  CONSTRAINT regions_name_not_blank CHECK (btrim(name) <> ''),
  CONSTRAINT regions_scheme_check CHECK (
    scheme IN ('who', 'un_m49', 'world_bank', 'custom')
  ),
  CONSTRAINT regions_no_self_parent CHECK (
    parent_region_id IS NULL OR parent_region_id <> id
  ),
  CONSTRAINT regions_code_scheme_unique UNIQUE (scheme, code),
  CONSTRAINT regions_name_scheme_unique UNIQUE (scheme, name)
);

COMMENT ON TABLE public.regions IS
  'Geographic and public health surveillance regions (e.g., WHO, UN M49).';

CREATE TRIGGER trg_regions_set_updated_at
  BEFORE UPDATE ON public.regions
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- -----------------------------------------------------------------------------
-- 2. countries
--    Standardized country/territory reference table keyed by ISO 3166 codes.
-- -----------------------------------------------------------------------------
CREATE TABLE public.countries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  iso3_code text NOT NULL,
  iso2_code text NULL,
  numeric_code text NULL,
  name text NOT NULL,
  official_name text NULL,
  region_id uuid NULL REFERENCES public.regions(id) ON DELETE RESTRICT,
  is_published boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT timezone('utc', now()),
  updated_at timestamptz NOT NULL DEFAULT timezone('utc', now()),

  CONSTRAINT countries_iso3_format CHECK (iso3_code ~ '^[A-Z]{3}$'),
  CONSTRAINT countries_iso2_format CHECK (
    iso2_code IS NULL OR iso2_code ~ '^[A-Z]{2}$'
  ),
  CONSTRAINT countries_numeric_format CHECK (
    numeric_code IS NULL OR numeric_code ~ '^[0-9]{3}$'
  ),
  CONSTRAINT countries_name_not_blank CHECK (btrim(name) <> ''),
  CONSTRAINT countries_iso3_unique UNIQUE (iso3_code),
  CONSTRAINT countries_iso2_unique UNIQUE (iso2_code),
  CONSTRAINT countries_numeric_unique UNIQUE (numeric_code),
  CONSTRAINT countries_name_unique UNIQUE (name)
);

COMMENT ON TABLE public.countries IS
  'ISO 3166 standardized country and territory reference records.';

CREATE TRIGGER trg_countries_set_updated_at
  BEFORE UPDATE ON public.countries
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- -----------------------------------------------------------------------------
-- 3. organisms
--    Standardized pathogen / microorganism taxonomy reference table.
-- -----------------------------------------------------------------------------
CREATE TABLE public.organisms (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL,
  scientific_name text NOT NULL,
  common_name text NULL,
  taxonomic_rank text NOT NULL DEFAULT 'species',
  gram_status text NULL,
  ncbi_taxon_id integer NULL,
  who_priority_tier text NULL,
  description text NULL,
  is_published boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT timezone('utc', now()),
  updated_at timestamptz NOT NULL DEFAULT timezone('utc', now()),

  CONSTRAINT organisms_code_not_blank CHECK (btrim(code) <> ''),
  CONSTRAINT organisms_scientific_name_not_blank CHECK (btrim(scientific_name) <> ''),
  CONSTRAINT organisms_taxonomic_rank_check CHECK (
    taxonomic_rank IN ('species', 'genus', 'group', 'complex', 'serovar', 'other')
  ),
  CONSTRAINT organisms_gram_status_check CHECK (
    gram_status IS NULL OR gram_status IN (
      'gram_positive',
      'gram_negative',
      'acid_fast',
      'atypical',
      'fungal',
      'other'
    )
  ),
  CONSTRAINT organisms_ncbi_taxon_positive CHECK (
    ncbi_taxon_id IS NULL OR ncbi_taxon_id > 0
  ),
  CONSTRAINT organisms_who_priority_check CHECK (
    who_priority_tier IS NULL OR who_priority_tier IN ('critical', 'high', 'medium')
  ),
  CONSTRAINT organisms_code_unique UNIQUE (code),
  CONSTRAINT organisms_scientific_name_unique UNIQUE (scientific_name),
  CONSTRAINT organisms_ncbi_taxon_unique UNIQUE (ncbi_taxon_id)
);

COMMENT ON TABLE public.organisms IS
  'Standardized bacterial and microbial organism reference records.';

CREATE TRIGGER trg_organisms_set_updated_at
  BEFORE UPDATE ON public.organisms
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- -----------------------------------------------------------------------------
-- 4. antibiotics
--    Standardized antimicrobial agent reference table.
-- -----------------------------------------------------------------------------
CREATE TABLE public.antibiotics (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL,
  name text NOT NULL,
  antibiotic_class text NULL,
  subclass text NULL,
  atc_code text NULL,
  aware_category text NULL,
  who_essential boolean NULL,
  description text NULL,
  is_published boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT timezone('utc', now()),
  updated_at timestamptz NOT NULL DEFAULT timezone('utc', now()),

  CONSTRAINT antibiotics_code_not_blank CHECK (btrim(code) <> ''),
  CONSTRAINT antibiotics_name_not_blank CHECK (btrim(name) <> ''),
  CONSTRAINT antibiotics_atc_format CHECK (
    atc_code IS NULL OR atc_code ~ '^[A-Z][0-9]{2}([A-Z]([A-Z]([0-9]{2})?)?)?$'
  ),
  CONSTRAINT antibiotics_aware_check CHECK (
    aware_category IS NULL OR aware_category IN (
      'access',
      'watch',
      'reserve',
      'not_classified'
    )
  ),
  CONSTRAINT antibiotics_code_unique UNIQUE (code),
  CONSTRAINT antibiotics_name_unique UNIQUE (name)
);

COMMENT ON TABLE public.antibiotics IS
  'Standardized antimicrobial agent reference records with optional ATC and WHO AWaRe metadata.';

CREATE TRIGGER trg_antibiotics_set_updated_at
  BEFORE UPDATE ON public.antibiotics
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- -----------------------------------------------------------------------------
-- 5. data_sources
--    Authoritative issuing institutions, repositories, or surveillance programs.
-- -----------------------------------------------------------------------------
CREATE TABLE public.data_sources (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL,
  name text NOT NULL,
  acronym text NULL,
  source_type text NOT NULL,
  official_url text NULL,
  license_name text NULL,
  license_url text NULL,
  citation_template text NULL,
  description text NULL,
  is_published boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT timezone('utc', now()),
  updated_at timestamptz NOT NULL DEFAULT timezone('utc', now()),

  CONSTRAINT data_sources_code_not_blank CHECK (btrim(code) <> ''),
  CONSTRAINT data_sources_name_not_blank CHECK (btrim(name) <> ''),
  CONSTRAINT data_sources_source_type_check CHECK (
    source_type IN (
      'international_agency',
      'national_surveillance',
      'academic_consortium',
      'peer_reviewed_study',
      'institutional_repository',
      'other'
    )
  ),
  CONSTRAINT data_sources_official_url_check CHECK (
    official_url IS NULL OR official_url ~ '^https?://'
  ),
  CONSTRAINT data_sources_license_url_check CHECK (
    license_url IS NULL OR license_url ~ '^https?://'
  ),
  CONSTRAINT data_sources_code_unique UNIQUE (code),
  CONSTRAINT data_sources_name_unique UNIQUE (name)
);

COMMENT ON TABLE public.data_sources IS
  'Issuing organizations, surveillance networks, and repositories for dataset provenance.';

CREATE TRIGGER trg_data_sources_set_updated_at
  BEFORE UPDATE ON public.data_sources
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- -----------------------------------------------------------------------------
-- 6. datasets
--    Versioned dataset releases tied to a data_source with validation metadata.
-- -----------------------------------------------------------------------------
CREATE TABLE public.datasets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  data_source_id uuid NOT NULL REFERENCES public.data_sources(id) ON DELETE RESTRICT,
  slug text NOT NULL,
  title text NOT NULL,
  version text NOT NULL,
  description text NULL,
  source_url text NULL,
  license_name text NULL,
  citation_text text NULL,
  coverage_start_year smallint NULL,
  coverage_end_year smallint NULL,
  status text NOT NULL DEFAULT 'draft',
  validation_status text NOT NULL DEFAULT 'pending',
  validation_notes text NULL,
  checksum_sha256 text NULL,
  record_count integer NULL,
  ingested_at timestamptz NULL,
  published_at timestamptz NULL,
  is_published boolean NOT NULL DEFAULT false,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT timezone('utc', now()),
  updated_at timestamptz NOT NULL DEFAULT timezone('utc', now()),

  CONSTRAINT datasets_slug_not_blank CHECK (slug ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$'),
  CONSTRAINT datasets_title_not_blank CHECK (btrim(title) <> ''),
  CONSTRAINT datasets_version_not_blank CHECK (btrim(version) <> ''),
  CONSTRAINT datasets_source_url_check CHECK (
    source_url IS NULL OR source_url ~ '^https?://'
  ),
  CONSTRAINT datasets_start_year_check CHECK (
    coverage_start_year IS NULL OR coverage_start_year BETWEEN 1900 AND 2100
  ),
  CONSTRAINT datasets_end_year_check CHECK (
    coverage_end_year IS NULL OR coverage_end_year BETWEEN 1900 AND 2100
  ),
  CONSTRAINT datasets_year_range_check CHECK (
    coverage_start_year IS NULL
    OR coverage_end_year IS NULL
    OR coverage_end_year >= coverage_start_year
  ),
  CONSTRAINT datasets_status_check CHECK (
    status IN ('draft', 'validating', 'validated', 'published', 'archived', 'deprecated')
  ),
  CONSTRAINT datasets_validation_status_check CHECK (
    validation_status IN ('pending', 'passed', 'passed_with_warnings', 'failed')
  ),
  CONSTRAINT datasets_checksum_format CHECK (
    checksum_sha256 IS NULL OR checksum_sha256 ~ '^[a-fA-F0-9]{64}$'
  ),
  CONSTRAINT datasets_record_count_non_negative CHECK (
    record_count IS NULL OR record_count >= 0
  ),
  CONSTRAINT datasets_metadata_object CHECK (jsonb_typeof(metadata) = 'object'),
  CONSTRAINT datasets_publish_consistency CHECK (
    is_published = false OR (status = 'published' AND published_at IS NOT NULL)
  ),
  CONSTRAINT datasets_slug_unique UNIQUE (slug),
  CONSTRAINT datasets_source_title_version_unique UNIQUE (data_source_id, title, version)
);

COMMENT ON TABLE public.datasets IS
  'Versioned AMR surveillance dataset releases with validation and provenance metadata.';

CREATE TRIGGER trg_datasets_set_updated_at
  BEFORE UPDATE ON public.datasets
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- -----------------------------------------------------------------------------
-- 7. resistance_observations
--    Aggregate country/year/organism/antibiotic surveillance observations.
--    No individual patient-level data. Missing values remain NULL.
-- -----------------------------------------------------------------------------
CREATE TABLE public.resistance_observations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  dataset_id uuid NOT NULL REFERENCES public.datasets(id) ON DELETE RESTRICT,
  country_id uuid NOT NULL REFERENCES public.countries(id) ON DELETE RESTRICT,
  organism_id uuid NOT NULL REFERENCES public.organisms(id) ON DELETE RESTRICT,
  antibiotic_id uuid NOT NULL REFERENCES public.antibiotics(id) ON DELETE RESTRICT,
  surveillance_year smallint NOT NULL,
  specimen_category text NULL,
  care_setting text NULL,
  age_group text NULL,

  -- Aggregate counts (NULL means not reported; never substitute 0 for missing data)
  number_tested integer NULL,
  number_resistant integer NULL,
  number_intermediate integer NULL,
  number_susceptible integer NULL,

  -- Optional percentage reported directly by source when counts are unavailable
  reported_resistance_pct numeric(6,3) NULL,

  -- Derived percentage: computed from counts when number_tested > 0 and
  -- number_resistant is known; otherwise falls back to reported_resistance_pct;
  -- otherwise NULL.
  resistance_percentage numeric(6,3) GENERATED ALWAYS AS (
    CASE
      WHEN number_tested IS NOT NULL
        AND number_tested > 0
        AND number_resistant IS NOT NULL
      THEN ROUND((number_resistant::numeric / number_tested::numeric) * 100, 3)
      ELSE reported_resistance_pct
    END
  ) STORED,

  -- Methodology, quality, and row-level provenance
  breakpoint_standard text NULL,
  breakpoint_version text NULL,
  data_quality_status text NOT NULL DEFAULT 'pending',
  quality_flags text[] NOT NULL DEFAULT '{}'::text[],
  source_row_ref text NULL,
  provenance_notes text NULL,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_published boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT timezone('utc', now()),
  updated_at timestamptz NOT NULL DEFAULT timezone('utc', now()),

  CONSTRAINT obs_surveillance_year_check CHECK (
    surveillance_year BETWEEN 1900 AND 2100
  ),
  CONSTRAINT obs_specimen_not_blank CHECK (
    specimen_category IS NULL OR btrim(specimen_category) <> ''
  ),
  CONSTRAINT obs_care_setting_not_blank CHECK (
    care_setting IS NULL OR btrim(care_setting) <> ''
  ),
  CONSTRAINT obs_age_group_not_blank CHECK (
    age_group IS NULL OR btrim(age_group) <> ''
  ),
  CONSTRAINT obs_number_tested_non_negative CHECK (
    number_tested IS NULL OR number_tested >= 0
  ),
  CONSTRAINT obs_number_resistant_non_negative CHECK (
    number_resistant IS NULL OR number_resistant >= 0
  ),
  CONSTRAINT obs_number_intermediate_non_negative CHECK (
    number_intermediate IS NULL OR number_intermediate >= 0
  ),
  CONSTRAINT obs_number_susceptible_non_negative CHECK (
    number_susceptible IS NULL OR number_susceptible >= 0
  ),
  CONSTRAINT obs_resistant_lte_tested CHECK (
    number_tested IS NULL
    OR number_resistant IS NULL
    OR number_resistant <= number_tested
  ),
  CONSTRAINT obs_category_sum_lte_tested CHECK (
    number_tested IS NULL
    OR (
      COALESCE(number_resistant, 0)
      + COALESCE(number_intermediate, 0)
      + COALESCE(number_susceptible, 0)
    ) <= number_tested
  ),
  CONSTRAINT obs_reported_pct_range CHECK (
    reported_resistance_pct IS NULL
    OR (reported_resistance_pct >= 0 AND reported_resistance_pct <= 100)
  ),
  CONSTRAINT obs_quality_status_check CHECK (
    data_quality_status IN ('pending', 'verified', 'flagged', 'excluded')
  ),
  CONSTRAINT obs_metadata_object CHECK (jsonb_typeof(metadata) = 'object')
);

COMMENT ON TABLE public.resistance_observations IS
  'Aggregate antimicrobial resistance surveillance observations only (no patient-level records). Missing metrics are preserved as NULL.';

COMMENT ON COLUMN public.resistance_observations.resistance_percentage IS
  'Generated column: derived as ROUND((number_resistant / number_tested) * 100, 3) when number_tested > 0 and number_resistant IS NOT NULL; otherwise reported_resistance_pct (or NULL).';

CREATE TRIGGER trg_resistance_observations_set_updated_at
  BEFORE UPDATE ON public.resistance_observations
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();
