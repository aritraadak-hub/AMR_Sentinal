/**
 * Pure scientific aggregation helpers for AMR Sentinel dashboard summaries.
 *
 * Scientific integrity rules:
 * - Supports four strictly isolated measurement modes:
 *     resistant (R), susceptible (S), intermediate (I), non_susceptible (NS).
 * - NEVER combines different measurement types in a single percentage.
 * - NEVER calculates resistance as 100 - susceptibility.
 * - Weighted percentage = sum(numeratorCount) / sum(testedCount) * 100.
 * - Null, zero, negative, non-finite, or over-denominator values NEVER become 0%.
 * - Clearly separates:
 *     1. observationCount: number of aggregate surveillance rows
 *     2. astCount: total antibiotic susceptibility tests (sum of valid denominators)
 *     3. uniqueIsolates: `null` (not deduplicated across drug panels)
 */

export type MeasureType =
  | "resistant"
  | "susceptible"
  | "intermediate"
  | "non_susceptible";

export const ALL_MEASURE_TYPES: readonly MeasureType[] = [
  "resistant",
  "susceptible",
  "intermediate",
  "non_susceptible",
];

export const SMALL_SAMPLE_THRESHOLD = 30;

export interface MeasureModeMeta {
  id: MeasureType;
  label: string;
  shortCode: string;
  shortLabel: string;
  numeratorLabel: string;
  weightedLabel: string;
  barColorClass: string;
  badgeClasses: string;
  seriesColors: readonly [string, string, string, string];
  unitLabel: string;
  description: string;
}

export const MEASURE_MODE_META: Record<MeasureType, MeasureModeMeta> = {
  resistant: {
    id: "resistant",
    label: "Resistant (R)",
    shortCode: "R",
    shortLabel: "% R",
    numeratorLabel: "Resistant ASTs",
    weightedLabel: "Weighted % R",
    barColorClass: "bg-forest",
    badgeClasses: "border-rose-300 bg-rose-50 text-rose-900",
    seriesColors: ["#14532D", "#15803D", "#0F766E", "#166534"],
    unitLabel: "% R (demo)",
    description:
      "Explicitly reported resistant (R) synthetic observations only.",
  },
  susceptible: {
    id: "susceptible",
    label: "Susceptible (S)",
    shortCode: "S",
    shortLabel: "% S",
    numeratorLabel: "Susceptible ASTs",
    weightedLabel: "Weighted % S",
    barColorClass: "bg-primary",
    badgeClasses: "border-primary/30 bg-light-green text-forest",
    seriesColors: ["#15803D", "#16A34A", "#0D9488", "#14532D"],
    unitLabel: "% S (demo)",
    description:
      "Explicitly reported susceptible (S) synthetic observations only. Never inverted into resistance.",
  },
  intermediate: {
    id: "intermediate",
    label: "Intermediate (I)",
    shortCode: "I",
    shortLabel: "% I",
    numeratorLabel: "Intermediate ASTs",
    weightedLabel: "Weighted % I",
    barColorClass: "bg-amber-600",
    badgeClasses: "border-amber-300 bg-amber-50 text-amber-900",
    seriesColors: ["#B45309", "#D97706", "#92400E", "#78350F"],
    unitLabel: "% I (demo)",
    description:
      "Explicitly reported intermediate (I) synthetic observations only.",
  },
  non_susceptible: {
    id: "non_susceptible",
    label: "Non-susceptible (NS)",
    shortCode: "NS",
    shortLabel: "% NS",
    numeratorLabel: "Non-susceptible ASTs",
    weightedLabel: "Weighted % NS",
    barColorClass: "bg-orange-600",
    badgeClasses: "border-orange-300 bg-orange-50 text-orange-900",
    seriesColors: ["#C2410C", "#EA580C", "#9A3412", "#7C2D12"],
    unitLabel: "% NS (demo)",
    description:
      "Explicitly reported non-susceptible (NS) synthetic observations only.",
  },
};

export interface SurveillanceRecord {
  id: string;
  year: number;
  region: string;
  organism: string;
  antibiotic: string;
  measureType: MeasureType;
  testedCount: number | null;
  numeratorCount: number | null;
  percentage: number | null;
}

