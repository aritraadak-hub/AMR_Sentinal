/**
 * Synthetic demonstration dataset for Phase 5.1 Scientific Dashboard Foundation.
 *
 * IMPORTANT:
 * - ALL labels, counts, and percentages below are SYNTHETIC PLACEHOLDERS
 *   created strictly to demonstrate dashboard layout, filtering, and charts.
 * - These values are NOT real scientific findings and must NOT be cited.
 * - Zero connection to Supabase; all 164 verified 2023 pilot observations
 *   remain staged, pending, and unpublished in the live database.
 */

export interface DemoObservation {
  id: string;
  year: number;
  region: string;
  organism: string;
  antibiotic: string;
  measureType: "resistant";
  testedCount: number;
  resistantCount: number;
  resistancePct: number;
}

export const DEMO_YEARS = [2020, 2021, 2022, 2023, 2024] as const;

export const DEMO_REGIONS = [
  "Demo Region North",
  "Demo Region South",
  "Demo Region West",
  "Demo Region East",
] as const;

export const DEMO_ORGANISMS = [
  "Demo Organism Alpha",
  "Demo Organism Beta",
  "Demo Organism Gamma",
  "Demo Organism Delta",
] as const;

export const DEMO_ANTIBIOTICS = [
  "Demo Agent 1",
  "Demo Agent 2",
  "Demo Agent 3",
  "Demo Agent 4",
  "Demo Agent 5",
] as const;

// Deterministic baseline values for synthetic visual demonstration only
const ORG_BASE: Record<string, number> = {
  "Demo Organism Alpha": 44,
  "Demo Organism Beta": 32,
  "Demo Organism Gamma": 24,
  "Demo Organism Delta": 16,
};

const ABX_OFFSET: Record<string, number> = {
  "Demo Agent 1": 10,
  "Demo Agent 2": 4,
  "Demo Agent 3": -2,
  "Demo Agent 4": -6,
  "Demo Agent 5": -10,
};

const REGION_OFFSET: Record<string, number> = {
  "Demo Region North": 5,
  "Demo Region South": -4,
  "Demo Region West": 2,
  "Demo Region East": -1,
};

const YEAR_TREND: Record<string, Record<number, number>> = {
  "Demo Organism Alpha": { 2020: -5, 2021: -2, 2022: 1, 2023: 4, 2024: 7 },
  "Demo Organism Beta": { 2020: -3, 2021: -1, 2022: 0, 2023: 2, 2024: 4 },
  "Demo Organism Gamma": { 2020: 2, 2021: 1, 2022: 0, 2023: -1, 2024: -2 },
  "Demo Organism Delta": { 2020: -1, 2021: 0, 2022: 2, 2023: 1, 2024: 3 },
};

function clampPct(value: number): number {
  return Math.max(4, Math.min(92, value));
}

function buildDemoObservations(): DemoObservation[] {
  const rows: DemoObservation[] = [];
  let seq = 1;

  for (const year of DEMO_YEARS) {
    for (let rIdx = 0; rIdx < DEMO_REGIONS.length; rIdx++) {
      const region = DEMO_REGIONS[rIdx] as string;
      for (let oIdx = 0; oIdx < DEMO_ORGANISMS.length; oIdx++) {
        const organism = DEMO_ORGANISMS[oIdx] as string;
        for (let aIdx = 0; aIdx < DEMO_ANTIBIOTICS.length; aIdx++) {
          const antibiotic = DEMO_ANTIBIOTICS[aIdx] as string;
          const wave = ((rIdx * 3 + oIdx * 5 + aIdx * 2 + year) % 7) - 3;
          const rawPct =
            (ORG_BASE[organism] ?? 25) +
            (ABX_OFFSET[antibiotic] ?? 0) +
            (REGION_OFFSET[region] ?? 0) +
            (YEAR_TREND[organism]?.[year] ?? 0) +
            wave * 0.8;
          const testedCount = 120 + ((rIdx * 29 + oIdx * 17 + aIdx * 13 + (year - 2020) * 11) % 140);
          const resistantCount = Math.round((clampPct(rawPct) / 100) * testedCount);
          const resistancePct = Number(((resistantCount / testedCount) * 100).toFixed(1));

          rows.push({
            id: `DEMO-${String(seq).padStart(4, "0")}`,
            year,
            region,
            organism,
            antibiotic,
            measureType: "resistant",
            testedCount,
            resistantCount,
            resistancePct,
          });
          seq += 1;
        }
      }
    }
  }

  return rows;
}

