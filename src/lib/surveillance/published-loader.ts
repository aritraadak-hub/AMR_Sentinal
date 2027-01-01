/**
 * Server-only read-only loader for `public.published_surveillance_observations`.
 *
 * Security & scientific integrity guarantees:
 * - Uses the public anon-key server client ONLY (`createSupabaseServerClient`),
 *   enforcing PostgreSQL Row Level Security (RLS) so unpublished or draft data
 *   can never be returned.
 * - Filters defense-in-depth inside `adaptPublishedObservations()` for
 *   `data_quality_status === 'verified'`, `publication_eligible === true`, and
 *   explicit R/S/I/NS polarity.
 * - Paginates cleanly in 1,000-row windows (ceiling 5,000 rows) to prevent
 *   silent PostgREST truncation.
 * - Never throws during SSR when Supabase is unconfigured or unreachable:
 *   returns `{ status: "unavailable", ... }` with a safe message and zero
 *   leaked credentials, headers, or stack traces.
 */

import {
  adaptPublishedObservations,
  type DbSurveillanceObservationRow,
} from "@/lib/dashboard/adapter";
import {
  createSupabaseServerClient,
  formatSupabaseError,
  type TypedSupabaseClient,
} from "@/lib/supabase/server";
import {
  createEmptyAdapterSummary,
  type PublishedSurveillancePayload,
} from "@/lib/surveillance/types";

const VIEW_NAME = "published_surveillance_observations" as const;

const SELECT_COLUMNS = [
  "id",
  "surveillance_year",
  "period_start_year",
  "period_end_year",
  "period_label",
  "reported_measure_type",
  "number_tested",
  "reported_numerator",
  "reported_percentage",
  "derived_reported_percentage",
  "number_resistant",
  "number_intermediate",
  "number_susceptible",
  "number_non_susceptible",
  "reported_resistance_pct",
  "specimen_category",
  "specimen_scope",
  "care_setting",
  "subnational_region",
  "age_group",
  "stratification_label",
  "breakpoint_standard",
  "breakpoint_version",
  "data_quality_status",
  "publication_eligible",
  "quality_flags",
  "source_report_name",
  "source_table_ref",
  "pdf_page",
  "printed_page",
  "source_footnote",
  "source_row_ref",
  "country_name",
  "country_iso3",
  "region_name",
  "organism_name",
  "organism_code",
  "antibiotic_name",
  "antibiotic_code",
  "aware_category",
  "dataset_slug",
].join(", ");

const PAGE_SIZE = 1000;
const MAX_ROWS = 5000;

export interface QueryResultLike {
  data: unknown[] | null;
  error: unknown;
}

export interface PublishedLoaderClientLike {
  from: (relation: string) => {
    select: (columns: string) => {
      range: (from: number, to: number) => Promise<QueryResultLike>;
    };
  };
}

export interface LoadPublishedOptions {
  /** Optional injected client factory for deterministic offline unit tests. */
  clientFactory?: () => PublishedLoaderClientLike;
  pageSize?: number;
  maxRows?: number;
  now?: () => Date;
}

/**
 * Queries `public.published_surveillance_observations` in read-only mode and
 * adapts verified, publication-eligible rows for Dashboard, Explorer, Trends,
 * and Map workspaces.
 */
