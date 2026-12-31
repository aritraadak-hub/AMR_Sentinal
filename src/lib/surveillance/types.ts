/**
 * Shared client-safe types and pure transforms for switching AMR Sentinel
 * workspaces cleanly between:
 *   1. `verified` — verified, publication-eligible rows from Supabase
 *      `public.published_surveillance_observations` (strictly read-only, RLS).
 *   2. `demo` — clearly labelled synthetic demonstration fixtures.
 *
 * Scientific invariants:
 * - Zero server/database imports here (safe in Client Components).
 * - Preserves R, S, I, and NS polarity verbatim (never derives R from 100 - S).
 * - Preserves null denominators (never converts null/zero to 0%).
 * - Carries specimen scope and source provenance alongside observation IDs.
 */

import type {
  AdaptedObservationRecord,
  AdapterResult,
} from "@/lib/dashboard/adapter";
import type { SurveillanceRecord } from "@/lib/dashboard/aggregation";

export type LiveDataStatus = "ready" | "empty" | "unavailable";

export type ActiveDataSourceMode = "verified" | "demo";

export interface PublishedSurveillancePayload {
  status: LiveDataStatus;
  /** Safe user-facing message (never contains credentials, headers, or stacks). */
  message: string;
  /** ISO-8601 timestamp when the server-side read check completed. */
  checkedAt: string;
  /** Adapted observations passing verification, eligibility, and polarity checks. */
  observations: AdaptedObservationRecord[];
  /** Exact adapter summary including skipped rows and polarity counts. */
  adapterSummary: AdapterResult["summary"];
}

export interface SurveillanceFilterOptions {
  years: number[];
  regions: string[];
  organisms: string[];
  antibiotics: string[];
}

export function createEmptyAdapterSummary(
  inputCount = 0
): AdapterResult["summary"] {
  return {
    inputCount,
    adaptedCount: 0,
    skippedCount: 0,
    smallSampleCount: 0,
    nullOrInvalidDenominatorCount: 0,
    invalidNumeratorCount: 0,
    multiYearExcludedCount: 0,
    byMeasureType: {
      resistant: 0,
      susceptible: 0,
      intermediate: 0,
      non_susceptible: 0,
    },
  };
}

/**
 * Converts adapted published observations into `SurveillanceRecord` objects
 * accepted by existing weighted aggregation, chart, map, and export helpers.
 * Preserves null denominators and prefers count-derived percentage only when
 * valid counts exist; otherwise keeps verbatim reported percentage.
 */
export function toSurveillanceRecords(
  observations: readonly AdaptedObservationRecord[]
): SurveillanceRecord[] {
  return observations.map((obs) => ({
    id: obs.id,
    year: obs.year,
    region: obs.regionLabel,
    organism: obs.organismName,
    antibiotic: obs.antibioticName,
    measureType: obs.measureType,
    testedCount: obs.astCount,
    numeratorCount: obs.numeratorCount,
    percentage: obs.derivedPct ?? obs.reportedPct,
  }));
}

/**
 * Derives sorted, deduplicated filter lists directly from the active dataset
 * so synthetic demo labels never leak into Verified Published mode.
 */
export function deriveFilterOptions(
  records: readonly SurveillanceRecord[]
): SurveillanceFilterOptions {
  const yearSet = new Set<number>();
  const regionSet = new Set<string>();
  const organismSet = new Set<string>();
  const antibioticSet = new Set<string>();

  for (const r of records) {
    yearSet.add(r.year);
    if (r.region) regionSet.add(r.region);
    if (r.organism) organismSet.add(r.organism);
    if (r.antibiotic) antibioticSet.add(r.antibiotic);
  }

  return {
    years: Array.from(yearSet).sort((a, b) => a - b),
    regions: Array.from(regionSet).sort((a, b) => a.localeCompare(b)),
    organisms: Array.from(organismSet).sort((a, b) => a.localeCompare(b)),
    antibiotics: Array.from(antibioticSet).sort((a, b) => a.localeCompare(b)),
  };
}

/**
 * Formats a concise human-readable provenance citation from verified metadata
 * without inventing missing table/page details.
 */
export function formatProvenanceLabel(
  obs: AdaptedObservationRecord | undefined
): string {
  if (!obs) return "—";
  const parts: string[] = [];
  if (obs.provenance.sourceReportName) {
    parts.push(obs.provenance.sourceReportName);
  } else if (obs.provenance.datasetSlug) {
    parts.push(obs.provenance.datasetSlug);
  }
  if (obs.provenance.sourceTableRef) {
    parts.push(obs.provenance.sourceTableRef);
  }
  if (obs.provenance.printedPage) {
    parts.push(`p. ${obs.provenance.printedPage}`);
  } else if (obs.provenance.pdfPage !== null) {
    parts.push(`PDF p. ${obs.provenance.pdfPage}`);
  }
  return parts.length > 0 ? parts.join(" · ") : "Source ref unavailable";
}

export function getInitialDataSourceMode(): ActiveDataSourceMode {
  // Always default to Verified Published so the user sees real verified rows
  // when available and an honest empty/unavailable state when none are published.
  return "verified";
}