export interface DashboardFilters {
  measureType: MeasureType;
  region: string;
  organism: string;
  antibiotic: string;
  yearStart: number;
  yearEnd: number;
}

export interface WeightedSummary {
  observationCount: number;
  astCount: number;
  numeratorCount: number;
  /** Weighted % = sum(numerator) / sum(tested) * 100, or null when invalid/zero/mixed polarity. */
  weightedPct: number | null;
  /** Always null unless explicitly deduplicated per patient/isolate at source. */
  uniqueIsolates: null;
  /** Rows excluded from pooling due to null, zero, negative, non-finite, or mismatched counts. */
  nullOrInvalidRows: number;
  /** Rows with valid denominator < SMALL_SAMPLE_THRESHOLD (30). */
  smallSampleRows: number;
  /** True if rows from multiple different measure types were passed together (blocks pooling). */
  mixedMeasureTypesDetected: boolean;
}

export interface CategoryAggregate extends WeightedSummary {
  label: string;
}

export interface TrendSeriesPoint {
  year: number;
  /** Weighted %, or null when denominator is zero/missing/mixed (renders a clean line gap). */
  pct: number | null;
  astCount: number;
  numeratorCount: number;
  observationCount: number;
  smallSampleRows: number;
}

export interface TrendSeries {
  id: string;
  label: string;
  color: string;
  points: TrendSeriesPoint[];
}

export function calculateWeightedPercentage(
  numeratorSum: number | null,
  testedSum: number | null
): number | null {
  if (
    numeratorSum === null ||
    testedSum === null ||
    !Number.isFinite(numeratorSum) ||
    !Number.isFinite(testedSum) ||
    testedSum <= 0 ||
    numeratorSum < 0 ||
    numeratorSum > testedSum
  ) {
    return null;
  }
  return Number(((numeratorSum / testedSum) * 100).toFixed(1));
}

export function filterObservations(
  rows: SurveillanceRecord[],
  filters: DashboardFilters
): SurveillanceRecord[] {
  return rows.filter((row) => {
    // Strict polarity isolation — never mix measure types
    if (row.measureType !== filters.measureType) return false;
    if (filters.region && row.region !== filters.region) return false;
    if (filters.organism && row.organism !== filters.organism) return false;
    if (filters.antibiotic && row.antibiotic !== filters.antibiotic) {
      return false;
    }
    if (row.year < filters.yearStart || row.year > filters.yearEnd) {
      return false;
    }
    return true;
  });
}

export function computeWeightedSummary(
  rows: SurveillanceRecord[]
): WeightedSummary {
  const seenTypes = new Set<MeasureType>();
  let astCount = 0;
  let numeratorCount = 0;
  let nullOrInvalidRows = 0;
  let smallSampleRows = 0;

  for (const row of rows) {
    seenTypes.add(row.measureType);

    const t = row.testedCount;
    const n = row.numeratorCount;

    if (
      t === null ||
      n === null ||
      !Number.isFinite(t) ||
      !Number.isFinite(n) ||
      t <= 0 ||
      n < 0 ||
      n > t
    ) {
      nullOrInvalidRows += 1;
      continue;
    }

    if (t < SMALL_SAMPLE_THRESHOLD) {
      smallSampleRows += 1;
    }

    astCount += t;
    numeratorCount += n;
  }

  const mixedMeasureTypesDetected = seenTypes.size > 1;

  return {
    observationCount: rows.length,
    astCount: mixedMeasureTypesDetected ? 0 : astCount,
    numeratorCount: mixedMeasureTypesDetected ? 0 : numeratorCount,
    weightedPct: mixedMeasureTypesDetected
      ? null
      : calculateWeightedPercentage(numeratorCount, astCount),
    uniqueIsolates: null,
    nullOrInvalidRows,
    smallSampleRows,
    mixedMeasureTypesDetected,
  };
}

