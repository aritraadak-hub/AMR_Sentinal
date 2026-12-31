import assert from "node:assert/strict";
import { describe, it } from "node:test";
import { registerHooks } from "node:module";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const SRC_ROOT = path.resolve(__dirname, "..", "..");

// Resolve Next.js `@/` path alias for Node native TS test runner.
registerHooks({
  resolve(specifier, context, nextResolve) {
    if (specifier.startsWith("@/")) {
      const target = path.join(SRC_ROOT, `${specifier.slice(2)}.ts`);
      return { url: pathToFileURL(target).href, shortCircuit: true };
    }
    return nextResolve(specifier, context);
  },
});

const { loadPublishedSurveillance } = await import("./published-loader.ts");
const {
  deriveFilterOptions,
  formatProvenanceLabel,
  getInitialDataSourceMode,
  toSurveillanceRecords,
} = await import("./types.ts");

function makeDbRow(overrides = {}) {
  return {
    id: "obs-r-1",
    surveillance_year: 2021,
    period_start_year: 2021,
    period_end_year: 2021,
    period_label: "2021",
    reported_measure_type: "resistant",
    number_tested: 500,
    reported_numerator: 250,
    reported_percentage: 50.0,
    derived_reported_percentage: 50.0,
    number_resistant: 250,
    number_intermediate: null,
    number_susceptible: null,
    number_non_susceptible: null,
    reported_resistance_pct: 50.0,
    specimen_category: "blood",
    specimen_scope: "blood",
    care_setting: "all",
    subnational_region: "national",
    age_group: null,
    stratification_label: null,
    breakpoint_standard: null,
    breakpoint_version: null,
    data_quality_status: "verified",
    publication_eligible: true,
    quality_flags: [],
    source_report_name: "amr35.pdf",
    source_table_ref: "Table 4",
    pdf_page: 24,
    printed_page: "15",
    source_footnote: null,
    source_row_ref: "amr35.pdf#p24:Table 4:csvL100",
    country_name: "India",
    country_iso3: "IND",
    region_name: "South Asia",
    organism_name: "Staphylococcus aureus",
    organism_code: "staphylococcus-aureus",
    antibiotic_name: "Cefoxitin",
    antibiotic_code: "cefoxitin",
    aware_category: "watch",
    dataset_slug: "narsnet-india-annual-report-2021",
    ...overrides,
  };
}

function makeFakeClient(batches) {
  let callIndex = 0;
  return () => ({
    from(relation) {
      assert.equal(relation, "published_surveillance_observations");
      return {
        select(columns) {
          assert.ok(columns.includes("reported_measure_type"));
          assert.ok(columns.includes("specimen_scope"));
          assert.ok(columns.includes("source_report_name"));
          return {
            async range() {
              const result = batches[callIndex] ?? { data: [], error: null };
              callIndex += 1;
              return result;
            },
          };
        },
      };
    },
  });
}