export async function loadPublishedSurveillance(
  options: LoadPublishedOptions = {}
): Promise<PublishedSurveillancePayload> {
  const checkedAt = (options.now ? options.now() : new Date()).toISOString();
  const pageSize = Math.max(1, Math.min(options.pageSize ?? PAGE_SIZE, PAGE_SIZE));
  const maxRows = Math.max(pageSize, options.maxRows ?? MAX_ROWS);

  let client: PublishedLoaderClientLike;
  try {
    client = options.clientFactory
      ? options.clientFactory()
      : ((createSupabaseServerClient() as TypedSupabaseClient) as unknown as PublishedLoaderClientLike);
  } catch (err) {
    const safe = formatSupabaseError(err);
    return {
      status: "unavailable",
      message:
        safe.code === "CONFIG_ERROR"
          ? "Database connection is not configured for this environment. No live surveillance query was executed."
          : "Unable to initialize a read-only database connection right now.",
      checkedAt,
      observations: [],
      adapterSummary: createEmptyAdapterSummary(0),
    };
  }

  const rawRows: DbSurveillanceObservationRow[] = [];

  try {
    for (let offset = 0; offset < maxRows; offset += pageSize) {
      const upper = Math.min(offset + pageSize - 1, maxRows - 1);
      const { data, error } = await client
        .from(VIEW_NAME)
        .select(SELECT_COLUMNS)
        .range(offset, upper);

      if (error) {
        const safe = formatSupabaseError(error);
        return {
          status: "unavailable",
          message: `Read-only query to published observations could not be completed (${safe.code}). Showing no unpublished records.`,
          checkedAt,
          observations: [],
          adapterSummary: createEmptyAdapterSummary(0),
        };
      }

      const batch = Array.isArray(data)
        ? (data as DbSurveillanceObservationRow[])
        : [];
      rawRows.push(...batch);

      if (batch.length < pageSize) {
        break;
      }
    }
  } catch (err) {
    const safe = formatSupabaseError(err);
    return {
      status: "unavailable",
      message: `Unable to reach the published surveillance view (${safe.code}). No unpublished data was loaded.`,
      checkedAt,
      observations: [],
      adapterSummary: createEmptyAdapterSummary(0),
    };
  }

  if (rawRows.length === 0) {
    return {
      status: "empty",
      message:
        "0 verified, publication-eligible observations are currently published in Supabase. All staged pilot records remain unpublished pending verification and approval.",
      checkedAt,
      observations: [],
      adapterSummary: createEmptyAdapterSummary(0),
    };
  }

  const adapted = adaptPublishedObservations(rawRows);

  if (adapted.records.length === 0) {
    return {
      status: "empty",
      message: `Fetched ${rawRows.length} row(s), but 0 passed verification, polarity, and single-year checks. Excluded rows remain hidden.`,
      checkedAt,
      observations: [],
      adapterSummary: adapted.summary,
    };
  }

  return {
    status: "ready",
    message: `Loaded ${adapted.records.length} verified published observation${adapted.records.length === 1 ? "" : "s"} (read-only via RLS).`,
    checkedAt,
    observations: adapted.records,
    adapterSummary: adapted.summary,
  };
}

export interface PublishedDatasetEntry {
  id: string;
  data_source_id: string;
  slug: string;
  title: string;
  version: string;
  description: string | null;
  source_url: string | null;
  license_name: string | null;
  citation_text: string | null;
  coverage_start_year: number | null;
  coverage_end_year: number | null;
  validation_status: string;
  checksum_sha256: string | null;
  record_count: number | null;
  published_at: string | null;
}

export interface PublishedDatasetsStatus {
  status: "ready" | "empty" | "unavailable";
  message: string;
  datasets: PublishedDatasetEntry[];
  sourcesById: Record<string, PublishedDataSourceEntry>;
}

export interface PublishedDataSourceEntry {
  id: string;
  code: string;
  name: string;
  acronym: string | null;
  source_type: string;
  official_url: string | null;
  license_name: string | null;
  license_url: string | null;
  citation_template: string | null;
  description: string | null;
}

export interface PublishedDataSourcesStatus {
  status: "ready" | "empty" | "unavailable";
  message: string;
  sources: PublishedDataSourceEntry[];
  datasetsBySourceId: Record<string, PublishedDatasetEntry[]>;
}

/**
 * Read-only RLS check for published datasets on `/datasets`.
 * Never returns draft or unpublished datasets.
 */