function aggregateByKey(
  rows: SurveillanceRecord[],
  getKey: (row: SurveillanceRecord) => string
): CategoryAggregate[] {
  const buckets = new Map<string, SurveillanceRecord[]>();

  for (const row of rows) {
    const key = getKey(row);
    const list = buckets.get(key);
    if (list) {
      list.push(row);
    } else {
      buckets.set(key, [row]);
    }
  }

  return Array.from(buckets.entries())
    .map(([label, list]) => ({
      label,
      ...computeWeightedSummary(list),
    }))
    .sort((a, b) => {
      if (a.weightedPct === null && b.weightedPct === null) {
        return a.label.localeCompare(b.label);
      }
      if (a.weightedPct === null) return 1;
      if (b.weightedPct === null) return -1;
      return b.weightedPct - a.weightedPct;
    });
}

export function aggregateByOrganism(
  rows: SurveillanceRecord[]
): CategoryAggregate[] {
  return aggregateByKey(rows, (row) => row.organism);
}

export function aggregateByAntibiotic(
  rows: SurveillanceRecord[]
): CategoryAggregate[] {
  return aggregateByKey(rows, (row) => row.antibiotic);
}

export function aggregateByRegion(
  rows: SurveillanceRecord[]
): CategoryAggregate[] {
  return aggregateByKey(rows, (row) => row.region);
}

function aggregateTrendByKey(
  rows: SurveillanceRecord[],
  measureType: MeasureType,
  getKey: (row: SurveillanceRecord) => string
): TrendSeries[] {
  const scopedRows = rows.filter((r) => r.measureType === measureType);
  if (scopedRows.length === 0) return [];

  const presentYears = scopedRows.map((r) => r.year);
  const minYear = Math.min(...presentYears);
  const maxYear = Math.max(...presentYears);

  // Contiguous years so missing years emit explicit null gaps
  const years: number[] = [];
  for (let y = minYear; y <= maxYear; y++) {
    years.push(y);
  }

  const palette = MEASURE_MODE_META[measureType].seriesColors;
  const fallbackColors = [
    ...palette,
    "#0F766E",
    "#047857",
    "#3F6212",
    "#1E40AF",
  ];
  const keys = Array.from(new Set(scopedRows.map(getKey))).sort();

  return keys.map((key, index) => {
    const points: TrendSeriesPoint[] = years.map((year) => {
      const subset = scopedRows.filter(
        (r) => getKey(r) === key && r.year === year
      );
      if (subset.length === 0) {
        return {
          year,
          pct: null,
          astCount: 0,
          numeratorCount: 0,
          observationCount: 0,
          smallSampleRows: 0,
        };
      }
      const summary = computeWeightedSummary(subset);
      return {
        year,
        pct: summary.weightedPct,
        astCount: summary.astCount,
        numeratorCount: summary.numeratorCount,
        observationCount: summary.observationCount,
        smallSampleRows: summary.smallSampleRows,
      };
    });

    return {
      id: key,
      label: key,
      color: fallbackColors[index % fallbackColors.length] ?? "#15803D",
      points,
    };
  });
}

export function aggregateTrendByOrganism(
  rows: SurveillanceRecord[],
  measureType: MeasureType = "resistant"
): TrendSeries[] {
  return aggregateTrendByKey(rows, measureType, (r) => r.organism);
}

export function aggregateTrendByAntibiotic(
  rows: SurveillanceRecord[],
  measureType: MeasureType = "resistant"
): TrendSeries[] {
  return aggregateTrendByKey(rows, measureType, (r) => r.antibiotic);
}

export type ObservationSortKey =
  | "id"
  | "year"
  | "region"
  | "organism"
  | "antibiotic"
  | "testedCount"
  | "numeratorCount"
  | "percentage";

export type SortDirection = "asc" | "desc";

/**
 * Deterministic, non-mutating sort keeping null/non-finite numeric values last
 * in BOTH ascending and descending orders (never coercing null to 0).
 */
