import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  filterMapRegions,
  getMapBandForPercentage,
  getMapColorBands,
} from "./map-scale.ts";

describe("Offline Resistance Map colour scale & region helpers", () => {
  it("returns 5 numeric bands plus an explicit no_data swatch for every mode", () => {
    for (const mode of ["resistant", "susceptible", "intermediate", "non_susceptible"]) {
      const bands = getMapColorBands(mode);
      assert.equal(bands.length, 6);
      assert.equal(bands[5].id, "no_data");
    }
    assert.notEqual(
      getMapColorBands("resistant")[2].swatchClass,
      getMapColorBands("susceptible")[2].swatchClass
    );
  });

  it("maps valid percentages accurately and isolates boundaries", () => {
    assert.equal(getMapBandForPercentage(0, "resistant").id, "b1");
    assert.equal(getMapBandForPercentage(19.9, "resistant").id, "b1");
    assert.equal(getMapBandForPercentage(20, "resistant").id, "b2");
    assert.equal(getMapBandForPercentage(50, "susceptible").id, "b3");
    assert.equal(getMapBandForPercentage(80, "intermediate").id, "b5");
    assert.equal(getMapBandForPercentage(100, "non_susceptible").id, "b5");
  });

  it("maps null, undefined, NaN, Infinity, and out-of-range values to no_data (never 0%)", () => {
    for (const invalid of [null, undefined, Number.NaN, Number.POSITIVE_INFINITY, -1, 100.1]) {
      assert.equal(getMapBandForPercentage(invalid, "resistant").id, "no_data");
    }
  });

  it("filters regional aggregates cleanly", () => {
    const sample = [
      { label: "North", observationCount: 10 },
      { label: "South", observationCount: 8 },
    ];
    assert.equal(filterMapRegions(sample, "").length, 2);
    assert.equal(filterMapRegions(sample, "South").length, 1);
    assert.equal(filterMapRegions(sample, "Unknown").length, 0);
  });
});
