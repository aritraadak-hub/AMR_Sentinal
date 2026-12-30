import assert from "node:assert/strict";
import { describe, it } from "node:test";
import { adaptPublishedObservations } from "./adapter.ts";

function makeRow(overrides = {}) {
  return {
    id: "fixture-1",
    surveillance_year: 2023,
    reported_measure_type: "susceptible",
    number_tested: 100,
    reported_numerator: 65,
    reported_percentage: 65.0,
    number_resistant: null,
    number_susceptible: 65,
    number_intermediate: null,
    number_non_susceptible: null,
    reported_resistance_pct: null,
    data_quality_status: "verified",
    publication_eligible: true,
    quality_flags: [],
    country_name: "Synthetic Country",
    organism_name: "Synthetic Organism",
    antibiotic_name: "Synthetic Agent",
    specimen_scope: "blood",
    source_table_ref: "Synthetic Table 1",
    pdf_page: 10,
    printed_page: "4",
    source_row_ref: "SYN-001",
    source_footnote: null,
    ...overrides,
  };
}

describe("Phase 5.3 Scientific DB-to-Dashboard Adapter", () => {
  it("blocks unverified or publication-ineligible rows (defense-in-depth)", () => {
    const result = adaptPublishedObservations([
      makeRow({ id: "pending", data_quality_status: "pending" }),
      makeRow({ id: "ineligible", publication_eligible: false }),
      makeRow({ id: "ok" }),
    ]);
    assert.equal(result.summary.adaptedCount, 1);
    assert.equal(result.summary.skippedCount, 2);
    assert.deepEqual(result.skipped, [
      { id: "pending", reason: "not_verified_or_ineligible" },
      { id: "ineligible", reason: "not_verified_or_ineligible" },
    ]);
  });

  it("keeps R, S, I, and non_susceptible strictly separate and never derives 100 - S", () => {
    const result = adaptPublishedObservations([
      makeRow({
        id: "s-row",
        reported_measure_type: "susceptible",
        reported_numerator: 80,
        reported_percentage: 80.0,
        reported_resistance_pct: 99.0, // Must be ignored for S rows!
      }),
      makeRow({
        id: "i-row",
        reported_measure_type: "intermediate",
        reported_numerator: 15,
        reported_percentage: 15.0,
      }),
      makeRow({
        id: "ns-row",
        reported_measure_type: "non_susceptible",
        reported_numerator: 20,
        reported_percentage: 20.0,
      }),
      makeRow({
        id: "r-row",
        reported_measure_type: "resistant",
        reported_numerator: null,
        reported_percentage: null,
        number_resistant: 30,
        reported_resistance_pct: 30.0,
      }),
      makeRow({ id: "null-polarity", reported_measure_type: null }),
    ]);

    assert.equal(result.summary.adaptedCount, 4);
    assert.deepEqual(result.summary.byMeasureType, {
      resistant: 1,
      susceptible: 1,
      intermediate: 1,
      non_susceptible: 1,
    });
    const sRow = result.records.find((r) => r.id === "s-row");
    assert.ok(sRow);
    assert.equal(sRow.reportedPct, 80.0);
    assert.equal(sRow.derivedPct, 80.0);

    const rRow = result.records.find((r) => r.id === "r-row");
    assert.ok(rRow);
    assert.equal(rRow.numeratorCount, 30);
    assert.equal(rRow.reportedPct, 30.0);

    // Optional strict filter keeps only requested polarity
    const rOnly = adaptPublishedObservations(result.records.length ? [
      makeRow({ id: "s1", reported_measure_type: "susceptible" }),
      makeRow({ id: "r1", reported_measure_type: "resistant", reported_numerator: 25, reported_percentage: 25.0 }),
    ] : [], { measureTypeFilter: "resistant" });
    assert.equal(rOnly.summary.adaptedCount, 1);
    assert.equal(rOnly.records[0].measureType, "resistant");
  });

  it("sanitizes null, zero, NaN, Infinity denominators and invalid counts/percentages", () => {
    const result = adaptPublishedObservations([
      makeRow({ id: "null-d", number_tested: null, reported_numerator: 5, reported_percentage: null }),
      makeRow({ id: "zero-d", number_tested: 0, reported_numerator: 0, reported_percentage: 0 }),
      makeRow({ id: "nan-d", number_tested: Number.NaN, reported_percentage: Number.NaN }),
      makeRow({ id: "inf-d", number_tested: Number.POSITIVE_INFINITY, reported_percentage: Number.POSITIVE_INFINITY }),
      makeRow({ id: "neg-num", number_tested: 100, reported_numerator: -3, reported_percentage: 120 }),
      makeRow({ id: "over-num", number_tested: 50, reported_numerator: 60, reported_percentage: -5 }),
      makeRow({ id: "float-num", number_tested: 100, reported_numerator: 12.5 }),
    ]);

    const byId = Object.fromEntries(result.records.map((r) => [r.id, r]));
    assert.equal(byId["null-d"].astCount, null);
    assert.equal(byId["null-d"].derivedPct, null);
    assert.ok(byId["null-d"].adapterFlags.includes("missing_denominator"));
    assert.ok(byId["null-d"].adapterFlags.includes("numerator_without_denominator"));

    assert.equal(byId["zero-d"].astCount, null);
    assert.equal(byId["zero-d"].derivedPct, null);
    assert.ok(byId["zero-d"].adapterFlags.includes("zero_denominator"));

    assert.equal(byId["nan-d"].astCount, null);
    assert.equal(byId["nan-d"].reportedPct, null);
    assert.ok(byId["nan-d"].adapterFlags.includes("invalid_denominator"));
    assert.ok(byId["nan-d"].adapterFlags.includes("invalid_reported_percentage"));

    assert.equal(byId["inf-d"].astCount, null);
    assert.equal(byId["inf-d"].reportedPct, null);

    assert.equal(byId["neg-num"].numeratorCount, null);
    assert.equal(byId["neg-num"].reportedPct, null);
    assert.ok(byId["neg-num"].adapterFlags.includes("invalid_numerator"));
    assert.ok(byId["neg-num"].adapterFlags.includes("invalid_reported_percentage"));

    assert.equal(byId["over-num"].numeratorCount, null);
    assert.equal(byId["over-num"].derivedPct, null);
    assert.ok(byId["over-num"].adapterFlags.includes("numerator_exceeds_denominator"));

    assert.equal(byId["float-num"].numeratorCount, null);
    assert.ok(byId["float-num"].adapterFlags.includes("invalid_numerator"));

    assert.equal(result.summary.nullOrInvalidDenominatorCount, 4);
    assert.equal(result.summary.invalidNumeratorCount, 3);
  });

  it("flags small sample sizes (n < 30) without discarding them", () => {
    const result = adaptPublishedObservations([
      makeRow({ id: "small", number_tested: 18, reported_numerator: 12, reported_percentage: null }),
      makeRow({ id: "boundary", number_tested: 30, reported_numerator: 15, reported_percentage: 50.0 }),
    ]);
    assert.equal(result.summary.smallSampleCount, 1);
    const small = result.records.find((r) => r.id === "small");
    assert.equal(small.isSmallSample, true);
    assert.ok(small.adapterFlags.includes("small_sample_n_lt_30"));
    assert.equal(small.reportedPct, null);
    assert.equal(small.derivedPct, 66.7);

    const boundary = result.records.find((r) => r.id === "boundary");
    assert.equal(boundary.isSmallSample, false);
  });

  it("excludes multi-year period rows without silently collapsing them", () => {
    const result = adaptPublishedObservations([
      makeRow({
        id: "multi",
        surveillance_year: null,
        period_start_year: 2017,
        period_end_year: 2018,
      }),
      makeRow({
        id: "no-year",
        surveillance_year: null,
      }),
    ]);
    assert.equal(result.summary.adaptedCount, 0);
    assert.equal(result.summary.multiYearExcludedCount, 1);
    assert.deepEqual(result.skipped, [
      { id: "multi", reason: "multi_year_period_not_collapsed" },
      { id: "no-year", reason: "missing_single_year" },
    ]);
  });

  it("normalizes missing metadata safely without fabricating scientific values", () => {
    const result = adaptPublishedObservations([
      makeRow({
        id: "sparse",
        country_name: "   ",
        subnational_region: null,
        region_name: null,
        organism_name: null,
        antibiotic_name: "",
        specimen_scope: null,
        specimen_category: null,
        pdf_page: -2,
        printed_page: " ",
      }),
    ]);
    const rec = result.records[0];
    assert.equal(rec.countryLabel, "Unspecified country");
    assert.equal(rec.regionLabel, "Unspecified country");
    assert.equal(rec.organismName, "Unspecified organism");
    assert.equal(rec.antibioticName, "Unspecified antibiotic");
    assert.equal(rec.specimenLabel, "Unspecified specimen");
    assert.equal(rec.provenance.pdfPage, null);
    assert.equal(rec.provenance.printedPage, null);
    assert.ok(rec.adapterFlags.includes("missing_metadata"));
  });
});