export async function loadPublishedDatasetsStatus(): Promise<PublishedDatasetsStatus> {
  try {
    const client = createSupabaseServerClient();
    const [{ data, error }, { data: sourceData }] = await Promise.all([
      client
        .from("datasets")
        .select(
          "id, data_source_id, slug, title, version, description, source_url, license_name, citation_text, coverage_start_year, coverage_end_year, validation_status, checksum_sha256, record_count, published_at"
        )
        .eq("is_published", true)
        .eq("status", "published")
        .order("coverage_end_year", { ascending: false })
        .limit(100),
      client
        .from("data_sources")
        .select(
          "id, code, name, acronym, source_type, official_url, license_name, license_url, citation_template, description"
        )
        .eq("is_published", true)
        .order("name", { ascending: true })
        .limit(100),
    ]);

    if (error) {
      const safe = formatSupabaseError(error);
      return {
        status: "unavailable",
        message: `Published dataset catalog check unavailable (${safe.code}). Showing no unpublished datasets.`,
        datasets: [],
        sourcesById: {},
      };
    }

    const sourcesById: Record<string, PublishedDataSourceEntry> = {};
    for (const src of (sourceData ?? []) as PublishedDataSourceEntry[]) {
      sourcesById[src.id] = src;
    }

    const rows = (data ?? []) as PublishedDatasetEntry[];
    if (rows.length === 0) {
      return {
        status: "empty",
        message:
          "No datasets are currently published in Supabase. Draft and pending datasets remain private until scientific approval.",
        datasets: [],
        sourcesById,
      };
    }

    return {
      status: "ready",
      message: `${rows.length} verified dataset${rows.length === 1 ? "" : "s"} published in Supabase (read-only via RLS).`,
      datasets: rows,
      sourcesById,
    };
  } catch (err) {
    const safe = formatSupabaseError(err);
    return {
      status: "unavailable",
      message:
        safe.code === "CONFIG_ERROR"
          ? "Database connection is not configured for this environment. No live datasets were loaded."
          : "Unable to load published datasets right now.",
      datasets: [],
      sourcesById: {},
    };
  }
}

/**
 * Read-only RLS loader for published primary surveillance sources and their
 * linked datasets on `/research`. Never fabricates papers, DOIs, or citations.
 */
export async function loadPublishedDataSourcesStatus(): Promise<PublishedDataSourcesStatus> {
  try {
    const client = createSupabaseServerClient();
    const [{ data, error }, { data: datasetData }] = await Promise.all([
      client
        .from("data_sources")
        .select(
          "id, code, name, acronym, source_type, official_url, license_name, license_url, citation_template, description"
        )
        .eq("is_published", true)
        .order("name", { ascending: true })
        .limit(100),
      client
        .from("datasets")
        .select(
          "id, data_source_id, slug, title, version, description, source_url, license_name, citation_text, coverage_start_year, coverage_end_year, validation_status, checksum_sha256, record_count, published_at"
        )
        .eq("is_published", true)
        .eq("status", "published")
        .order("coverage_end_year", { ascending: false })
        .limit(200),
    ]);

    if (error) {
      const safe = formatSupabaseError(error);
      return {
        status: "unavailable",
        message: `Published source library unavailable (${safe.code}). Showing no unpublished references.`,
        sources: [],
        datasetsBySourceId: {},
      };
    }

    const datasetsBySourceId: Record<string, PublishedDatasetEntry[]> = {};
    for (const ds of (datasetData ?? []) as PublishedDatasetEntry[]) {
      if (!datasetsBySourceId[ds.data_source_id]) {
        datasetsBySourceId[ds.data_source_id] = [];
      }
      datasetsBySourceId[ds.data_source_id]?.push(ds);
    }

    const sources = (data ?? []) as PublishedDataSourceEntry[];
    if (sources.length === 0) {
      return {
        status: "empty",
        message:
          "No primary surveillance sources are currently published in Supabase.",
        sources: [],
        datasetsBySourceId,
      };
    }

    return {
      status: "ready",
      message: `${sources.length} verified primary surveillance source${sources.length === 1 ? "" : "s"} published (read-only via RLS).`,
      sources,
      datasetsBySourceId,
    };
  } catch (err) {
    const safe = formatSupabaseError(err);
    return {
      status: "unavailable",
      message:
        safe.code === "CONFIG_ERROR"
          ? "Database connection is not configured for this environment."
          : "Unable to load published sources right now.",
      sources: [],
      datasetsBySourceId: {},
    };
  }
}

export interface PortalOverviewSummary {
  status: "ready" | "empty" | "unavailable";
  observationCount: number | null;
  resistantCount: number | null;
  susceptibleCount: number | null;
  intermediateCount: number | null;
  nonSusceptibleCount: number | null;
  datasetCount: number | null;
  sourceCount: number | null;
  organismCount: number | null;
  antibioticCount: number | null;
  countryCount: number | null;
  yearMin: number | null;
  yearMax: number | null;
  sources: PublishedDataSourceEntry[];
  datasets: PublishedDatasetEntry[];
}

