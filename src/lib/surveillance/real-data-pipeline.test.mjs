/**
 * Offline end-to-end real-data pipeline integration test.
 *
 * Reads the 3 PDF-verified CSV outputs strictly read-only from disk:
 *   - data/processed/pilot_2023_validated.csv       (164 rows: 160 S, 4 I)
 *   - data/processed/narsnet_step2a_validated.csv   ( 90 rows:  90 R)
 *   - data/processed/step2c_validated.csv           (551 rows: 551 S)
 *   Total verified conflict-free pool:              805 rows
 *
 * Simulates post-Gate-G4 publication (`data_quality_status = 'verified'`,
 * `publication_eligible = true`) STRICTLY IN MEMORY — never touches live
 * Supabase, never mutates any file, and verifies:
 *   1. Unreviewed/unpublished rows (as stored on disk) are 100% blocked.
 *   2. Exact adapted counts: R=90, S=711, I=4, NS=0 (total 805).
 *   3. Strict polarity isolation across filtering, weighted aggregation,
 *      trends (2019=36, 2020=24, 2021=30 for R; 2023 for S/I), and empty NS.
 *   4. Small-sample (n < 30) flagging preserved (RC1 & RC19 Tigecycline).
 *   5. CSV & JSON exports preserve polarity, denominators, and non-demo label.
 */

import assert from "node:assert/strict";
import fs from "node:fs";
import { registerHooks } from "node:module";
import path from "node:path";
import { describe, it } from "node:test";
import { fileURLToPath, pathToFileURL } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const REPO_ROOT = path.resolve(__dirname, "..", "..", "..");
const SRC_ROOT = path.resolve(__dirname, "..", "..");

registerHooks({
  resolve(specifier, context, nextResolve) {
    if (specifier.startsWith("@/")) {
      const target = path.join(SRC_ROOT, `${specifier.slice(2)}.ts`);
      return { url: pathToFileURL(target).href, shortCircuit: true };
    }
    return nextResolve(specifier, context);
  },
});

const { adaptPublishedObservations } = await import(
  "../dashboard/adapter.ts"
);
const {
  aggregateByAntibiotic,
  aggregateByOrganism,
  aggregateByRegion,
  aggregateTrendByOrganism,
  computeWeightedSummary,
  filterObservations,
} = await import("../dashboard/aggregation.ts");
const {
  formatObservationsCsv,
  formatObservationsJson,
} = await import("../export/research-export.ts");
const { deriveFilterOptions, toSurveillanceRecords } = await import(
  "./types.ts"
);

function parseCsvLine(line) {
  const cells = [];
  let current = "";
  let inQuotes = false;

  for (let i = 0; i < line.length; i += 1) {
    const ch = line[i];
    if (inQuotes) {
      if (ch === '"' && line[i + 1] === '"') {
        current += '"';
        i += 1;
      } else if (ch === '"') {
        inQuotes = false;
      } else {
        current += ch;
      }
    } else if (ch === '"') {
      inQuotes = true;
    } else if (ch === ",") {
      cells.push(current);
      current = "";
    } else {
      current += ch;
    }
  }
  cells.push(current);
  return cells;
}

function readCsvObjects(relPath) {
  const fullPath = path.join(REPO_ROOT, relPath);
  const raw = fs.readFileSync(fullPath, "utf8").replace(/^\uFEFF/, "");
  const lines = raw.split(/\r?\n/).filter((line) => line.trim().length > 0);
  const headers = parseCsvLine(lines[0]);
  return lines.slice(1).map((line) => {
    const values = parseCsvLine(line);
    const obj = {};
    for (let i = 0; i < headers.length; i += 1) {
      obj[headers[i]] = values[i] ?? "";
    }
    return obj;
  });
}

function nullableNumber(value) {
  if (value === "" || value === undefined || value === null) return null;
  const n = Number(value);
  return Number.isFinite(n) ? n : null;
}

function nullableString(value) {
  if (value === "" || value === undefined || value === null) return null;
  return String(value);
}

