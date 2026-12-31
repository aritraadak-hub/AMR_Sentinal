import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import {
  DEFAULT_SQL_OUT,
  generateStep2AStagedSql,
  validateAndPrepareStep2ASql,
} from "./stage_narsnet_step2a_sql.mjs";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const SCRIPT_PATH = path.join(__dirname, "stage_narsnet_step2a_sql.mjs");

test("Step 2A-SQL: reference metadata uses verified NCBI/WHO codes without inventing ambiguous values", () => {
  const prepared = validateAndPrepareStep2ASql();
  assert.equal(prepared.errorCount, 0);
  assert.equal(prepared.orgRefCount, 2);
  assert.equal(prepared.abxRefCount, 20);

  const byOrg = Object.fromEntries(prepared.orgRefs.map((o) => [o.code, o]));
  assert.equal(byOrg["escherichia-coli"].ncbi_taxon_id, "562");
  assert.equal(byOrg["staphylococcus-aureus"].ncbi_taxon_id, "1280");
  assert.equal(byOrg["escherichia-coli"].who_priority_tier, "");
  assert.equal(byOrg["staphylococcus-aureus"].who_priority_tier, "");

  const byAbx = Object.fromEntries(prepared.abxRefs.map((a) => [a.code, a]));
  assert.equal(byAbx.cefoxitin.atc_code, "J01DC01");
  assert.equal(byAbx.cefuroxime.atc_code, "J01DC02");
  assert.equal(byAbx.clindamycin.atc_code, "J01FF01");
  assert.equal(byAbx.doxycycline.atc_code, "J01AA02");
  assert.equal(byAbx.erythromycin.atc_code, "J01FA01");
  assert.equal(byAbx.erythromycin.who_essential, ""); // nuanced EML status kept NULL
  assert.equal(byAbx.fosfomycin.atc_code, "J01XX01");
  assert.equal(byAbx.fosfomycin.aware_category, ""); // route-dependent kept NULL
  assert.equal(byAbx.fosfomycin.who_essential, ""); // route-dependent kept NULL
  assert.equal(byAbx.gentamicin.atc_code, "J01GB03");
  assert.equal(byAbx.linezolid.atc_code, "J01XX08");
  assert.equal(byAbx.linezolid.aware_category, "reserve");
  assert.equal(byAbx.nitrofurantoin.atc_code, "J01XE01");
  assert.equal(byAbx.teicoplanin.atc_code, "J01XA02");

  // Reused pilot antibiotics remain NULL (never silently overwritten)
  const pilotReused = prepared.abxRefs.filter((a) => a.in_pilot_2023 === "true");
  assert.equal(pilotReused.length, 10);
  for (const a of pilotReused) {
    assert.equal(a.atc_code, "");
    assert.equal(a.aware_category, "");
    assert.equal(a.who_essential, "");
  }
});

test("Step 2A-SQL: prepares exactly 90 resistant-only observations and excludes 2 quarantined rows", () => {
  const prepared = validateAndPrepareStep2ASql();
  assert.equal(prepared.totalInput, 90);
  assert.equal(prepared.quarantineCount, 2);
  assert.equal(prepared.readyCount, 90);
  assert.equal(prepared.duplicateCount, 0);
  assert.equal(prepared.errorCount, 0);
  assert.deepEqual(prepared.perDataset, {
    "narsnet-india-annual-report-2019": 36,
    "narsnet-india-annual-report-2020": 24,
    "narsnet-india-annual-report-2021": 30,
  });

  for (const r of prepared.ready) {
    assert.equal(r.reported_measure_type, "resistant");
    assert.equal(r.number_resistant, r.reported_numerator);
    assert.equal(r.reported_resistance_pct, r.reported_percentage);
    assert.equal(r.is_published, "false");
    assert.equal(r.publication_eligible, "false");
    assert.equal(r.data_quality_status, "pending");
  }
});

test("Step 2A-SQL: rejects susceptible records, duplicate keys, bad counts, and publish flags", () => {
  const base = validateAndPrepareStep2ASql().ready;

  // Inject susceptible row (must never convert S -> R)
  const badPolarity = [{ ...base[0], step2a_record_id: "BAD-S", reported_measure_type: "susceptible" }];
  assert.equal(validateAndPrepareStep2ASql({ rowsOverride: badPolarity }).errorCount, 1);

  // Inject duplicate natural key
  const dup = [base[0], { ...base[0], step2a_record_id: "DUP-1" }];
  assert.equal(validateAndPrepareStep2ASql({ rowsOverride: dup }).duplicateCount, 1);

  // Inject numerator > denominator
  const badCount = [{ ...base[0], step2a_record_id: "BAD-N", reported_numerator: "999999", number_resistant: "999999" }];
  assert.equal(validateAndPrepareStep2ASql({ rowsOverride: badCount }).errorCount, 1);

  // Inject published flag
  const badPub = [{ ...base[0], step2a_record_id: "BAD-PUB", is_published: "true" }];
  assert.equal(validateAndPrepareStep2ASql({ rowsOverride: badPub }).errorCount, 1);

  // Inject quarantined Nitrofurantoin record ID
  const leaked = [{ ...base[0], step2a_record_id: "NARS2A-021" }];
  assert.equal(validateAndPrepareStep2ASql({ rowsOverride: leaked }).errorCount, 1);
});

test("Step 2A-SQL: generated SQL file is atomic, idempotent, alias-safe, deterministic, and matches disk", () => {
  const prepared = validateAndPrepareStep2ASql();
  const sql = generateStep2AStagedSql(prepared);
  const sqlAgain = generateStep2AStagedSql(prepared);
  assert.equal(sql, sqlAgain);

  assert.ok(sql.startsWith("-- ==="));
  assert.ok(sql.includes("\nBEGIN;\n"));
  assert.ok(sql.trimEnd().endsWith("COMMIT;"));
  assert.equal((sql.match(/INSERT INTO public\.resistance_observations/g) ?? []).length, 90);
  assert.equal((sql.match(/INSERT INTO public\.datasets/g) ?? []).length, 3);
  assert.equal((sql.match(/INSERT INTO public\.organisms/g) ?? []).length, 2);
  assert.equal((sql.match(/INSERT INTO public\.antibiotics/g) ?? []).length, 20);
  assert.ok(sql.includes("ro.is_published = true"));
  assert.ok(sql.includes("ro.publication_eligible = true"));
  assert.ok(sql.includes("ro.data_quality_status <> 'pending'"));
  assert.ok(sql.includes("v_quarantined_leaks > 0"));
  assert.ok(!sql.includes("'NARS2A-021'") && !sql.includes("'NARS2A-038'"));
  assert.ok(!sql.includes("amr37.pdf#p29:Table 6:csvL381"));
  assert.ok(!sql.includes("amr37.pdf#p29:Table 6:csvL384"));

  // Persisted SQL file matches generator output byte-for-byte
  const onDisk = fs.readFileSync(DEFAULT_SQL_OUT, "utf8");
  assert.equal(onDisk, sql);
});

test("Step 2A-SQL: --apply flag is strictly refused with non-zero exit code", () => {
  const res = spawnSync(process.execPath, [SCRIPT_PATH, "--apply"], {
    encoding: "utf8",
  });
  assert.notEqual(res.status, 0);
  assert.match(res.stderr, /REFUSED: Step 2A-SQL is strictly offline only/);
});
