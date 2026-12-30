/**
 * Synthetic demonstration dataset for Phase 5.4 Multi-Mode Scientific Dashboard.
 *
 * IMPORTANT:
 * - ALL labels, counts, and percentages below are SYNTHETIC PLACEHOLDERS
 *   created strictly to demonstrate isolated R, S, I, and NS modes.
 * - Susceptible (S) values are independently generated — NEVER `100 - R`.
 * - Non-susceptible (NS) is intentionally empty (0 rows) to demonstrate
 *   graceful empty-measurement-mode handling in the browser.
 * - Zero connection to Supabase; all 164 verified 2023 pilot observations
 *   remain staged, pending, and unpublished in the live database.
 */

import {
  calculateWeightedPercentage,
  type SurveillanceRecord,
} from "@/lib/dashboard/aggregation";

export {
  ALL_MEASURE_TYPES,
  MEASURE_MODE_META,
  SMALL_SAMPLE_THRESHOLD,
  aggregateByAntibiotic,
  aggregateByOrganism,
  aggregateByRegion,
  aggregateTrendByOrganism,
  calculateWeightedPercentage,
  computeWeightedSummary,
  countByMeasureType,
  filterObservations as filterDemoObservations,
  getFilterOptionCounts,
  resetDashboardFilters,
  resolveHiddenSeriesIds,
  type CategoryAggregate,
  type DashboardFilters,
  type FilterOptionCounts,
  type MeasureModeMeta,
  type MeasureType,
  type SurveillanceRecord as DemoObservation,
  type TrendSeries,
  type TrendSeriesPoint,
  type WeightedSummary,
} from "@/lib/dashboard/aggregation";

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

const R_ORG_BASE: Record<string, number> = {
  "Demo Organism Alpha": 44,
  "Demo Organism Beta": 32,
  "Demo Organism Gamma": 24,
  "Demo Organism Delta": 16,
};

