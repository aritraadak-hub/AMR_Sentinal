import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import crypto from "node:crypto";
import { parseCsv } from "./clean_amr_india.mjs";
import { runPhase043Validation } from "./validate_phase043.mjs";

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

function sha256(filePath) {
  return crypto
    .createHash("sha256")
    .update(fs.readFileSync(filePath))
    .digest("hex");
}

function readCsvObjects(filePath) {
  const rows = parseCsv(fs.readFileSync(filePath, "utf8"));
  const h = rows[0];
  return rows.slice(1).map((cols) => {
    const o = {};
    h.forEach((k, i) => {
      o[k] = cols[i] ?? "";
    });
    return o;
  });
}

test("raw master dataset remains completely unmodified", () => {
  assert.equal(sha256(RAW_PATH), EXPECTED_RAW_SHA256);
});

test("phase 04.3 validation outputs are deterministic", () => {
  const tmp1 = fs.mkdtempSync(path.join(os.tmpdir(), "amr-043-1-"));
  const tmp2 = fs.mkdtempSync(path.join(os.tmpdir(), "amr-043-2-"));
  try {
    runPhase043Validation(tmp1);
    runPhase043Validation(tmp2);

    const files = [
      "amr_india_validated_ready.csv",
      "amr_india_quarantine.csv",
      "pdf_audit_2023_findings.csv",
    ];
    for (const f of files) {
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

test("every raw record is accounted for and none are published or auto-verified", () => {
  const rawRows = parseCsv(fs.readFileSync(RAW_PATH, "utf8")).slice(1);
  const ready = readCsvObjects(
    path.join(PROCESSED_DIR, "amr_india_validated_ready.csv")
  );
  const quarantine = readCsvObjects(
    path.join(PROCESSED_DIR, "amr_india_quarantine.csv")
  );

  assert.equal(ready.length, 0);
  assert.equal(ready.length + quarantine.length, rawRows.length);

  const seen = new Set();
  for (const r of quarantine) {
    const n = Number(r.raw_row_number);
    assert.ok(Number.isInteger(n) && n >= 2 && n <= rawRows.length + 1);
    assert.ok(!seen.has(n));
    seen.add(n);
    assert.equal(r.publication_eligible, "false");
    assert.equal(r.is_published, "false");
    assert.notEqual(r.data_quality_status, "verified");
    assert.ok(r.primary_root_cause.length > 0);
    assert.ok(r.suspected_measure_polarity.length > 0);
    assert.ok(r.source_pdf.length > 0);
    assert.ok(r.source_page.length > 0);
  }
  assert.equal(seen.size, rawRows.length);
});

test("pdf_audit_2023_findings.csv documents real confirmed source defects", () => {
  const findings = readCsvObjects(
    path.join(PROCESSED_DIR, "pdf_audit_2023_findings.csv")
  );
  assert.ok(findings.length >= 12);
  const confirmedRowNumbers = new Set(findings.map((f) => f.raw_row_number));
  assert.ok(confirmedRowNumbers.has("5707"));
  assert.ok(confirmedRowNumbers.has("6051"));
  assert.ok(confirmedRowNumbers.has("6527"));
  assert.ok(confirmedRowNumbers.has("6790"));
  assert.ok(confirmedRowNumbers.has("6794"));
  assert.ok(confirmedRowNumbers.has("6814"));

  const quarantine = readCsvObjects(
    path.join(PROCESSED_DIR, "amr_india_quarantine.csv")
  );
  const byRow = new Map(quarantine.map((r) => [r.raw_row_number, r]));
  for (const rowId of ["5707", "6051", "6527", "6790", "6794", "6814"]) {
    assert.equal(
      byRow.get(rowId)?.phase_04_03_status,
      "quarantined_pdf_verified_defect"
    );
  }
});

test("local PDF availability flags match actual 2023 report presence", () => {
  const quarantine = readCsvObjects(
    path.join(PROCESSED_DIR, "amr_india_quarantine.csv")
  );
  const localRows = quarantine.filter(
    (r) => r.source_pdf_available_locally === "true"
  );
  assert.equal(localRows.length, 1905);
  assert.ok(
    localRows.every(
      (r) => r.source_pdf === "1725536060_annual_report_2023.pdf"
    )
  );
});
