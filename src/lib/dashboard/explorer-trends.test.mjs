import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  aggregateTrendByAntibiotic,
  aggregateTrendByOrganism,
  paginateItems,
  sortObservations,
} from "./aggregation.ts";

const FIXTURE_ROWS = [
  {
    id: "FX-1",
    year: 2021,
    region: "North",
    organism: "Org A",
    antibiotic: "Drug X",
    measureType: "resistant",
    testedCount: 100,
    numeratorCount: 25,
    percentage: 25.0,
  },
  {
    id: "FX-2",
    year: 2023,
    region: "North",
    organism: "Org A",
    antibiotic: "Drug X",
    measureType: "resistant",
    testedCount: 200,
    numeratorCount: 100,
    percentage: 50.0,
  },
  {
    id: "FX-3",
    year: 2021,
    region: "South",
    organism: "Org B",
    antibiotic: "Drug Y",
    measureType: "resistant",
    testedCount: null,
    numeratorCount: null,
    percentage: null,
  },
  {
    id: "FX-4",
    year: 2022,
    region: "South",
    organism: "Org B",
    antibiotic: "Drug Y",
    measureType: "susceptible",
    testedCount: 50,
    numeratorCount: 40,
    percentage: 80.0,
  },
  {
    id: "FX-5",
    year: 2021,
    region: "West",
    organism: "Org A",
    antibiotic: "Drug Y",
    measureType: "resistant",
    testedCount: 20,
    numeratorCount: 10,
    percentage: 50.0,
  },
];

describe("Explorer sorting & pagination helpers", () => {
  it("sorts numerically while keeping null values LAST in both asc and desc", () => {
    const asc = sortObservations(FIXTURE_ROWS, "percentage", "asc");
    assert.deepEqual(
      asc.map((r) => r.id),
      ["FX-1", "FX-2", "FX-5", "FX-4", "FX-3"]
    );

    const desc = sortObservations(FIXTURE_ROWS, "percentage", "desc");
    assert.deepEqual(
      desc.map((r) => r.id),
      ["FX-4", "FX-2", "FX-5", "FX-1", "FX-3"]
    );
  });

  it("sorts strings deterministically and never mutates input array", () => {
    const originalIds = FIXTURE_ROWS.map((r) => r.id);
    const sorted = sortObservations(FIXTURE_ROWS, "antibiotic", "asc");
    assert.deepEqual(
      sorted.map((r) => r.antibiotic),
      ["Drug X", "Drug X", "Drug Y", "Drug Y", "Drug Y"]
    );
    assert.deepEqual(
      FIXTURE_ROWS.map((r) => r.id),
      originalIds
    );
  });

  it("paginates and clamps out-of-range page numbers safely", () => {
    const empty = paginateItems([], 3, 25);
    assert.deepEqual(empty, {
      items: [],
      page: 1,
      pageSize: 25,
      totalItems: 0,
      totalPages: 1,
      startIndex: 0,
      endIndex: 0,
    });

    const page2 = paginateItems(FIXTURE_ROWS, 99, 2);
    assert.equal(page2.page, 3);
    assert.equal(page2.totalPages, 3);
    assert.equal(page2.startIndex, 5);
    assert.equal(page2.endIndex, 5);
    assert.deepEqual(
      page2.items.map((r) => r.id),
      ["FX-5"]
    );
  });
});

describe("Trends antibiotic & organism series aggregation", () => {
  it("keeps R and S strictly isolated and emits null gaps for missing years", () => {
    const rByAbx = aggregateTrendByAntibiotic(FIXTURE_ROWS, "resistant");
    assert.deepEqual(
      rByAbx.map((s) => s.label),
      ["Drug X", "Drug Y"]
    );
    // Drug X has 2021 (25.0%), missing 2022 (null), 2023 (50.0%) — NEVER pulls 2022 S row
    const drugX = rByAbx[0];
    assert.deepEqual(
      drugX.points.map((p) => ({ year: p.year, pct: p.pct })),
      [
        { year: 2021, pct: 25.0 },
        { year: 2022, pct: null },
        { year: 2023, pct: 50.0 },
      ]
    );
    // Drug Y ignores the 2021 null row (no 0%) and ignores the 2022 S row
    const drugY = rByAbx[1];
    assert.deepEqual(
      drugY.points.map((p) => ({ year: p.year, pct: p.pct, small: p.smallSampleRows })),
      [
        { year: 2021, pct: 50.0, small: 1 },
        { year: 2022, pct: null, small: 0 },
        { year: 2023, pct: null, small: 0 },
      ]
    );
  });

  it("returns empty array for empty measurement modes (non_susceptible)", () => {
    assert.deepEqual(aggregateTrendByAntibiotic(FIXTURE_ROWS, "non_susceptible"), []);
    assert.deepEqual(aggregateTrendByOrganism(FIXTURE_ROWS, "non_susceptible"), []);
  });
});
