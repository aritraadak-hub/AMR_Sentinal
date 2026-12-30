-- =============================================================================
-- AMR Sentinel — Migration 0003: Row Level Security (RLS) & Access Controls
-- =============================================================================
-- Security Model (Phase 3):
--   - RLS enabled on all 7 core tables.
--   - Explicit privilege hardening: revoke all writes from anon/authenticated;
--     grant SELECT only.
--   - Public reads return ONLY explicitly published records.
--   - Observations require BOTH observation-level publication + 'verified'
--     quality status AND a parent dataset with is_published = true and
--     status = 'published'.
--   - Unpublished records remain completely private.
--   - Privileged ingestion/curation uses server-only service_role credentials
--     until role-based Auth policies are added in Phase 4.
-- =============================================================================

-- 1. Enable Row Level Security on every core table
ALTER TABLE public.regions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.countries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.organisms ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.antibiotics ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.data_sources ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.datasets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.resistance_observations ENABLE ROW LEVEL SECURITY;

-- 2. Defense-in-depth SQL privilege hardening
--    Revoke all default write privileges from anon and authenticated roles.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON TABLE
  public.regions,
  public.countries,
  public.organisms,
  public.antibiotics,
  public.data_sources,
  public.datasets,
  public.resistance_observations
FROM anon, authenticated;

-- Grant read-only SELECT privileges (still strictly gated by RLS policies)
GRANT SELECT ON TABLE
  public.regions,
  public.countries,
  public.organisms,
  public.antibiotics,
  public.data_sources,
  public.datasets,
  public.resistance_observations
TO anon, authenticated;

-- 3. Public read policies — published records only
CREATE POLICY regions_select_published
  ON public.regions
  FOR SELECT
  TO anon, authenticated
  USING (is_published = true);

CREATE POLICY countries_select_published
  ON public.countries
  FOR SELECT
  TO anon, authenticated
  USING (is_published = true);

CREATE POLICY organisms_select_published
  ON public.organisms
  FOR SELECT
  TO anon, authenticated
  USING (is_published = true);

CREATE POLICY antibiotics_select_published
  ON public.antibiotics
  FOR SELECT
  TO anon, authenticated
  USING (is_published = true);

CREATE POLICY data_sources_select_published
  ON public.data_sources
  FOR SELECT
  TO anon, authenticated
  USING (is_published = true);

CREATE POLICY datasets_select_published
  ON public.datasets
  FOR SELECT
  TO anon, authenticated
  USING (is_published = true AND status = 'published');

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

-- 4. Read-only joined view for future published surveillance queries.
--    security_invoker = true ensures the caller's RLS policies are always enforced.
CREATE VIEW public.published_resistance_observations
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
