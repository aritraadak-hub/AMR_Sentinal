/**
 * Pure scientific data adapter: Supabase `published_surveillance_observations`
 * rows -> dashboard-ready aggregate records.
 *
 * Scientific integrity invariants:
 * - Keeps `resistant` (R), `susceptible` (S), `intermediate` (I), and
 *   `non_susceptible` (NS) strictly separated. NEVER derives R as 100 - S.
 * - Defense-in-depth gate: skips any row that is not `verified` and
 *   `publication_eligible === true`.
 * - Preserves missing/zero/NaN/Infinity denominators and counts as `null`
 *   (never coerced to 0).
 * - Flags small sample sizes (n < 30) explicitly without dropping them.
 * - Excludes multi-year period rows lacking a single `surveillance_year`
 *   instead of silently collapsing a range into one year.
 * - Normalizes missing optional metadata without fabricating scientific facts.
 */

export type MeasureType =
  | "resistant"
  | "susceptible"
  | "intermediate"
  | "non_susceptible";

export const VALID_MEASURE_TYPES: readonly MeasureType[] = [
  "resistant",
  "susceptible",
  "intermediate",
  "non_susceptible",
];

export const SMALL_SAMPLE_THRESHOLD = 30;

/**
 * Minimal structural subset matching `public.published_surveillance_observations`
 * from Migration 0005 (`src/lib/supabase/database.types.ts`).
 */
export interface DbSurveillanceObservationRow {
  id: string;
  surveillance_year: number | null;
  period_start_year?: number | null;
  period_end_year?: number | null;
  period_label?: string | null;
  reported_measure_type: string | null;
  number_tested: number | null;
  reported_numerator?: number | null;
  reported_percentage?: number | null;
  derived_reported_percentage?: number | null;
  number_resistant?: number | null;
  number_intermediate?: number | null;
  number_susceptible?: number | null;
  number_non_susceptible?: number | null;
  reported_resistance_pct?: number | null;
  specimen_category?: string | null;
  specimen_scope?: string | null;
  care_setting?: string | null;
  subnational_region?: string | null;
  age_group?: string | null;
  stratification_label?: string | null;
  breakpoint_standard?: string | null;
  breakpoint_version?: string | null;
  data_quality_status: string;
  publication_eligible: boolean;
  quality_flags?: string[] | null;
  source_report_name?: string | null;
  source_table_ref?: string | null;
  pdf_page?: number | null;
  printed_page?: string | null;
  source_footnote?: string | null;
  source_row_ref?: string | null;
  country_name?: string | null;
  country_iso3?: string | null;
  region_name?: string | null;
  organism_name?: string | null;
  organism_code?: string | null;
  antibiotic_name?: string | null;
  antibiotic_code?: string | null;
  aware_category?: string | null;
  dataset_slug?: string | null;
}

export type AdapterSkipReason =
  | "not_verified_or_ineligible"
  | "unknown_measure_type"
  | "measure_filter_mismatch"
  | "missing_single_year"
  | "multi_year_period_not_collapsed";

export interface AdaptedObservationRecord {
  id: string;
  year: number;
  measureType: MeasureType;
  regionLabel: string;
  countryLabel: string;
  organismName: string;
  antibioticName: string;
  specimenLabel: string;
  astCount: number | null;
  numeratorCount: number | null;
  /** Exact verbatim/reported percentage for this measure polarity (0..100), or null. */
  reportedPct: number | null;
  /** Derived percentage from sanitized counts (numerator / ast * 100), or null. */
  derivedPct: number | null;
  /** Explicit small-sample marker when astCount is known and < 30. */
  isSmallSample: boolean;
  /** Flags generated during sanitization (never mutates raw source metadata). */
  adapterFlags: string[];
  sourceFlags: string[];
  provenance: {
    datasetSlug: string | null;
    sourceReportName: string | null;
    sourceTableRef: string | null;
    pdfPage: number | null;
    printedPage: string | null;
    sourceRowRef: string | null;
    sourceFootnote: string | null;
  };
}

export interface AdapterOptions {
  /** Optional strict filter to keep a single polarity (e.g., "resistant" or "susceptible"). */
  measureTypeFilter?: MeasureType;
  smallSampleThreshold?: number;
}

export interface AdapterResult {
  records: AdaptedObservationRecord[];
  skipped: Array<{ id: string; reason: AdapterSkipReason }>;
  summary: {
    inputCount: number;
    adaptedCount: number;
    skippedCount: number;
    smallSampleCount: number;
    nullOrInvalidDenominatorCount: number;
    invalidNumeratorCount: number;
    multiYearExcludedCount: number;
    byMeasureType: Record<MeasureType, number>;
  };
}

