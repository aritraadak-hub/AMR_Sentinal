import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  aggregateByAntibiotic,
  aggregateByOrganism,
  aggregateByRegion,
  aggregateTrendByOrganism,
  calculateWeightedPercentage,
  computeWeightedSummary,
  filterObservations,
  resetDashboardFilters,
  resolveHiddenSeriesIds,
} from "./aggregation.ts";

const SAMPLE_ROWS = [
  {
    id: "S-1",
    year: 2022,
    region: "Region A",
    organism: "Org Alpha",
    antibiotic: "Agent 1",
    measureType: "resistant",
    testedCount: 10,
    resistantCount: 8, // 80%
    resistancePct: 80.0,
  },
  {
    id: "S-2",
    year: 2022,
    region: "Region A",
    organism: "Org Alpha",
    antibiotic: "Agent 2",
    measureType: "resistant",
    testedCount: 990,
    resistantCount: 99, // 10%
    resistancePct: 10.0,
  },
  {
    id: "S-3",
    year: 2023,
    region: "Region B",
    organism: "Org Alpha",
    antibiotic: "Agent 1",
    measureType: "resistant",
    testedCount: 0, // Zero denominator
    resistantCount: 0,
    resistancePct: null,
  },
  {
    id: "S-4",
    year: 2023,
    region: "Region B",
    organism: "Org Beta",
    antibiotic: "Agent 1",
    measureType: "resistant",
    testedCount: 200,
    resistantCount: 50, // 25%
    resistancePct: 25.0,
  },
  {
    id: "S-5",
    year: 2024,
    region: "Region A",
    organism: "Org Alpha",
    antibiotic: "Agent 2",
    measureType: "resistant",
    testedCount: 100,
    resistantCount: 40, // 40%
    resistancePct: 40.0,
  },
];

