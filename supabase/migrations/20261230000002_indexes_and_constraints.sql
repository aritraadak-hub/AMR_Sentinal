-- =============================================================================
-- AMR Sentinel — Migration 0002: Uniqueness & Performance Indexes
-- =============================================================================

-- Foreign key & reference lookup indexes
CREATE INDEX idx_regions_parent_region_id
  ON public.regions (parent_region_id)
  WHERE parent_region_id IS NOT NULL;

CREATE INDEX idx_countries_region_id
  ON public.countries (region_id)
  WHERE region_id IS NOT NULL;

CREATE INDEX idx_datasets_data_source_id
  ON public.datasets (data_source_id);

CREATE INDEX idx_datasets_published_status
  ON public.datasets (status, published_at DESC)
  WHERE is_published = true;

CREATE INDEX idx_organisms_who_priority_tier
  ON public.organisms (who_priority_tier)
  WHERE who_priority_tier IS NOT NULL;

CREATE INDEX idx_antibiotics_aware_category
  ON public.antibiotics (aware_category)
  WHERE aware_category IS NOT NULL;

CREATE INDEX idx_antibiotics_class
  ON public.antibiotics (antibiotic_class)
  WHERE antibiotic_class IS NOT NULL;

-- Composite natural uniqueness index on resistance_observations.
-- Uses COALESCE(lower(btrim(...)), '') so nullable stratification fields
-- participate deterministically in uniqueness across PostgreSQL versions.
CREATE UNIQUE INDEX uidx_resistance_observations_natural_key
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

-- Query & filter indexes for future surveillance dashboards and explorers
CREATE INDEX idx_obs_dataset_id
  ON public.resistance_observations (dataset_id);

CREATE INDEX idx_obs_country_year
  ON public.resistance_observations (country_id, surveillance_year DESC);

CREATE INDEX idx_obs_organism_antibiotic_year
  ON public.resistance_observations (organism_id, antibiotic_id, surveillance_year DESC);

CREATE INDEX idx_obs_antibiotic_id
  ON public.resistance_observations (antibiotic_id);

CREATE INDEX idx_obs_surveillance_year
  ON public.resistance_observations (surveillance_year DESC);

CREATE INDEX idx_obs_specimen_category
  ON public.resistance_observations (lower(btrim(specimen_category)))
  WHERE specimen_category IS NOT NULL;

-- Partial index optimized for public RLS reads of published, verified rows
CREATE INDEX idx_obs_published_verified_lookup
  ON public.resistance_observations (
    surveillance_year DESC,
    country_id,
    organism_id,
    antibiotic_id
  )
  WHERE is_published = true AND data_quality_status = 'verified';

-- Quality flags GIN index for future curation/audit queries
CREATE INDEX idx_obs_quality_flags_gin
  ON public.resistance_observations
  USING gin (quality_flags);
