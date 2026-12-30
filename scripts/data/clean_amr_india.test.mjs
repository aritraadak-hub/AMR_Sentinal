import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import crypto from "node:crypto";
import { parseCsv, processMasterDataset } from "./clean_amr_india.mjs";

const REPO_ROOT = path.resolve(import.meta.dirname, "..", "..");
const RAW_PATH = path.join(
  REPO_ROOT,
  "data",
  "raw",
  "amr_india_master_2017_2024.csv"
);
const PROCESSED_DIR = path.join(REPO_ROOT, "data", "processed");

const EXPECTED_RAW_SHA256 =
  "d12e4a5af60be1ef7b216330ecdaef81fdf3d4fd4681f9964f973d0906e4a80f";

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

function sha256File(filePath) {
  return crypto
    .createHash("sha256")
    .update(fs.readFileSync(filePath))
    .digest("hex");
}

test("raw dataset remains completely unmodified (SHA-256 match)", () => {
  assert.equal(sha256File(RAW_PATH), EXPECTED_RAW_SHA256);
});

test("deterministic reproducible outputs across repeated runs", () => {
  const tmp1 = fs.mkdtempSync(path.join(os.tmpdir(), "amr-clean-1-"));
  const tmp2 = fs.mkdtempSync(path.join(os.tmpdir(), "amr-clean-2-"));
  try {
    processMasterDataset(RAW_PATH, tmp1);
    processMasterDataset(RAW_PATH, tmp2);

    const files = [
      "amr_india_master_cleaned.csv",
      "amr_india_master_review.csv",
      "organism_reference.csv",
      "antibiotic_reference.csv",
      "source_reference.csv",
    ];
    for (const f of files) {
      assert.equal(
        sha256File(path.join(tmp1, f)),
        sha256File(path.join(tmp2, f)),
        `Output file ${f} is not deterministic`
      );
      assert.equal(
        sha256File(path.join(tmp1, f)),
        sha256File(path.join(PROCESSED_DIR, f)),
        `Committed processed file ${f} differs from fresh run`
      );
    }
  } finally {
    fs.rmSync(tmp1, { recursive: true, force: true });
    fs.rmSync(tmp2, { recursive: true, force: true });
  }
});

test("complete record accounting and traceability (zero dropped or duplicated rows)", () => {
  const rawRows = parseCsv(fs.readFileSync(RAW_PATH, "utf8")).slice(1);
  const cleaned = readCsvObjects(
    path.join(PROCESSED_DIR, "amr_india_master_cleaned.csv")
  );
  const review = readCsvObjects(
    path.join(PROCESSED_DIR, "amr_india_master_review.csv")
  );

  assert.equal(cleaned.length + review.length, rawRows.length);

  const seenRows = new Set();
  for (const r of [...cleaned, ...review]) {
    const n = Number(r.raw_row_number);
    assert.ok(Number.isInteger(n) && n >= 2 && n <= rawRows.length + 1);
    assert.ok(!seenRows.has(n), `Duplicate raw_row_number ${n}`);
    seenRows.add(n);
    assert.ok(r.source_pdf.length > 0);
    assert.ok(r.source_page.length > 0);
    assert.ok(r.source_row_ref.includes(`row${n}`));
    assert.equal(r.data_quality_status, "pending");
    assert.equal(r.is_published, "false");
  }
  assert.equal(seenRows.size, rawRows.length);
});

test("cleaned dataset satisfies PostgreSQL schema constraints and FK integrity", () => {
  const cleaned = readCsvObjects(
    path.join(PROCESSED_DIR, "amr_india_master_cleaned.csv")
  );
  const orgRef = readCsvObjects(
    path.join(PROCESSED_DIR, "organism_reference.csv")
  );
  const abxRef = readCsvObjects(
    path.join(PROCESSED_DIR, "antibiotic_reference.csv")
  );
  const srcRef = readCsvObjects(
    path.join(PROCESSED_DIR, "source_reference.csv")
  );

  const validOrgCodes = new Set(orgRef.map((r) => r.code));
  const validAbxCodes = new Set(abxRef.map((r) => r.code));
  const validDatasetSlugs = new Set(srcRef.map((r) => r.dataset_slug));
  const naturalKeys = new Set();

  for (const r of cleaned) {
    assert.equal(r.record_disposition, "clean_candidate");
    assert.equal(r.blocking_flags, "");
    assert.equal(r.country_iso3, "IND");
    assert.ok(validOrgCodes.has(r.organism_code), `Bad organism code ${r.organism_code}`);
    assert.ok(validAbxCodes.has(r.antibiotic_code), `Bad antibiotic code ${r.antibiotic_code}`);
    assert.ok(validDatasetSlugs.has(r.dataset_slug), `Bad dataset slug ${r.dataset_slug}`);

    const yr = Number(r.surveillance_year);
    assert.ok(Number.isInteger(yr) && yr >= 1900 && yr <= 2100);
    assert.notEqual(r.original_year, "2017-18");

    assert.ok(!naturalKeys.has(r.natural_key), `Duplicate natural key ${r.natural_key}`);
    naturalKeys.add(r.natural_key);

    if (r.number_tested !== "") {
      const nt = Number(r.number_tested);
      assert.ok(Number.isInteger(nt) && nt > 0);
      assert.notEqual(r.number_resistant, "");
      const nr = Number(r.number_resistant);
      assert.ok(Number.isInteger(nr) && nr >= 0 && nr <= nt);
    } else {
      assert.equal(r.number_resistant, "");
      assert.notEqual(r.reported_resistance_pct, "");
    }

    if (r.reported_resistance_pct !== "") {
      const pct = Number(r.reported_resistance_pct);
      assert.ok(Number.isFinite(pct) && pct >= 0 && pct <= 100);
    }
  }
});

test("reference CSVs preserve raw label totals", () => {
  const orgRef = readCsvObjects(
    path.join(PROCESSED_DIR, "organism_reference.csv")
  );
  const abxRef = readCsvObjects(
    path.join(PROCESSED_DIR, "antibiotic_reference.csv")
  );
  const srcRef = readCsvObjects(
    path.join(PROCESSED_DIR, "source_reference.csv")
  );

  const orgSum = orgRef.reduce((s, r) => s + Number(r.raw_record_count), 0);
  const abxSum = abxRef.reduce((s, r) => s + Number(r.raw_record_count), 0);
  const srcSum = srcRef.reduce((s, r) => s + Number(r.raw_record_count), 0);

  // 9,289 total - 902 blank organism labels = 8,387 mapped organism records
  assert.equal(orgSum, 9289 - 902);
  assert.equal(abxSum, 9289);
  assert.equal(srcSum, 9289);
  assert.equal(srcRef.length, 8);
});
