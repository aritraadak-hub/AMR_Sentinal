import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import crypto from "node:crypto";
import { parseCsv } from "./clean_amr_india.mjs";
import { runPilot2023Extraction } from "./extract_pilot_2023.mjs";
import { PILOT_PDF_META } from "./pilot_2023_source_tables.mjs";

const REPO_ROOT = path.resolve(import.meta.dirname, "..", "..");
const PDF_PATH = path.join(
  REPO_ROOT,
  "data",
  "raw",
  PILOT_PDF_META.source_report_name
);
const PROCESSED_DIR = path.join(REPO_ROOT, "data", "processed");

function sha256(filePath) {
  return crypto
    .createHash("sha256")
    .update(fs.readFileSync(filePath))
    .digest("hex");
}

function readCsvObjects(filePath) {
  const rows = parseCsv(fs.readFileSync(filePath, "utf8"));
  const headers = rows[0];
  return rows.slice(1).map((cols) => {
    const obj = {};
    headers.forEach((h, i) => {
      obj[h] = cols[i] ?? "";
    });
    return obj;
  });
}

test("source 2023 PDF remains completely unmodified", () => {
  assert.equal(sha256(PDF_PATH), PILOT_PDF_META.source_pdf_sha256);
});

test("pilot extraction outputs are deterministic across runs", () => {
  const tmp1 = fs.mkdtempSync(path.join(os.tmpdir(), "amr-pilot-1-"));
  const tmp2 = fs.mkdtempSync(path.join(os.tmpdir(), "amr-pilot-2-"));
  try {
    runPilot2023Extraction(tmp1);
    runPilot2023Extraction(tmp2);

    for (const f of ["pilot_2023_validated.csv", "pilot_2023_quarantine.csv"]) {
      assert.equal(sha256(path.join(tmp1, f)), sha256(path.join(tmp2, f)));
      assert.equal(
        sha256(path.join(tmp1, f)),
        sha256(path.join(PROCESSED_DIR, f))
      );
    }
  } finally {
    fs.rmSync(tmp1, { recursive: true, force: true });
    fs.rmSync(tmp2, { recursive: true, force: true });
  }
});

test("measure polarity isolation, counts, and unpublished guard", () => {
  const validated = readCsvObjects(
    path.join(PROCESSED_DIR, "pilot_2023_validated.csv")
  );
  const quarantine = readCsvObjects(
    path.join(PROCESSED_DIR, "pilot_2023_quarantine.csv")
  );

  assert.equal(validated.length + quarantine.length, 182);

  const seenKeys = new Set();
  for (const r of validated) {
    assert.ok(
      ["susceptible", "intermediate", "resistant", "non_susceptible"].includes(
        r.reported_measure_type
      )
    );
    // Strict polarity isolation: S/I/NS rows must NEVER populate R-only columns
    if (r.reported_measure_type !== "resistant") {
      assert.equal(r.number_resistant, "");
      assert.equal(r.reported_resistance_pct, "");
    }
    // Publication safety
    assert.equal(r.is_published, "false");
    assert.equal(r.publication_eligible, "false");
    assert.equal(r.data_quality_status, "pending");

    // Counts & rounding
    const den = Number(r.number_tested);
    const num = Number(r.reported_numerator);
    assert.ok(Number.isInteger(den) && den > 0);
    assert.ok(Number.isInteger(num) && num >= 0 && num <= den);

    if (r.reported_percentage !== "") {
      const pct = Number(r.reported_percentage);
      assert.ok(pct >= 0 && pct <= 100);
      const calc = (num / den) * 100;
      assert.ok(
        Math.abs(calc - pct) <= 0.25,
        `Unexpected rounding diff on ${r.pilot_record_id}: calc=${calc}, pct=${pct}`
      );
    }

    // Complete provenance
    assert.equal(r.source_report_name, PILOT_PDF_META.source_report_name);
    assert.ok(r.source_table_ref.startsWith("Table "));
    assert.ok(Number(r.pdf_page) > 0);
    assert.ok(r.printed_page.length > 0);
    assert.equal(r.extraction_method, "pdf_table_verified");

    // Unique v2 natural key
    assert.ok(!seenKeys.has(r.natural_key_v2), `Duplicate key ${r.natural_key_v2}`);
    seenKeys.add(r.natural_key_v2);
  }
});

test("cross-table duplicates, zero denominators, and unexplained asterisks are quarantined", () => {
  const quarantine = readCsvObjects(
    path.join(PROCESSED_DIR, "pilot_2023_quarantine.csv")
  );
  const crossTableDups = quarantine.filter((r) =>
    r.blocking_flags.includes("DUPLICATE_NATURAL_KEY_CROSS_TABLE")
  );
  const zeroDen = quarantine.filter((r) =>
    r.blocking_flags.includes("ZERO_DENOMINATOR")
  );
  const asterisks = quarantine.filter((r) =>
    r.blocking_flags.includes("UNEXPLAINED_ASTERISK_FOOTNOTE")
  );

  // Table 5.2 National replicates 9 S. Typhi rows from Table 5.1
  assert.equal(crossTableDups.length, 9);
  // 5 explicit 0/0 cells across Tables 3.7, 5.1, and 5.2
  assert.equal(zeroDen.length, 5);
  // 5 cells marked '*' in Table 3.7 Cefazolin without printed footnote text
  assert.equal(asterisks.length, 5);
  // All quarantined rows remain unpublished
  assert.ok(quarantine.every((r) => r.is_published === "false"));
  assert.ok(quarantine.every((r) => r.publication_eligible === "false"));
});

test("multi-year Table 3.7 preserves actual data years 2017–2023", () => {
  const validated = readCsvObjects(
    path.join(PROCESSED_DIR, "pilot_2023_validated.csv")
  );
  const t37Years = new Set(
    validated
      .filter((r) => r.source_table_ref === "Table 3.7")
      .map((r) => r.surveillance_year)
  );
  assert.deepEqual(
    [...t37Years].sort(),
    ["2017", "2018", "2019", "2020", "2021", "2022", "2023"]
  );
});

test("Colistin from Table 4.1 is tagged explicitly as intermediate (not resistant)", () => {
  const validated = readCsvObjects(
    path.join(PROCESSED_DIR, "pilot_2023_validated.csv")
  );
  const colistinRows = validated.filter((r) => r.antibiotic_code === "colistin");
  assert.equal(colistinRows.length, 4);
  assert.ok(
    colistinRows.every((r) => r.reported_measure_type === "intermediate")
  );
  assert.ok(colistinRows.every((r) => r.number_resistant === ""));
  assert.ok(colistinRows.every((r) => r.reported_resistance_pct === ""));
});