export const DEMO_OBSERVATIONS: DemoObservation[] = buildDemoObservations();

export interface DashboardFilters {
  region: string;
  organism: string;
  antibiotic: string;
  yearStart: number;
  yearEnd: number;
}

export interface CategoryAggregate {
  label: string;
  meanPct: number;
  testedTotal: number;
  resistantTotal: number;
  observationCount: number;
}

export interface TrendSeriesPoint {
  year: number;
  pct: number;
  testedTotal: number;
}

export interface TrendSeries {
  id: string;
  label: string;
  color: string;
  points: TrendSeriesPoint[];
}

const SERIES_COLORS = ["#14532D", "#15803D", "#16A34A", "#0F766E"];

export function filterDemoObservations(
  rows: DemoObservation[],
  filters: DashboardFilters
): DemoObservation[] {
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

function aggregateByKey(
  rows: DemoObservation[],
  getKey: (row: DemoObservation) => string
): CategoryAggregate[] {
  const map = new Map<
    string,
    { tested: number; resistant: number; count: number }
  >();

  for (const row of rows) {
    const key = getKey(row);
    const entry = map.get(key) ?? { tested: 0, resistant: 0, count: 0 };
    entry.tested += row.testedCount;
    entry.resistant += row.resistantCount;
    entry.count += 1;
    map.set(key, entry);
  }

  return Array.from(map.entries())
    .map(([label, stats]) => ({
      label,
      testedTotal: stats.tested,
      resistantTotal: stats.resistant,
      observationCount: stats.count,
      meanPct:
        stats.tested > 0
          ? Number(((stats.resistant / stats.tested) * 100).toFixed(1))
          : 0,
    }))
    .sort((a, b) => b.meanPct - a.meanPct);
}

export function aggregateByOrganism(
  rows: DemoObservation[]
): CategoryAggregate[] {
  return aggregateByKey(rows, (row) => row.organism);
}

export function aggregateByAntibiotic(
  rows: DemoObservation[]
): CategoryAggregate[] {
  return aggregateByKey(rows, (row) => row.antibiotic);
}

export function aggregateByRegion(
  rows: DemoObservation[]
): CategoryAggregate[] {
  return aggregateByKey(rows, (row) => row.region);
}

export function aggregateTrendByOrganism(
  rows: DemoObservation[]
): TrendSeries[] {
  const years = Array.from(new Set(rows.map((r) => r.year))).sort(
    (a, b) => a - b
  );
  const organisms = Array.from(new Set(rows.map((r) => r.organism))).sort();

  return organisms.map((org, index) => {
    const points: TrendSeriesPoint[] = [];

    for (const year of years) {
      const subset = rows.filter((r) => r.organism === org && r.year === year);
      if (subset.length === 0) continue;
      const tested = subset.reduce((sum, r) => sum + r.testedCount, 0);
      const resistant = subset.reduce((sum, r) => sum + r.resistantCount, 0);
      if (tested === 0) continue;
      points.push({
        year,
        testedTotal: tested,
        pct: Number(((resistant / tested) * 100).toFixed(1)),
      });
    }

    return {
      id: org,
      label: org,
      color: SERIES_COLORS[index % SERIES_COLORS.length] as string,
      points,
    };
  });
}
