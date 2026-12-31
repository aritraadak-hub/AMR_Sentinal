import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import {
  buildStep2COutputs,
  generateStep2CSql,
} from "./verify_and_stage_step2c.mjs";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const REPO_ROOT = path.resolve(__dirname, "..", "..");
const SCRIPT_PATH = path.join(__dirname, "verify_and_stage_step2c.mjs");

test("Step 2C: raw hashes unchanged, exact row accounting, and zero overlap with pilot 2023", () => {
  const { validated, quarantined, summary } = buildStep2COutputs();
  assert.equal(summary.rawFilesModified, false);
  assert.equal(summary.liveDatabaseTouched, false);
  assert.equal(summary.susceptibilityConvertedToResistance, false);
  assert.equal(summary.totals.rc2023Total, 598);
  assert.equal(summary.totals.trendsLatest2023Total, 14);
  assert.equal(validated.length + quarantined.length, 612);
  assert.equal(summary.totals.duplicateNaturalKeys, 0);
  assert.equal(summary.totals.pilot2023KeyOverlap, 0);
});

test("Step 2C: strict susceptible polarity isolation and unpublished pending flags", () => {
  const { validated, summary } = buildStep2COutputs();
  assert.equal(summary.totals.allSusceptible, true);
  assert.equal(summary.totals.allResistanceColsBlank, true);
  assert.equal(summary.totals.allPendingUnpublishedIneligible, true);

  for (const r of validated) {
    assert.equal(r.reported_measure_type, "susceptible");
    assert.equal(r.number_resistant, "");
    assert.equal(r.reported_resistance_pct, "");
    assert.equal(r.is_published, false);
    assert.equal(r.publication_eligible, false);
    assert.equal(r.data_quality_status, "pending");
    assert.equal(r.pdf_match, "exact_pdf_match");
    assert.ok(r.number_tested > 0);
    assert.ok(r.reported_numerator >= 0 && r.reported_numerator <= r.number_tested);
    assert.ok(r.pdf_page > 0 && r.printed_page.length > 0);
    assert.ok(r.source_table_ref.startsWith("Table "));
  }
});

test("Step 2C: reference metadata has valid parent hierarchy for MRSA and no invented codes", () => {
  const { orgRefs, abxRefs } = buildStep2COutputs();
  const mrsa = orgRefs.find((o) => o.code === "mrsa");
  assert.ok(mrsa);
  assert.equal(mrsa.is_phenotype_subset, "true");
  assert.equal(mrsa.parent_organism_code, "staphylococcus-aureus");
  assert.equal(mrsa.ncbi_taxon_id, "");

  const byAbx = Object.fromEntries(abxRefs.map((a) => [a.code, a]));
  assert.equal(byAbx.oxacillin.atc_code, "J01CF04");
  assert.equal(byAbx.tetracycline.atc_code, "J01AA07");
  assert.equal(byAbx.tigecycline.atc_code, "J01AA12");
  assert.equal(byAbx.tigecycline.aware_category, "reserve");
  assert.equal(byAbx.vancomycin.atc_code, "J01XA01");
  assert.equal(byAbx.vancomycin.aware_category, "watch");
});

test("Step 2C: generated draft SQL matches disk, is transactional, alias-safe, and excludes quarantined rows", () => {
  const outputs = buildStep2COutputs();
  const sql = generateStep2CSql(outputs);
  const onDisk = fs.readFileSync(
    path.join(REPO_ROOT, "data", "processed", "step2c_2023_staged_import.sql"),
    "utf8"
  );
  assert.equal(onDisk, sql);
  assert.ok(sql.includes("\nBEGIN;\n"));
  assert.ok(sql.trimEnd().endsWith("COMMIT;"));
  assert.equal(
    (sql.match(/INSERT INTO public\.resistance_observations/g) ?? []).length,
    outputs.validated.length
  );
  assert.ok(sql.includes("ro.is_published = true"));
  assert.ok(sql.includes("ro.publication_eligible = true"));
  assert.ok(sql.includes("ro.data_quality_status <> 'pending'"));
  assert.ok(sql.includes("ro.reported_measure_type IS DISTINCT FROM 'susceptible'"));
  assert.ok(sql.includes("parent_organism_id"));
});

test("Step 2C: --apply flag is strictly refused with non-zero exit code", () => {
  const res = spawnSync(process.execPath, [SCRIPT_PATH, "--apply"], {
    encoding: "utf8",
  });
  assert.notEqual(res.status, 0);
  assert.match(res.stderr, /REFUSED: Step 2C is strictly offline only/);
});
