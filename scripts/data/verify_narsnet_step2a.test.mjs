import test from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import path from "node:path";
import { fileURLToPath } from "node:url";
import {
  buildStep2ANarsnetOutputs,
  renderStep2AFiles,
} from "./verify_narsnet_step2a.mjs";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const SCRIPT_PATH = path.join(__dirname, "verify_narsnet_step2a.mjs");

test("Step 2A: raw CSV and 3 PDF SHA-256 hashes match and row accounting is exact", () => {
  const { validated, quarantined, summary } = buildStep2ANarsnetOutputs();
  assert.equal(summary.rawFilesModified, false);
  assert.equal(summary.liveDatabaseTouched, false);
  assert.equal(summary.susceptibilityConvertedToResistance, false);
  assert.equal(summary.totals.rawNarsnetRows, 649);
  assert.equal(summary.totals.step1ReadyCandidates, 92);
  assert.equal(summary.totals.pdfCellsExactMatch, 92);
  assert.equal(validated.length, 90);
  assert.equal(quarantined.length, 2);
  assert.equal(validated.length + quarantined.length, 92);
  assert.equal(summary.totals.duplicateNaturalKeys, 0);
});

test("Step 2A: all 90 staged records preserve resistant polarity, valid counts, and unpublished pending flags", () => {
  const { validated } = buildStep2ANarsnetOutputs();
  const keys = new Set();

  for (const r of validated) {
    assert.equal(r.reported_measure_type, "resistant");
    assert.equal(r.data_quality_status, "pending");
    assert.equal(r.publication_eligible, false);
    assert.equal(r.is_published, false);
    assert.equal(r.pdf_visual_check, "exact_pdf_match");
    assert.equal(r.extraction_method, "pdf_table_verified");
    assert.equal(r.number_resistant, r.reported_numerator);
    assert.equal(r.reported_resistance_pct, r.reported_percentage);
    assert.ok(r.number_tested > 0);
    assert.ok(r.number_resistant >= 0 && r.number_resistant <= r.number_tested);
    assert.ok(r.pct_difference_pp <= 0.25);
    assert.ok(r.pdf_page > 0);
    assert.ok(r.printed_page.length > 0);
    assert.ok(r.source_table_ref.startsWith("Table "));
    assert.ok(r.source_row_ref.includes("#p"));
    assert.ok(!keys.has(r.natural_key_v2), `Duplicate key: ${r.natural_key_v2}`);
    keys.add(r.natural_key_v2);
  }
});

test("Step 2A: 2019 Table 6 Nitrofurantoin conflicting pair is quarantined and excluded from validated", () => {
  const { validated, quarantined } = buildStep2ANarsnetOutputs();

  const leaked = validated.filter(
    (r) =>
      r.surveillance_year === 2019 &&
      r.source_table_ref === "Table 6" &&
      r.antibiotic_code === "nitrofurantoin"
  );
  assert.equal(leaked.length, 0);

  assert.equal(quarantined.length, 2);
  const lines = quarantined.map((q) => q.raw_csv_line).sort((a, b) => a - b);
  assert.deepEqual(lines, [381, 384]);
  for (const q of quarantined) {
    assert.equal(q.disposition, "quarantined_source_discrepancy");
    assert.equal(q.is_published, false);
    assert.equal(q.publication_eligible, false);
    assert.match(q.blocking_reason, /source_internal_composite_discrepancy/);
  }
});

test("Step 2A: reference check flags pilot vs new metadata without inventing external codes", () => {
  const { referenceRows, summary } = buildStep2ANarsnetOutputs();
  assert.equal(summary.referenceGaps.newDataSources, 1);
  assert.equal(summary.referenceGaps.newOrganisms, 2);
  assert.equal(summary.referenceGaps.existingOrganisms, 0);
  assert.equal(summary.referenceGaps.existingAntibiotics, 10);
  assert.equal(summary.referenceGaps.newAntibiotics, 10);

  for (const row of referenceRows) {
    assert.equal(row.is_published, false);
    assert.equal(row.atc_code, "");
    assert.equal(row.aware_category, "");
    assert.equal(row.who_essential, "");
    assert.equal(row.ncbi_taxon_id, "");
  }
});

test("Step 2A: outputs are byte-identical across repeated runs", () => {
  const first = renderStep2AFiles(buildStep2ANarsnetOutputs());
  const second = renderStep2AFiles(buildStep2ANarsnetOutputs());
  assert.equal(first.validatedCsv, second.validatedCsv);
  assert.equal(first.quarantineCsv, second.quarantineCsv);
  assert.equal(first.referenceCheckCsv, second.referenceCheckCsv);
  assert.equal(first.summaryJson, second.summaryJson);
});

test("Step 2A: --apply flag is strictly refused with non-zero exit code", () => {
  const res = spawnSync(process.execPath, [SCRIPT_PATH, "--apply"], {
    encoding: "utf8",
  });
  assert.notEqual(res.status, 0);
  assert.match(res.stderr, /REFUSED: Step 2A is strictly offline dry-run only/);
});