/**
 * Lightweight live summary loader for the public `/` Scientific Surveillance
 * Portal. Uses anon-key RLS ONLY; never leaks unpublished records and never
 * substitutes synthetic numbers when unavailable.
 */
export async function loadPortalOverviewSummary(): Promise<PortalOverviewSummary> {
  const empty: PortalOverviewSummary = {
    status: "unavailable",
    observationCount: null,
    resistantCount: null,
    susceptibleCount: null,
    intermediateCount: null,
    nonSusceptibleCount: null,
    datasetCount: null,
    sourceCount: null,
    organismCount: null,
    antibioticCount: null,
    countryCount: null,
    yearMin: null,
    yearMax: null,
    sources: [],
    datasets: [],
  };

  try {
    const client = createSupabaseServerClient();
    const [
      obsRes,
      dsRes,
      srcRes,
      orgRes,
      abxRes,
      ctyRes,
    ] = await Promise.all([
      client
        .from("published_surveillance_observations")
        .select("reported_measure_type, surveillance_year")
        .limit(5000),
      client
        .from("datasets")
        .select(
          "id, data_source_id, slug, title, version, description, source_url, license_name, citation_text, coverage_start_year, coverage_end_year, validation_status, checksum_sha256, record_count, published_at"
        )
        .eq("is_published", true)
        .eq("status", "published")
        .order("coverage_end_year", { ascending: false })
        .limit(50),
      client
        .from("data_sources")
        .select(
          "id, code, name, acronym, source_type, official_url, license_name, license_url, citation_template, description"
        )
        .eq("is_published", true)
        .order("name", { ascending: true })
        .limit(50),
      client
        .from("organisms")
        .select("id", { count: "exact", head: true })
        .eq("is_published", true),
      client
        .from("antibiotics")
        .select("id", { count: "exact", head: true })
        .eq("is_published", true),
      client
        .from("countries")
        .select("id", { count: "exact", head: true })
        .eq("is_published", true),
    ]);

    if (obsRes.error || dsRes.error || srcRes.error) {
      return empty;
    }

    const obsRows = (obsRes.data ?? []) as Array<{
      reported_measure_type: string | null;
      surveillance_year: number | null;
    }>;

    let resistantCount = 0;
    let susceptibleCount = 0;
    let intermediateCount = 0;
    let nonSusceptibleCount = 0;
    let yearMin: number | null = null;
    let yearMax: number | null = null;

    for (const row of obsRows) {
      if (row.reported_measure_type === "resistant") resistantCount += 1;
      else if (row.reported_measure_type === "susceptible") susceptibleCount += 1;
      else if (row.reported_measure_type === "intermediate") intermediateCount += 1;
      else if (row.reported_measure_type === "non_susceptible") nonSusceptibleCount += 1;

      if (typeof row.surveillance_year === "number") {
        if (yearMin === null || row.surveillance_year < yearMin) {
          yearMin = row.surveillance_year;
        }
        if (yearMax === null || row.surveillance_year > yearMax) {
          yearMax = row.surveillance_year;
        }
      }
    }

    const datasets = (dsRes.data ?? []) as PublishedDatasetEntry[];
    const sources = (srcRes.data ?? []) as PublishedDataSourceEntry[];

    return {
      status: obsRows.length > 0 ? "ready" : "empty",
      observationCount: obsRows.length,
      resistantCount,
      susceptibleCount,
      intermediateCount,
      nonSusceptibleCount,
      datasetCount: datasets.length,
      sourceCount: sources.length,
      organismCount: orgRes.count ?? null,
      antibioticCount: abxRes.count ?? null,
      countryCount: ctyRes.count ?? null,
      yearMin,
      yearMax,
      sources,
      datasets,
    };
  } catch {
    return empty;
  }
}

export interface PublishedOrganismEntry {
  id: string;
  code: string;
  scientific_name: string;
  common_name: string | null;
  taxonomic_rank: string;
  gram_status: string | null;
  ncbi_taxon_id: number | null;
  who_priority_tier: string | null;
  is_phenotype_subset: boolean;
  parent_organism_id: string | null;
  description: string | null;
}