describe("loadPublishedSurveillance (read-only server loader)", () => {
  it("loads verified published rows across R/S/I/NS while strictly isolating polarities", async () => {
    const rRow = makeDbRow({ id: "r-1", reported_measure_type: "resistant", number_tested: 100, reported_numerator: 60, reported_percentage: 60, number_resistant: 60, reported_resistance_pct: 60 });
    const sRow = makeDbRow({ id: "s-1", reported_measure_type: "susceptible", number_tested: 200, reported_numerator: 150, reported_percentage: 75, number_resistant: null, reported_resistance_pct: null, number_susceptible: 150 });
    const iRow = makeDbRow({ id: "i-1", reported_measure_type: "intermediate", number_tested: 40, reported_numerator: 39, reported_percentage: 97.5, number_resistant: null, reported_resistance_pct: null, number_intermediate: 39 });
    const nsRow = makeDbRow({ id: "ns-1", reported_measure_type: "non_susceptible", number_tested: 20, reported_numerator: 5, reported_percentage: 25, number_resistant: null, reported_resistance_pct: null, number_non_susceptible: 5 });

    const payload = await loadPublishedSurveillance({
      clientFactory: makeFakeClient([{ data: [rRow, sRow, iRow, nsRow], error: null }]),
      now: () => new Date("2026-12-31T06:00:00Z"),
    });

    assert.equal(payload.status, "ready");
    assert.equal(payload.checkedAt, "2026-12-31T06:00:00.000Z");
    assert.equal(payload.observations.length, 4);
    assert.deepEqual(payload.adapterSummary.byMeasureType, {
      resistant: 1,
      susceptible: 1,
      intermediate: 1,
      non_susceptible: 1,
    });
    assert.equal(payload.adapterSummary.smallSampleCount, 1); // n = 20

    const sObs = payload.observations.find((o) => o.id === "s-1");
    assert.equal(sObs?.measureType, "susceptible");
    assert.equal(sObs?.derivedPct, 75);
    assert.equal(sObs?.specimenLabel, "blood");
    assert.equal(formatProvenanceLabel(sObs), "amr35.pdf · Table 4 · p. 15");

    const records = toSurveillanceRecords(payload.observations);
    assert.equal(records.length, 4);
    const options = deriveFilterOptions(records);
    assert.deepEqual(options.years, [2021]);
    assert.deepEqual(options.organisms, ["Staphylococcus aureus"]);
  });

  it("blocks unpublished, ineligible, and unknown-polarity rows via defense-in-depth", async () => {
    const unpublished = makeDbRow({ id: "u-1", data_quality_status: "pending", publication_eligible: false });
    const unknownPolarity = makeDbRow({ id: "u-2", reported_measure_type: null });
    const payload = await loadPublishedSurveillance({
      clientFactory: makeFakeClient([{ data: [unpublished, unknownPolarity], error: null }]),
    });

    assert.equal(payload.status, "empty");
    assert.equal(payload.observations.length, 0);
    assert.equal(payload.adapterSummary.skippedCount, 2);
  });

  it("returns honest empty payload when zero published records exist", async () => {
    const payload = await loadPublishedSurveillance({
      clientFactory: makeFakeClient([{ data: [], error: null }]),
    });

    assert.equal(payload.status, "empty");
    assert.equal(payload.observations.length, 0);
    assert.match(payload.message, /0 verified, publication-eligible/);
    assert.equal(getInitialDataSourceMode(), "verified");
  });

  it("preserves null/zero denominators as null rather than coercing to 0%", async () => {
    const zeroRow = makeDbRow({
      id: "z-1",
      number_tested: 0,
      reported_numerator: 0,
      reported_percentage: null,
      number_resistant: 0,
      reported_resistance_pct: null,
    });
    const payload = await loadPublishedSurveillance({
      clientFactory: makeFakeClient([{ data: [zeroRow], error: null }]),
    });

    assert.equal(payload.status, "ready");
    const rec = toSurveillanceRecords(payload.observations)[0];
    assert.equal(rec.testedCount, null);
    assert.equal(rec.percentage, null);
  });

  it("returns safe unavailable status on PostgREST error or thrown connection failure", async () => {
    const errorPayload = await loadPublishedSurveillance({
      clientFactory: makeFakeClient([{ data: null, error: { code: "PGRST301", message: "JWT expired secret-token-xyz" } }]),
    });
    assert.equal(errorPayload.status, "unavailable");
    assert.equal(errorPayload.observations.length, 0);
    assert.ok(!errorPayload.message.includes("secret-token-xyz"));

    const throwPayload = await loadPublishedSurveillance({
      clientFactory: () => {
        throw new Error("ENOTFOUND db.internal.example");
      },
    });
    assert.equal(throwPayload.status, "unavailable");
    assert.equal(throwPayload.observations.length, 0);
    assert.ok(!throwPayload.message.includes("db.internal.example"));
  });

  it("paginates cleanly when a batch fills pageSize", async () => {
    const page1 = [makeDbRow({ id: "p1-1" }), makeDbRow({ id: "p1-2" })];
    const page2 = [makeDbRow({ id: "p2-1" })];
    const payload = await loadPublishedSurveillance({
      clientFactory: makeFakeClient([
        { data: page1, error: null },
        { data: page2, error: null },
      ]),
      pageSize: 2,
      maxRows: 10,
    });

    assert.equal(payload.status, "ready");
    assert.equal(payload.observations.length, 3);
  });
});