function csvRowToDbObservation(row, idField, simulatePublished) {
  const measureType = row.reported_measure_type;
  const num = nullableNumber(row.reported_numerator);

  return {
    id: row[idField],
    surveillance_year: nullableNumber(row.surveillance_year),
    period_start_year: nullableNumber(row.period_start_year),
    period_end_year: nullableNumber(row.period_end_year),
    period_label: nullableString(row.period_label),
    reported_measure_type: measureType,
    number_tested: nullableNumber(row.number_tested),
    reported_numerator: num,
    reported_percentage: nullableNumber(row.reported_percentage),
    derived_reported_percentage: nullableNumber(
      row.derived_reported_percentage_preview
    ),
    number_resistant: measureType === "resistant" ? num : null,
    number_intermediate: measureType === "intermediate" ? num : null,
    number_susceptible: measureType === "susceptible" ? num : null,
    number_non_susceptible: measureType === "non_susceptible" ? num : null,
    reported_resistance_pct:
      measureType === "resistant"
        ? nullableNumber(row.reported_resistance_pct)
        : null,
    specimen_category: nullableString(row.specimen_category),
    specimen_scope: nullableString(row.specimen_scope),
    care_setting: nullableString(row.care_setting),
    subnational_region: nullableString(row.subnational_region),
    age_group: nullableString(row.age_group),
    stratification_label: nullableString(row.stratification_label),
    breakpoint_standard: null,
    breakpoint_version: null,
    data_quality_status: simulatePublished
      ? "verified"
      : row.data_quality_status,
    publication_eligible: simulatePublished
      ? true
      : row.publication_eligible === "true",
    quality_flags: [],
    source_report_name: nullableString(row.source_report_name),
    source_table_ref: nullableString(row.source_table_ref),
    pdf_page: nullableNumber(row.pdf_page),
    printed_page: nullableString(row.printed_page),
    source_footnote: nullableString(row.source_footnote),
    source_row_ref: nullableString(row.source_row_ref),
    country_name: nullableString(row.country_name),
    country_iso3: nullableString(row.country_iso3),
    region_name: "South Asia",
    organism_name: nullableString(row.organism_name),
    organism_code: nullableString(row.organism_code),
    antibiotic_name: nullableString(row.antibiotic_name),
    antibiotic_code: nullableString(row.antibiotic_code),
    aware_category: null,
    dataset_slug: nullableString(row.dataset_slug),
  };
}

const pilotRows = readCsvObjects("data/processed/pilot_2023_validated.csv");
const step2aRows = readCsvObjects(
  "data/processed/narsnet_step2a_validated.csv"
);
const step2cRows = readCsvObjects("data/processed/step2c_validated.csv");