export interface PublishedOrganismsStatus {
  status: "ready" | "empty" | "unavailable";
  message: string;
  checkedAt: string;
  organisms: PublishedOrganismEntry[];
}

/**
 * Read-only RLS check for published organisms on `/organisms`.
 * Never returns draft or unpublished reference rows.
 */
export async function loadPublishedOrganismsStatus(): Promise<PublishedOrganismsStatus> {
  const checkedAt = new Date().toISOString();
  try {
    const client = createSupabaseServerClient();
    const { data, error } = await client
      .from("organisms")
      .select(
        "id, code, scientific_name, common_name, taxonomic_rank, gram_status, ncbi_taxon_id, who_priority_tier, is_phenotype_subset, parent_organism_id, description"
      )
      .eq("is_published", true)
      .order("scientific_name", { ascending: true })
      .limit(500);

    if (error) {
      const safe = formatSupabaseError(error);
      return {
        status: "unavailable",
        message: `Published organism catalog check unavailable (${safe.code}). Showing no unpublished records.`,
        checkedAt,
        organisms: [],
      };
    }

    const rows = (data ?? []) as PublishedOrganismEntry[];
    if (rows.length === 0) {
      return {
        status: "empty",
        message:
          "0 organisms are currently published in Supabase. Staged reference records remain private until approved under Gate G4 (Migration 0007).",
        checkedAt,
        organisms: [],
      };
    }

    return {
      status: "ready",
      message: `Loaded ${rows.length} published organism${rows.length === 1 ? "" : "s"} (read-only via RLS).`,
      checkedAt,
      organisms: rows,
    };
  } catch (err) {
    const safe = formatSupabaseError(err);
    return {
      status: "unavailable",
      message:
        safe.code === "CONFIG_ERROR"
          ? "Database connection is not configured for this environment. No live organism query was executed."
          : "Unable to load published organisms right now. Showing no unpublished records.",
      checkedAt,
      organisms: [],
    };
  }
}

export interface PublishedAntibioticEntry {
  id: string;
  code: string;
  name: string;
  antibiotic_class: string | null;
  subclass: string | null;
  atc_code: string | null;
  aware_category: string | null;
  who_essential: boolean | null;
  description: string | null;
}

export interface PublishedAntibioticsStatus {
  status: "ready" | "empty" | "unavailable";
  message: string;
  checkedAt: string;
  antibiotics: PublishedAntibioticEntry[];
}

/**
 * Read-only RLS check for published antibiotics on `/antibiotics`.
 * Never returns draft or unpublished reference rows.
 */
export async function loadPublishedAntibioticsStatus(): Promise<PublishedAntibioticsStatus> {
  const checkedAt = new Date().toISOString();
  try {
    const client = createSupabaseServerClient();
    const { data, error } = await client
      .from("antibiotics")
      .select(
        "id, code, name, antibiotic_class, subclass, atc_code, aware_category, who_essential, description"
      )
      .eq("is_published", true)
      .order("name", { ascending: true })
      .limit(500);

    if (error) {
      const safe = formatSupabaseError(error);
      return {
        status: "unavailable",
        message: `Published antibiotic catalog check unavailable (${safe.code}). Showing no unpublished records.`,
        checkedAt,
        antibiotics: [],
      };
    }

    const rows = (data ?? []) as PublishedAntibioticEntry[];
    if (rows.length === 0) {
      return {
        status: "empty",
        message:
          "0 antibiotics are currently published in Supabase. Staged reference records remain private until approved under Gate G4 (Migration 0007).",
        checkedAt,
        antibiotics: [],
      };
    }

    return {
      status: "ready",
      message: `Loaded ${rows.length} published antimicrobial agent${rows.length === 1 ? "" : "s"} (read-only via RLS).`,
      checkedAt,
      antibiotics: rows,
    };
  } catch (err) {
    const safe = formatSupabaseError(err);
    return {
      status: "unavailable",
      message:
        safe.code === "CONFIG_ERROR"
          ? "Database connection is not configured for this environment. No live antibiotic query was executed."
          : "Unable to load published antibiotics right now. Showing no unpublished records.",
      checkedAt,
      antibiotics: [],
    };
  }
}