const S_ORG_BASE: Record<string, number> = {
  "Demo Organism Alpha": 52,
  "Demo Organism Beta": 68,
  "Demo Organism Gamma": 74,
  "Demo Organism Delta": 81,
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

function clampPct(value: number): number {
  return Math.max(4, Math.min(94, value));
}

function buildDemoObservations(): SurveillanceRecord[] {
  const rows: SurveillanceRecord[] = [];
  let seq = 1;

  // 1. Synthetic Resistant (R) series — 400 rows (2020-2024)
  for (const year of DEMO_YEARS) {
    for (let rIdx = 0; rIdx < DEMO_REGIONS.length; rIdx++) {
      const region = DEMO_REGIONS[rIdx] as string;
      for (let oIdx = 0; oIdx < DEMO_ORGANISMS.length; oIdx++) {
        const organism = DEMO_ORGANISMS[oIdx] as string;
        for (let aIdx = 0; aIdx < DEMO_ANTIBIOTICS.length; aIdx++) {
          const antibiotic = DEMO_ANTIBIOTICS[aIdx] as string;
          const wave = ((rIdx * 3 + oIdx * 5 + aIdx * 2 + year) % 7) - 3;
          const trendShift = (year - 2022) * (oIdx === 0 ? 3 : oIdx === 1 ? 1.5 : -1);
          const rawPct =
            (R_ORG_BASE[organism] ?? 25) +
            (ABX_OFFSET[antibiotic] ?? 0) +
            (REGION_OFFSET[region] ?? 0) +
            trendShift +
            wave * 0.8;
          const testedCount =
            120 +
            ((rIdx * 29 + oIdx * 17 + aIdx * 13 + (year - 2020) * 11) % 140);
          const numeratorCount = Math.round(
            (clampPct(rawPct) / 100) * testedCount
          );

          rows.push({
            id: `DEMO-R-${String(seq++).padStart(4, "0")}`,
            year,
            region,
            organism,
            antibiotic,
            measureType: "resistant",
            testedCount,
            numeratorCount,
            percentage: calculateWeightedPercentage(numeratorCount, testedCount),
          });
        }
      }
    }
  }

  // 2. Synthetic Susceptible (S) series — INDEPENDENT values (NEVER 100 - R)
  //    Deliberately includes:
  //    - Missing year 2022 for Demo Organism Gamma (tests broken trend-line gap)
  //    - Small sample sizes (n < 30) on Demo Agent 5 in 2024
  //    - Null denominator row on Demo Organism Delta / Demo Agent 5 / 2020
  for (const year of DEMO_YEARS) {
    for (let rIdx = 0; rIdx < DEMO_REGIONS.length; rIdx++) {
      const region = DEMO_REGIONS[rIdx] as string;
      for (let oIdx = 0; oIdx < DEMO_ORGANISMS.length; oIdx++) {
        const organism = DEMO_ORGANISMS[oIdx] as string;
        if (organism === "Demo Organism Gamma" && year === 2022) {
          continue; // Intentional missing-year gap
        }
        for (let aIdx = 0; aIdx < 4; aIdx++) {
          const antibiotic = DEMO_ANTIBIOTICS[aIdx] as string;
          const isNullDemo =
            organism === "Demo Organism Delta" &&
            year === 2020 &&
            aIdx === 3 &&
            rIdx === 0;
          const isSmallDemo = year === 2024 && aIdx === 3 && rIdx === 0;

          if (isNullDemo) {
            rows.push({
              id: `DEMO-S-${String(seq++).padStart(4, "0")}`,
              year,
              region,
              organism,
              antibiotic,
              measureType: "susceptible",
              testedCount: null,
              numeratorCount: null,
              percentage: null,
            });
            continue;
          }

          const wave = ((rIdx * 7 + oIdx * 3 + aIdx * 4 + year) % 9) - 4;
          const rawPct =
            (S_ORG_BASE[organism] ?? 65) -
            (ABX_OFFSET[antibiotic] ?? 0) * 0.6 +
            (REGION_OFFSET[region] ?? 0) * -0.5 +
            wave * 0.7;
          const testedCount = isSmallDemo
            ? 18
            : 140 + ((rIdx * 19 + oIdx * 23 + aIdx * 11 + year * 7) % 110);
          const numeratorCount = Math.round(
            (clampPct(rawPct) / 100) * testedCount
          );

          rows.push({
            id: `DEMO-S-${String(seq++).padStart(4, "0")}`,
            year,
            region,
            organism,
            antibiotic,
            measureType: "susceptible",
            testedCount,
            numeratorCount,
            percentage: calculateWeightedPercentage(numeratorCount, testedCount),
          });
        }
      }
    }
  }

  // 3. Synthetic Intermediate (I) series — independent sparse fixture with small-n flags
  const iEntries = [
    { year: 2021, region: "Demo Region North", organism: "Demo Organism Alpha", antibiotic: "Demo Agent 2", t: 95, n: 8 },
    { year: 2022, region: "Demo Region North", organism: "Demo Organism Alpha", antibiotic: "Demo Agent 2", t: 110, n: 12 },
    { year: 2023, region: "Demo Region North", organism: "Demo Organism Alpha", antibiotic: "Demo Agent 2", t: 24, n: 4 },
    { year: 2021, region: "Demo Region South", organism: "Demo Organism Beta", antibiotic: "Demo Agent 3", t: 88, n: 6 },
    { year: 2023, region: "Demo Region South", organism: "Demo Organism Beta", antibiotic: "Demo Agent 3", t: 22, n: 3 },
    { year: 2022, region: "Demo Region West", organism: "Demo Organism Alpha", antibiotic: "Demo Agent 2", t: 0, n: 0 },
  ];

  for (const item of iEntries) {
    rows.push({
      id: `DEMO-I-${String(seq++).padStart(4, "0")}`,
      year: item.year,
      region: item.region,
      organism: item.organism,
      antibiotic: item.antibiotic,
      measureType: "intermediate",
      testedCount: item.t,
      numeratorCount: item.n,
      percentage: calculateWeightedPercentage(item.n, item.t),
    });
  }

  // 4. Non-susceptible (NS) intentionally has 0 synthetic rows to verify graceful empty mode.
  return rows;
}

export const DEMO_OBSERVATIONS: SurveillanceRecord[] = buildDemoObservations();