function isValidMeasureType(raw: string | null): raw is MeasureType {
  return (
    raw !== null && (VALID_MEASURE_TYPES as readonly string[]).includes(raw)
  );
}

function sanitizeNonNegativeInt(value: unknown): {
  value: number | null;
  invalid: boolean;
} {
  if (value === null || value === undefined) {
    return { value: null, invalid: false };
  }
  if (typeof value !== "number" || !Number.isFinite(value)) {
    return { value: null, invalid: true };
  }
  if (!Number.isInteger(value) || value < 0) {
    return { value: null, invalid: true };
  }
  return { value, invalid: false };
}

function sanitizePercentage(value: unknown): {
  value: number | null;
  invalid: boolean;
} {
  if (value === null || value === undefined) {
    return { value: null, invalid: false };
  }
  if (typeof value !== "number" || !Number.isFinite(value)) {
    return { value: null, invalid: true };
  }
  if (value < 0 || value > 100) {
    return { value: null, invalid: true };
  }
  return { value: Number(value.toFixed(3)), invalid: false };
}

function cleanText(raw: string | null | undefined, fallback: string): string {
  if (typeof raw !== "string") return fallback;
  const trimmed = raw.trim();
  return trimmed.length > 0 ? trimmed : fallback;
}

function cleanOptionalText(raw: string | null | undefined): string | null {
  if (typeof raw !== "string") return null;
  const trimmed = raw.trim();
  return trimmed.length > 0 ? trimmed : null;
}

function pickNumeratorForMeasure(
  row: DbSurveillanceObservationRow,
  measureType: MeasureType
): unknown {
  if (row.reported_numerator !== null && row.reported_numerator !== undefined) {
    return row.reported_numerator;
  }
  switch (measureType) {
    case "resistant":
      return row.number_resistant;
    case "susceptible":
      return row.number_susceptible;
    case "intermediate":
      return row.number_intermediate;
    case "non_susceptible":
      return row.number_non_susceptible;
  }
}

function pickReportedPctForMeasure(
  row: DbSurveillanceObservationRow,
  measureType: MeasureType
): unknown {
  if (
    row.reported_percentage !== null &&
    row.reported_percentage !== undefined
  ) {
    return row.reported_percentage;
  }
  // Strict polarity isolation: only read reported_resistance_pct for 'resistant' rows
  if (measureType === "resistant") {
    return row.reported_resistance_pct;
  }
  return null;
}