describe("Phase 5.2 Scientific Dashboard Aggregation", () => {
  it("computes true weighted percentage sum(R)/sum(tested)*100 rather than unweighted mean", () => {
    const rows = SAMPLE_ROWS.slice(0, 2); // 8/10 (80%) + 99/990 (10%) -> unweighted = 45%, weighted = 107/1000 = 10.7%
    const summary = computeWeightedSummary(rows);
    assert.equal(summary.observationCount, 2);
    assert.equal(summary.astCount, 1000);
    assert.equal(summary.resistantCount, 107);
    assert.equal(summary.weightedPct, 10.7);
    assert.equal(summary.uniqueIsolates, null);
    assert.equal(summary.zeroDenominatorRows, 0);
  });

  it("handles empty datasets cleanly with null weightedPct", () => {
    const summary = computeWeightedSummary([]);
    assert.equal(summary.observationCount, 0);
    assert.equal(summary.astCount, 0);
    assert.equal(summary.resistantCount, 0);
    assert.equal(summary.weightedPct, null);
    assert.equal(summary.uniqueIsolates, null);
    assert.deepEqual(aggregateByOrganism([]), []);
    assert.deepEqual(aggregateByAntibiotic([]), []);
    assert.deepEqual(aggregateByRegion([]), []);
    assert.deepEqual(aggregateTrendByOrganism([]), []);
  });

  it("handles zero denominators and invalid counts without returning misleading 0%", () => {
    assert.equal(calculateWeightedPercentage(0, 0), null);
    assert.equal(calculateWeightedPercentage(5, 0), null);
    assert.equal(calculateWeightedPercentage(12, 10), null);
    assert.equal(calculateWeightedPercentage(-1, 10), null);
    assert.equal(calculateWeightedPercentage(0, 50), 0.0); // Valid 0/50 truly IS 0.0%

    const zeroOnly = computeWeightedSummary([SAMPLE_ROWS[2]]);
    assert.equal(zeroOnly.observationCount, 1);
    assert.equal(zeroOnly.astCount, 0);
    assert.equal(zeroOnly.weightedPct, null);
    assert.equal(zeroOnly.zeroDenominatorRows, 1);

    // Trend series preserves null gap for 2023 Org Alpha (0 tested)
    const trends = aggregateTrendByOrganism(SAMPLE_ROWS);
    const alpha = trends.find((s) => s.label === "Org Alpha");
    assert.ok(alpha);
    const pt2023 = alpha.points.find((p) => p.year === 2023);
    assert.ok(pt2023);
    assert.equal(pt2023.pct, null);
    assert.equal(pt2023.astCount, 0);

    // Sorting places null weightedPct rows last in category aggregates
    const orgAgg = aggregateByOrganism([SAMPLE_ROWS[2], SAMPLE_ROWS[3]]);
    assert.equal(orgAgg[0].label, "Org Beta");
    assert.equal(orgAgg[0].weightedPct, 25.0);
    assert.equal(orgAgg[1].label, "Org Alpha");
    assert.equal(orgAgg[1].weightedPct, null);
  });

  it("supports combined filters accurately including zero-match subsets", () => {
    const filtered = filterObservations(SAMPLE_ROWS, {
      region: "Region A",
      organism: "Org Alpha",
      antibiotic: "Agent 2",
      yearStart: 2022,
      yearEnd: 2024,
    });
    assert.equal(filtered.length, 2);
    const summary = computeWeightedSummary(filtered);
    // 99/990 + 40/100 = 139/1090 = 12.752... -> 12.8%
    assert.equal(summary.weightedPct, 12.8);

    const noMatch = filterObservations(SAMPLE_ROWS, {
      region: "Region B",
      organism: "Org Beta",
      antibiotic: "Agent 2",
      yearStart: 2020,
      yearEnd: 2024,
    });
    assert.equal(noMatch.length, 0);
  });

  it("handles single-year trends cleanly", () => {
    const singleYear = filterObservations(SAMPLE_ROWS, {
      region: "",
      organism: "",
      antibiotic: "",
      yearStart: 2024,
      yearEnd: 2024,
    });
    const trends = aggregateTrendByOrganism(singleYear);
    assert.equal(trends.length, 1);
    assert.equal(trends[0].label, "Org Alpha");
    assert.equal(trends[0].points.length, 1);
    assert.equal(trends[0].points[0].year, 2024);
    assert.equal(trends[0].points[0].pct, 40.0);
  });

  it("emits explicit null gaps across missing years so lines never bridge", () => {
    const gappedRows = [
      { ...SAMPLE_ROWS[0], id: "G-1", year: 2020, organism: "Org Gap", testedCount: 100, resistantCount: 20 },
      { ...SAMPLE_ROWS[0], id: "G-2", year: 2023, organism: "Org Gap", testedCount: 100, resistantCount: 50 },
    ];
    const trends = aggregateTrendByOrganism(gappedRows);
    assert.equal(trends.length, 1);
    assert.deepEqual(
      trends[0].points.map((p) => ({ year: p.year, pct: p.pct })),
      [
        { year: 2020, pct: 20.0 },
        { year: 2021, pct: null },
        { year: 2022, pct: null },
        { year: 2023, pct: 50.0 },
      ]
    );
  });

  it("resets filters and prevents stale hidden legend series", () => {
    const reset = resetDashboardFilters(2020, 2024);
    assert.deepEqual(reset, {
      region: "",
      organism: "",
      antibiotic: "",
      yearStart: 2020,
      yearEnd: 2024,
    });
    assert.equal(filterObservations(SAMPLE_ROWS, reset).length, SAMPLE_ROWS.length);

    // Single visible organism ignores previously hidden legend state
    assert.deepEqual(resolveHiddenSeriesIds(["Org Alpha"], ["Org Alpha"]), []);
    // All series hidden resets back to visible
    assert.deepEqual(
      resolveHiddenSeriesIds(["Org Alpha", "Org Beta"], ["Org Alpha", "Org Beta"]),
      []
    );
    // Partial hide persists cleanly when multiple series exist
    assert.deepEqual(
      resolveHiddenSeriesIds(["Org Alpha", "Org Beta"], ["Org Alpha", "Stale Org"]),
      ["Org Alpha"]
    );
  });
});
