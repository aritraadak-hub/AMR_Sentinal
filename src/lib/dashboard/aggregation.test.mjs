import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  aggregateByAntibiotic,
  aggregateByOrganism,
  aggregateByRegion,
  aggregateTrendByOrganism,
  calculateWeightedPercentage,
  computeWeightedSummary,
  countByMeasureType,
  filterObservations,
  getFilterOptionCounts,
  resetDashboardFilters,
  resolveHiddenSeriesIds,
} from "./aggregation.ts";

const SAMPLE_ROWS = [
  {
    id: "R-1",
    year: 2022,
    region: "Region A",
    organism: "Org Alpha",
    antibiotic: "Agent 1",
    measureType: "resistant",
    testedCount: 10,
    numeratorCount: 8, // 80%
    percentage: 80.0,
  },
  {
    id: "R-2",
    year: 2022,
    region: "Region A",
    organism: "Org Alpha",
    antibiotic: "Agent 2",
    measureType: "resistant",
    testedCount: 990,
    numeratorCount: 99, // 10%
    percentage: 10.0,
  },
  {
    id: "R-3",
    year: 2023,
    region: "Region B",
    organism: "Org Alpha",
    antibiotic: "Agent 1",
    measureType: "resistant",
    testedCount: 0, // Zero denominator
    numeratorCount: 0,
    percentage: null,
  },
  {
    id: "S-1",
    year: 2022,
    region: "Region A",
    organism: "Org Alpha",
    antibiotic: "Agent 1",
    measureType: "susceptible",
    testedCount: 100,
    numeratorCount: 72, // Independent of R (never 100 - R)
    percentage: 72.0,
  },
  {
    id: "I-1",
    year: 2023,
    region: "Region B",
    organism: "Org Beta",
    antibiotic: "Agent 1",
    measureType: "intermediate",
    testedCount: 24, // Small sample n < 30
    numeratorCount: 6,
    percentage: 25.0,
  },
  {
    id: "NS-1",
    year: 2024,
    region: "Region A",
    organism: "Org Alpha",
    antibiotic: "Agent 2",
    measureType: "non_susceptible",
    testedCount: null, // Null denominator
    numeratorCount: null,
    percentage: null,
  },
  {
    id: "R-4",
    year: 2024,
    region: "Region A",
    organism: "Org Alpha",
    antibiotic: "Agent 2",
    measureType: "resistant",
    testedCount: 100,
    numeratorCount: 40, // 40%
    percentage: 40.0,
  },
];