describe("End-to-end 805-row real-data pipeline (in-memory only, zero DB writes)", () => {
  it("loads the exact three PDF-verified CSV counts (164 + 90 + 551 = 805)", () => {
    assert.equal(pilotRows.length, 164);
    assert.equal(step2aRows.length, 90);
    assert.equal(step2cRows.length, 551);
    assert.equal(pilotRows.length + step2aRows.length + step2cRows.length, 805);
  });

  it("blocks 100% of rows as currently stored on disk (pending & unpublished)", () => {
    const rawPool = [
      ...pilotRows.map((r) => csvRowToDbObservation(r, "pilot_record_id", false)),
      ...step2aRows.map((r) => csvRowToDbObservation(r, "step2a_record_id", false)),
      ...step2cRows.map((r) => csvRowToDbObservation(r, "step2c_record_id", false)),
    ];

    const adapted = adaptPublishedObservations(rawPool);
    assert.equal(adapted.records.length, 0);
    assert.equal(adapted.summary.skippedCount, 805);
    assert.equal(
      adapted.skipped.filter((s) => s.reason === "not_verified_or_ineligible")
        .length,
      805
    );
  });

  it("adapts all 805 rows when simulated as published with strict R/S/I/NS counts", () => {
    const simulatedPool = [
      ...pilotRows.map((r) => csvRowToDbObservation(r, "pilot_record_id", true)),
      ...step2aRows.map((r) => csvRowToDbObservation(r, "step2a_record_id", true)),
      ...step2cRows.map((r) => csvRowToDbObservation(r, "step2c_record_id", true)),
    ];

    const adapted = adaptPublishedObservations(simulatedPool);
    assert.equal(adapted.records.length, 805);
    assert.equal(adapted.summary.skippedCount, 0);
    assert.deepEqual(adapted.summary.byMeasureType, {
      resistant: 90,
      susceptible: 711,
      intermediate: 4,
      non_susceptible: 0,
    });

    const records = toSurveillanceRecords(adapted.records);
    const options = deriveFilterOptions(records);
    assert.deepEqual(options.years, [2017, 2018, 2019, 2020, 2021, 2022, 2023]);

    // Check strict R isolation and per-year distribution (2019=36, 2020=24, 2021=30)
    const rFiltered = filterObservations(records, {
      measureType: "resistant",
      region: "",
      organism: "",
      antibiotic: "",
      yearStart: 2017,
      yearEnd: 2023,
    });
    assert.equal(rFiltered.length, 90);
    const rSummary = computeWeightedSummary(rFiltered);
    assert.equal(rSummary.observationCount, 90);
    assert.equal(rSummary.mixedMeasureTypesDetected, false);
    assert.equal(rSummary.smallSampleRows, 0);
    assert.equal(
      rFiltered.filter((r) => r.year === 2019).length,
      36
    );
    assert.equal(
      rFiltered.filter((r) => r.year === 2020).length,
      24
    );
    assert.equal(
      rFiltered.filter((r) => r.year === 2021).length,
      30
    );

    // Check strict S isolation and preserved small-sample flags (n < 30)
    const sFiltered = filterObservations(records, {
      measureType: "susceptible",
      region: "",
      organism: "",
      antibiotic: "",
      yearStart: 2017,
      yearEnd: 2023,
    });
    assert.equal(sFiltered.length, 711);
    const sSummary = computeWeightedSummary(sFiltered);
    const expectedSmallS = [...pilotRows, ...step2cRows].filter(
      (r) =>
        r.reported_measure_type === "susceptible" &&
        Number(r.number_tested) > 0 &&
        Number(r.number_tested) < 30
    ).length;
    assert.equal(sSummary.observationCount, 711);
    assert.equal(sSummary.mixedMeasureTypesDetected, false);
    assert.equal(sSummary.smallSampleRows, expectedSmallS);
    assert.equal(expectedSmallS, 33);

    // Check exact 26 PDF-suppressed percentage rows (all pilot 2023)
    const suppressedRows = adapted.records.filter(
      (obs) => obs.reportedPct === null && obs.derivedPct !== null
    );
    assert.equal(suppressedRows.length, 26);

    // Check strict I isolation
    const iFiltered = filterObservations(records, {
      measureType: "intermediate",
      region: "",
      organism: "",
      antibiotic: "",
      yearStart: 2017,
      yearEnd: 2023,
    });
    assert.equal(iFiltered.length, 4);
    const iSummary = computeWeightedSummary(iFiltered);
    assert.equal(iSummary.observationCount, 4);
    assert.ok(iSummary.weightedPct !== null && iSummary.weightedPct > 0);

    // Check empty NS mode returns null weightedPct (never 0%)
    const nsFiltered = filterObservations(records, {
      measureType: "non_susceptible",
      region: "",
      organism: "",
      antibiotic: "",
      yearStart: 2017,
      yearEnd: 2023,
    });
    assert.equal(nsFiltered.length, 0);
    const nsSummary = computeWeightedSummary(nsFiltered);
    assert.equal(nsSummary.weightedPct, null);

    // Mixed polarity guard blocks pooling R + S together
    const mixedSummary = computeWeightedSummary([...rFiltered, ...sFiltered]);
    assert.equal(mixedSummary.mixedMeasureTypesDetected, true);
    assert.equal(mixedSummary.weightedPct, null);

    // Ensure organism/antibiotic/region aggregations and trends work cleanly
    assert.ok(aggregateByOrganism(rFiltered).length === 2);
    assert.ok(aggregateByAntibiotic(sFiltered).length > 0);
    assert.ok(aggregateByRegion(sFiltered).length > 0);

    const rTrends = aggregateTrendByOrganism(rFiltered, "resistant");
    assert.equal(rTrends.length, 2);
    assert.deepEqual(
      rTrends[0].points.map((p) => p.year),
      [2019, 2020, 2021]
    );
  });

  it("preserves polarity, denominators, and verified label in CSV & JSON exports", () => {
    const simulatedR = step2aRows.map((r) =>
      csvRowToDbObservation(r, "step2a_record_id", true)
    );
    const adapted = adaptPublishedObservations(simulatedR);
    const records = toSurveillanceRecords(adapted.records);
    const summary = computeWeightedSummary(records);

    const meta = {
      viewName: "Pipeline Verification Test",
      sourceLabel: "Simulated Published NARS-Net Step 2A (In-Memory)",
      syntheticDemo: false,
      measureType: "resistant",
      measureCode: "R",
      measureLabel: "Resistant (R)",
      filters: { yearStart: 2019, yearEnd: 2021 },
      summary,
      generatedAt: "2026-12-31T00:00:00.000Z",
    };

    const csv = formatObservationsCsv(records, meta);
    assert.match(csv, /Measurement Mode: Resistant \(R\) \(R\)/);
    assert.match(csv, /Simulated Published NARS-Net Step 2A/);
    assert.doesNotMatch(csv, /synthetic_demo/);

    const json = JSON.parse(formatObservationsJson(records, meta));
    assert.equal(json.metadata.syntheticDemo, false);
    assert.equal(json.metadata.measureCode, "R");
    assert.equal(json.records.length, 90);
    assert.ok(json.records.every((r) => r.measureType === "resistant"));
    assert.ok(json.records.every((r) => r.testedAstCount !== null && r.testedAstCount > 0));
  });
});
