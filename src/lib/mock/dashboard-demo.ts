/**
 * Synthetic demonstration dataset for Phase 5.1–5.2 Scientific Dashboard.
 *
 * IMPORTANT:
 * - ALL labels, counts, and percentages below are SYNTHETIC PLACEHOLDERS
 *   created strictly to demonstrate dashboard layout, filtering, and charts.
 * - These values are NOT real scientific findings and must NOT be cited.
 * - Zero connection to Supabase; all 164 verified 2023 pilot observations
 *   remain staged, pending, and unpublished in the live database.
 * - `testedCount` represents synthetic antibiotic susceptibility tests (ASTs),
 *   NOT deduplicated unique isolates.
 */

import {
  calculateWeightedPercentage,
  type SurveillanceRecord,
} from "@/lib/dashboard/aggregation";

export {
  aggregateByAntibiotic,
  aggregateByOrganism,
  aggregateByRegion,
  aggregateTrendByOrganism,
  calculateWeightedPercentage,
  computeWeightedSummary,
  filterObservations as filterDemoObservations,
  resetDashboardFilters,
  resolveHiddenSeriesIds,
  type CategoryAggregate,
  type DashboardFilters,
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

function buildDemoObservations(): SurveillanceRecord[] {
  const rows: SurveillanceRecord[] = [];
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
          const testedCount =
            120 +
            ((rIdx * 29 + oIdx * 17 + aIdx * 13 + (year - 2020) * 11) % 140);
          const resistantCount = Math.round(
            (clampPct(rawPct) / 100) * testedCount
          );

          rows.push({
            id: `DEMO-${String(seq).padStart(4, "0")}`,
            year,
            region,
            organism,
            antibiotic,
            measureType: "resistant",
            testedCount,
            resistantCount,
            resistancePct: calculateWeightedPercentage(
              resistantCount,
              testedCount
            ),
          });
          seq += 1;
        }
      }
    }
  }

  return rows;
}

export const DEMO_OBSERVATIONS: SurveillanceRecord[] = buildDemoObservations();