export function sortObservations(
  rows: SurveillanceRecord[],
  sortKey: ObservationSortKey,
  direction: SortDirection
): SurveillanceRecord[] {
  const dir = direction === "asc" ? 1 : -1;

  return [...rows].sort((a, b) => {
    const valA = a[sortKey];
    const valB = b[sortKey];

    const aMissing =
      valA === null ||
      valA === undefined ||
      (typeof valA === "number" && !Number.isFinite(valA));
    const bMissing =
      valB === null ||
      valB === undefined ||
      (typeof valB === "number" && !Number.isFinite(valB));

    if (aMissing && bMissing) return a.id.localeCompare(b.id);
    if (aMissing) return 1;
    if (bMissing) return -1;

    if (typeof valA === "number" && typeof valB === "number") {
      if (valA !== valB) return (valA - valB) * dir;
      return a.id.localeCompare(b.id);
    }

    const cmp = String(valA).localeCompare(String(valB));
    if (cmp !== 0) return cmp * dir;
    return a.id.localeCompare(b.id);
  });
}

export interface PaginatedResult<T> {
  items: T[];
  page: number;
  pageSize: number;
  totalItems: number;
  totalPages: number;
  startIndex: number;
  endIndex: number;
}

export function paginateItems<T>(
  rows: T[],
  requestedPage: number,
  pageSize: number
): PaginatedResult<T> {
  const safePageSize = Math.max(1, Math.floor(pageSize));
  const totalItems = rows.length;
  const totalPages = Math.max(1, Math.ceil(totalItems / safePageSize));
  const page = Math.min(Math.max(1, Math.floor(requestedPage)), totalPages);

  if (totalItems === 0) {
    return {
      items: [],
      page: 1,
      pageSize: safePageSize,
      totalItems: 0,
      totalPages: 1,
      startIndex: 0,
      endIndex: 0,
    };
  }

  const startOffset = (page - 1) * safePageSize;
  const items = rows.slice(startOffset, startOffset + safePageSize);
  return {
    items,
    page,
    pageSize: safePageSize,
    totalItems,
    totalPages,
    startIndex: startOffset + 1,
    endIndex: startOffset + items.length,
  };
}

/**
 * Ensures legend hidden state never leaves a single filtered series invisible.
 */
export function resolveHiddenSeriesIds(
  seriesIds: string[],
  requestedHiddenIds: string[]
): string[] {
  if (seriesIds.length <= 1) return [];
  const valid = requestedHiddenIds.filter((id) => seriesIds.includes(id));
  if (valid.length >= seriesIds.length) return [];
  return valid;
}

export function countByMeasureType(
  rows: SurveillanceRecord[]
): Record<MeasureType, number> {
  const counts: Record<MeasureType, number> = {
    resistant: 0,
    susceptible: 0,
    intermediate: 0,
    non_susceptible: 0,
  };
  for (const row of rows) {
    counts[row.measureType] += 1;
  }
  return counts;
}

export interface FilterOptionCounts {
  regions: Record<string, number>;
  organisms: Record<string, number>;
  antibiotics: Record<string, number>;
  years: Record<number, number>;
}

/**
 * Computes per-option record counts within the currently selected measurement
 * mode so researchers can spot empty strata before clicking.
 */
export function getFilterOptionCounts(
  rows: SurveillanceRecord[],
  measureType: MeasureType
): FilterOptionCounts {
  const counts: FilterOptionCounts = {
    regions: {},
    organisms: {},
    antibiotics: {},
    years: {},
  };

  for (const row of rows) {
    if (row.measureType !== measureType) continue;
    counts.regions[row.region] = (counts.regions[row.region] ?? 0) + 1;
    counts.organisms[row.organism] = (counts.organisms[row.organism] ?? 0) + 1;
    counts.antibiotics[row.antibiotic] =
      (counts.antibiotics[row.antibiotic] ?? 0) + 1;
    counts.years[row.year] = (counts.years[row.year] ?? 0) + 1;
  }

  return counts;
}

export function resetDashboardFilters(
  minYear: number,
  maxYear: number,
  measureType: MeasureType = "resistant"
): DashboardFilters {
  return {
    measureType,
    region: "",
    organism: "",
    antibiotic: "",
    yearStart: minYear,
    yearEnd: maxYear,
  };
}