describe("Phase 5.4 Multi-Mode Scientific Dashboard Aggregation", () => {
  it("computes true weighted percentage sum(numerator)/sum(tested)*100 rather than unweighted mean", () => {
    const rRows = filterObservations(SAMPLE_ROWS, {
      measureType: "resistant",
      region: "Region A",
      organism: "Org Alpha",
      antibiotic: "",
      yearStart: 2022,
      yearEnd: 2022,
    });
    const summary = computeWeightedSummary(rRows);
    assert.equal(summary.observationCount, 2);
    assert.equal(summary.astCount, 1000);
    assert.equal(summary.numeratorCount, 107);
    assert.equal(summary.weightedPct, 10.7);
    assert.equal(summary.uniqueIsolates, null);
    assert.equal(summary.mixedMeasureTypesDetected, false);
  });

  it("blocks cross-polarity pooling and never mixes R, S, I, and NS", () => {
    const mixed = computeWeightedSummary(SAMPLE_ROWS);
    assert.equal(mixed.mixedMeasureTypesDetected, true);
    assert.equal(mixed.weightedPct, null);
    assert.equal(mixed.astCount, 0);
    assert.equal(mixed.numeratorCount, 0);

    const counts = countByMeasureType(SAMPLE_ROWS);
    assert.deepEqual(counts, {
      resistant: 4,
      susceptible: 1,
      intermediate: 1,
      non_susceptible: 1,
    });

    const sOnly = filterObservations(SAMPLE_ROWS, resetDashboardFilters(2020, 2024, "susceptible"));
    assert.equal(sOnly.length, 1);
    assert.equal(computeWeightedSummary(sOnly).weightedPct, 72.0);
  });

  it("handles empty datasets cleanly with null weightedPct", () => {
    const summary = computeWeightedSummary([]);
    assert.equal(summary.observationCount, 0);
    assert.equal(summary.astCount, 0);
    assert.equal(summary.weightedPct, null);
    assert.deepEqual(aggregateByOrganism([]), []);
    assert.deepEqual(aggregateByAntibiotic([]), []);
    assert.deepEqual(aggregateByRegion([]), []);
    assert.deepEqual(aggregateTrendByOrganism([], "non_susceptible"), []);
  });

  it("handles null/zero/invalid denominators and tracks small-sample rows (n < 30)", () => {
    assert.equal(calculateWeightedPercentage(0, 0), null);
    assert.equal(calculateWeightedPercentage(5, 0), null);
    assert.equal(calculateWeightedPercentage(null, 50), null);
    assert.equal(calculateWeightedPercentage(12, 10), null);
    assert.equal(calculateWeightedPercentage(-1, 10), null);
    assert.equal(calculateWeightedPercentage(0, 50), 0.0);

    const nsOnly = filterObservations(SAMPLE_ROWS, resetDashboardFilters(2020, 2024, "non_susceptible"));
    const nsSummary = computeWeightedSummary(nsOnly);
    assert.equal(nsSummary.weightedPct, null);
    assert.equal(nsSummary.nullOrInvalidRows, 1);

    const iOnly = filterObservations(SAMPLE_ROWS, resetDashboardFilters(2020, 2024, "intermediate"));
    const iSummary = computeWeightedSummary(iOnly);
    assert.equal(iSummary.smallSampleRows, 1);
    assert.equal(iSummary.weightedPct, 25.0);
  });

  it("emits explicit null gaps across missing years and handles single-year trends", () => {
    const gappedRows = [
      { ...SAMPLE_ROWS[0], id: "G-1", year: 2020, organism: "Org Gap", testedCount: 100, numeratorCount: 20 },
      { ...SAMPLE_ROWS[0], id: "G-2", year: 2023, organism: "Org Gap", testedCount: 100, numeratorCount: 50 },
    ];
    const gappedTrend = aggregateTrendByOrganism(gappedRows, "resistant");
    assert.deepEqual(
      gappedTrend[0].points.map((p) => ({ year: p.year, pct: p.pct })),
      [
        { year: 2020, pct: 20.0 },
        { year: 2021, pct: null },
        { year: 2022, pct: null },
        { year: 2023, pct: 50.0 },
      ]
    );

    const single = aggregateTrendByOrganism([SAMPLE_ROWS[6]], "resistant");
    assert.equal(single.length, 1);
    assert.equal(single[0].points.length, 1);
    assert.equal(single[0].points[0].year, 2024);
    assert.equal(single[0].points[0].pct, 40.0);
  });

  it("resets filters preserving mode and prevents stale hidden legend series", () => {
    const reset = resetDashboardFilters(2020, 2024, "susceptible");
    assert.deepEqual(reset, {
      measureType: "susceptible",
      region: "",
      organism: "",
      antibiotic: "",
      yearStart: 2020,
      yearEnd: 2024,
    });
    assert.deepEqual(resolveHiddenSeriesIds(["Org Alpha"], ["Org Alpha"]), []);
    assert.deepEqual(
      resolveHiddenSeriesIds(["Org Alpha", "Org Beta"], ["Org Alpha", "Org Beta"]),
      []
    );
    assert.deepEqual(
      resolveHiddenSeriesIds(["Org Alpha", "Org Beta"], ["Org Alpha", "Stale"]),
      ["Org Alpha"]
    );
  });

  it("computes mode-scoped option counts strictly isolated by measurement type", () => {
    const rCounts = getFilterOptionCounts(SAMPLE_ROWS, "resistant");
    assert.equal(rCounts.regions["Region A"], 3);
    assert.equal(rCounts.regions["Region B"], 1);
    assert.equal(rCounts.organisms["Org Alpha"], 4);
    assert.equal(rCounts.organisms["Org Beta"], undefined);
    assert.equal(rCounts.years[2022], 2);

    const iCounts = getFilterOptionCounts(SAMPLE_ROWS, "intermediate");
    assert.equal(iCounts.regions["Region B"], 1);
    assert.equal(iCounts.regions["Region A"], undefined);
    assert.equal(iCounts.organisms["Org Beta"], 1);
    assert.equal(iCounts.years[2023], 1);
  });
});
