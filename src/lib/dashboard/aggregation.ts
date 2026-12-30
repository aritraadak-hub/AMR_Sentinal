/**
 * Pure scientific aggregation helpers for AMR Sentinel dashboard summaries.
 *
 * Scientific integrity rules:
 * - Weighted resistance percentage = sum(resistantCount) / sum(testedCount) * 100.
 * - Never substitute unweighted means of row percentages.
 * - Zero denominators ALWAYS return `null` (displayed as "—"), NEVER 0%.
 * - Clearly separates:
 *     1. observationCount: number of aggregate surveillance rows
 *     2. astCount: total antibiotic susceptibility tests (sum of denominators)
 *     3. uniqueIsolates: `null` (not deduplicated across drug panels)
 */

export interface SurveillanceRecord {
  id: string;
  year: number;
  region: string;
  organism: string;
  antibiotic: string;
  measureType: "resistant";
  testedCount: number;
  resistantCount: number;
  resistancePct: number | null;
}

export interface DashboardFilters {
  region: string;
  organism: string;
  antibiotic: string;
  yearStart: number;
  yearEnd: number;
}

export interface WeightedSummary {
  observationCount: number;
  astCount: number;
  resistantCount: number;
  /** Weighted % resistant = sum(resistant) / sum(tested) * 100, or null when astCount <= 0. */
  weightedPct: number | null;
  /** Always null unless explicitly deduplicated per patient/isolate at source. */
  uniqueIsolates: null;
  /** Count of rows contributing a zero denominator (excluded from % numerator/denominator). */
  zeroDenominatorRows: number;
}

export interface CategoryAggregate extends WeightedSummary {
  label: string;
}

export interface TrendSeriesPoint {
  year: number;
  /** Weighted % resistant, or null when denominator is zero (renders a clean line gap). */
  pct: number | null;
  astCount: number;
  resistantCount: number;
  observationCount: number;
}

export interface TrendSeries {
  id: string;
  label: string;
  color: string;
  points: TrendSeriesPoint[];
}

export const SERIES_COLORS = [
  "#14532D",
  "#15803D",
  "#16A34A",
  "#0F766E",
] as const;

export function calculateWeightedPercentage(
  resistantSum: number,
  testedSum: number
): number | null {
  if (
    !Number.isFinite(resistantSum) ||
    !Number.isFinite(testedSum) ||
    testedSum <= 0 ||
    resistantSum < 0 ||
    resistantSum > testedSum
  ) {
    return null;
  }
  return Number(((resistantSum / testedSum) * 100).toFixed(1));
}

export function filterObservations(
  rows: SurveillanceRecord[],
  filters: DashboardFilters
): SurveillanceRecord[] {
  return rows.filter((row) => {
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
  let astCount = 0;
  let resistantCount = 0;
  let zeroDenominatorRows = 0;

  for (const row of rows) {
    if (row.testedCount <= 0) {
      zeroDenominatorRows += 1;
      continue;
    }
    if (row.resistantCount < 0 || row.resistantCount > row.testedCount) {
      zeroDenominatorRows += 1;
      continue;
    }
    astCount += row.testedCount;
    resistantCount += row.resistantCount;
  }

  return {
    observationCount: rows.length,
    astCount,
    resistantCount,
    weightedPct: calculateWeightedPercentage(resistantCount, astCount),
    uniqueIsolates: null,
    zeroDenominatorRows,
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
      // Null weighted percentages (zero denominators) sort cleanly to the bottom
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

export function aggregateTrendByOrganism(
  rows: SurveillanceRecord[]
): TrendSeries[] {
  if (rows.length === 0) return [];

  const presentYears = rows.map((r) => r.year);
  const minYear = Math.min(...presentYears);
  const maxYear = Math.max(...presentYears);

  // Include every contiguous integer year so missing years emit explicit null gaps
  // and trend lines NEVER bridge across missing years.
  const years: number[] = [];
  for (let y = minYear; y <= maxYear; y++) {
    years.push(y);
  }

  const organisms = Array.from(new Set(rows.map((r) => r.organism))).sort();

  return organisms.map((org, index) => {
    const points: TrendSeriesPoint[] = years.map((year) => {
      const subset = rows.filter((r) => r.organism === org && r.year === year);
      if (subset.length === 0) {
        return {
          year,
          pct: null,
          astCount: 0,
          resistantCount: 0,
          observationCount: 0,
        };
      }
      const summary = computeWeightedSummary(subset);
      return {
        year,
        pct: summary.weightedPct,
        astCount: summary.astCount,
        resistantCount: summary.resistantCount,
        observationCount: summary.observationCount,
      };
    });

    return {
      id: org,
      label: org,
      color: SERIES_COLORS[index % SERIES_COLORS.length] ?? "#15803D",
      points,
    };
  });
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
  // Never hide every series implicitly via stale filter selection
  if (valid.length >= seriesIds.length) return [];
  return valid;
}

export function resetDashboardFilters(
  minYear: number,
  maxYear: number
): DashboardFilters {
  return {
    region: "",
    organism: "",
    antibiotic: "",
    yearStart: minYear,
    yearEnd: maxYear,
  };
}