export function adaptPublishedObservations(
  rows: readonly DbSurveillanceObservationRow[],
  options: AdapterOptions = {}
): AdapterResult {
  const threshold = options.smallSampleThreshold ?? SMALL_SAMPLE_THRESHOLD;
  const records: AdaptedObservationRecord[] = [];
  const skipped: Array<{ id: string; reason: AdapterSkipReason }> = [];

  const byMeasureType: Record<MeasureType, number> = {
    resistant: 0,
    susceptible: 0,
    intermediate: 0,
    non_susceptible: 0,
  };

  let smallSampleCount = 0;
  let nullOrInvalidDenominatorCount = 0;
  let invalidNumeratorCount = 0;
  let multiYearExcludedCount = 0;

  for (const row of rows) {
    // 1. Defense-in-depth publication & verification gate
    if (
      row.data_quality_status !== "verified" ||
      row.publication_eligible !== true
    ) {
      skipped.push({ id: row.id, reason: "not_verified_or_ineligible" });
      continue;
    }

    // 2. Explicit measure polarity required (never default to 'resistant')
    if (!isValidMeasureType(row.reported_measure_type)) {
      skipped.push({ id: row.id, reason: "unknown_measure_type" });
      continue;
    }
    const measureType = row.reported_measure_type;

    if (
      options.measureTypeFilter &&
      measureType !== options.measureTypeFilter
    ) {
      skipped.push({ id: row.id, reason: "measure_filter_mismatch" });
      continue;
    }

    // 3. Single year required; never collapse multi-year periods silently
    const yearRaw = row.surveillance_year;
    if (
      typeof yearRaw !== "number" ||
      !Number.isInteger(yearRaw) ||
      yearRaw < 1900 ||
      yearRaw > 2100
    ) {
      const hasMultiYearRange =
        typeof row.period_start_year === "number" &&
        typeof row.period_end_year === "number";
      if (hasMultiYearRange) {
        multiYearExcludedCount += 1;
        skipped.push({ id: row.id, reason: "multi_year_period_not_collapsed" });
      } else {
        skipped.push({ id: row.id, reason: "missing_single_year" });
      }
      continue;
    }

    const adapterFlags: string[] = [];

    // 4. Denominator sanitization (null, zero, negative, NaN, Infinity, non-integer -> null)
    const denomCheck = sanitizeNonNegativeInt(row.number_tested);
    let astCount = denomCheck.value;
    if (denomCheck.invalid || astCount === null || astCount === 0) {
      nullOrInvalidDenominatorCount += 1;
      if (denomCheck.invalid) {
        adapterFlags.push("invalid_denominator");
      } else if (astCount === 0) {
        adapterFlags.push("zero_denominator");
        astCount = null;
      } else {
        adapterFlags.push("missing_denominator");
      }
    }

    // 5. Numerator sanitization (polarity-isolated)
    const numCheck = sanitizeNonNegativeInt(
      pickNumeratorForMeasure(row, measureType)
    );
    let numeratorCount = numCheck.value;
    if (numCheck.invalid) {
      invalidNumeratorCount += 1;
      adapterFlags.push("invalid_numerator");
    } else if (
      numeratorCount !== null &&
      astCount !== null &&
      numeratorCount > astCount
    ) {
      invalidNumeratorCount += 1;
      numeratorCount = null;
      adapterFlags.push("numerator_exceeds_denominator");
    } else if (numeratorCount !== null && astCount === null) {
      // Cannot interpret numerator rate without a valid positive denominator
      adapterFlags.push("numerator_without_denominator");
    }

    // 6. Reported percentage sanitization (polarity-isolated)
    const pctCheck = sanitizePercentage(
      pickReportedPctForMeasure(row, measureType)
    );
    const reportedPct = pctCheck.value;
    if (pctCheck.invalid) {
      adapterFlags.push("invalid_reported_percentage");
    } else if (reportedPct === null) {
      adapterFlags.push("missing_reported_percentage");
    }

    // 7. Derived percentage strictly from sanitized counts (never 100 - S)
    const derivedPct =
      astCount !== null && astCount > 0 && numeratorCount !== null
        ? Number(((numeratorCount / astCount) * 100).toFixed(1))
        : null;

    // 8. Small sample size flag (n < 30)
    const isSmallSample = astCount !== null && astCount < threshold;
    if (isSmallSample) {
      smallSampleCount += 1;
      adapterFlags.push("small_sample_n_lt_30");
    }

    // 9. Safe metadata normalization (no fabricated values)
    const countryLabel = cleanText(row.country_name, "Unspecified country");
    const regionLabel =
      cleanOptionalText(row.subnational_region) ??
      cleanOptionalText(row.region_name) ??
      countryLabel;
    const organismName = cleanText(row.organism_name, "Unspecified organism");
    const antibioticName = cleanText(
      row.antibiotic_name,
      "Unspecified antibiotic"
    );
    const specimenLabel =
      cleanOptionalText(row.specimen_scope) ??
      cleanOptionalText(row.specimen_category) ??
      "Unspecified specimen";

    if (
      countryLabel === "Unspecified country" ||
      organismName === "Unspecified organism" ||
      antibioticName === "Unspecified antibiotic"
    ) {
      adapterFlags.push("missing_metadata");
    }

    byMeasureType[measureType] += 1;

    records.push({
      id: row.id,
      year: yearRaw,
      measureType,
      regionLabel,
      countryLabel,
      organismName,
      antibioticName,
      specimenLabel,
      astCount,
      numeratorCount,
      reportedPct,
      derivedPct,
      isSmallSample,
      adapterFlags,
      sourceFlags: Array.isArray(row.quality_flags) ? row.quality_flags : [],
      provenance: {
        datasetSlug: cleanOptionalText(row.dataset_slug),
        sourceReportName: cleanOptionalText(row.source_report_name),
        sourceTableRef: cleanOptionalText(row.source_table_ref),
        pdfPage:
          typeof row.pdf_page === "number" &&
          Number.isInteger(row.pdf_page) &&
          row.pdf_page > 0
            ? row.pdf_page
            : null,
        printedPage: cleanOptionalText(row.printed_page),
        sourceRowRef: cleanOptionalText(row.source_row_ref),
        sourceFootnote: cleanOptionalText(row.source_footnote),
      },
    });
  }

  return {
    records,
    skipped,
    summary: {
      inputCount: rows.length,
      adaptedCount: records.length,
      skippedCount: skipped.length,
      smallSampleCount,
      nullOrInvalidDenominatorCount,
      invalidNumeratorCount,
      multiYearExcludedCount,
      byMeasureType,
    },
  };
}
