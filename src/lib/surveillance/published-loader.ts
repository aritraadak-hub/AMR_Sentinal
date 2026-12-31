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
  slug: string;
  title: string;
  version: string;
  coverage_start_year: number | null;
  coverage_end_year: number | null;
  record_count: number | null;
  published_at: string | null;
  source_url: string | null;
}

export interface PublishedDatasetsStatus {
  status: "ready" | "empty" | "unavailable";
  message: string;
  datasets: PublishedDatasetEntry[];
}

/**
 * Read-only RLS check for published datasets on `/datasets`.
 * Never returns draft or unpublished datasets.
 */
export async function loadPublishedDatasetsStatus(): Promise<PublishedDatasetsStatus> {
  try {
    const client = createSupabaseServerClient();
    const { data, error } = await client
      .from("datasets")
      .select(
        "id, slug, title, version, coverage_start_year, coverage_end_year, record_count, published_at, source_url"
      )
      .eq("is_published", true)
      .eq("status", "published")
      .order("published_at", { ascending: false })
      .limit(100);

    if (error) {
      const safe = formatSupabaseError(error);
      return {
        status: "unavailable",
        message: `Published dataset catalog check unavailable (${safe.code}). Showing synthetic demo catalog only.`,
        datasets: [],
      };
    }

    const rows = (data ?? []) as PublishedDatasetEntry[];
    if (rows.length === 0) {
      return {
        status: "empty",
        message:
          "0 datasets are currently published in Supabase. Draft and pending datasets remain private until scientific approval (Gate G4).",
        datasets: [],
      };
    }

    return {
      status: "ready",
      message: `${rows.length} verified dataset${rows.length === 1 ? "" : "s"} published in Supabase (read-only via RLS).`,
      datasets: rows,
    };
  } catch (err) {
    const safe = formatSupabaseError(err);
    return {
      status: "unavailable",
      message:
        safe.code === "CONFIG_ERROR"
          ? "Database connection is not configured for this environment. Showing synthetic demo catalog only."
          : "Unable to check published datasets right now. Showing synthetic demo catalog only.",
      datasets: [],
    };
  }
}
