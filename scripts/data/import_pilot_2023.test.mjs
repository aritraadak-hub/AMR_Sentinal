import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { parseCsv } from "./clean_amr_india.mjs";
import {
  generateStagedSqlBundle,
  runPilotImportCli,
  validateAndPreparePilotImport,
} from "./import_pilot_2023.mjs";

const REPO_ROOT = path.resolve(import.meta.dirname, "..", "..");
const PROCESSED = path.join(REPO_ROOT, "data", "processed");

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

test("verified reference metadata matches authoritative values without invented codes", () => {
  const orgs = readCsvObjects(
    path.join(PROCESSED, "pilot_2023_organisms_reference.csv")
  );
  const abxs = readCsvObjects(
    path.join(PROCESSED, "pilot_2023_antibiotics_reference.csv")
  );

  const byOrg = new Map(orgs.map((r) => [r.code, r]));
  assert.equal(byOrg.get("salmonella-paratyphi-a")?.ncbi_taxon_id, "54388");
  assert.equal(byOrg.get("salmonella-typhi")?.ncbi_taxon_id, "90370");
  assert.equal(byOrg.get("acinetobacter-baumannii")?.ncbi_taxon_id, "470");
  assert.equal(byOrg.get("klebsiella-pneumoniae")?.ncbi_taxon_id, "573");

  const byAbx = new Map(abxs.map((r) => [r.code, r]));
  assert.equal(byAbx.get("cefazolin")?.atc_code, "J01DB04");
  assert.equal(byAbx.get("cefazolin")?.aware_category, "access");
  assert.equal(byAbx.get("cefazolin")?.who_essential, "true");

  assert.equal(byAbx.get("cefixime")?.atc_code, "J01DD08");
  assert.equal(byAbx.get("cefixime")?.aware_category, "watch");
  assert.equal(byAbx.get("cefixime")?.who_essential, "true");

  assert.equal(byAbx.get("minocycline")?.atc_code, "J01AA08");
  // Route-dependent AWaRe MUST stay empty (NULL) rather than misleadingly forced
  assert.equal(byAbx.get("minocycline")?.aware_category, "");

  assert.equal(byAbx.get("ofloxacin")?.atc_code, "J01MA01");
  assert.equal(byAbx.get("ofloxacin")?.aware_category, "watch");
  assert.equal(byAbx.get("ofloxacin")?.who_essential, "true");

  assert.equal(byAbx.get("pefloxacin")?.atc_code, "J01MA03");
  assert.equal(byAbx.get("pefloxacin")?.aware_category, "watch");
  assert.equal(byAbx.get("pefloxacin")?.who_essential, "false");
});

test("dry-run mode is default and blocks --apply live writes", () => {
  const summary = runPilotImportCli([]);
  assert.equal(summary.mode, "dry_run");
  assert.equal(summary.liveWritePerformed, false);
  assert.equal(summary.totalInput, 164);
  assert.equal(summary.readyCount, 164);
  assert.equal(summary.duplicateCount, 0);
  assert.equal(summary.errorCount, 0);
  assert.equal(summary.allUnpublished, true);
  assert.equal(summary.allIneligible, true);
  assert.equal(summary.allPending, true);

  assert.throws(() => runPilotImportCli(["--apply"]), /disabled in Phase 04\.5/);
});

test("duplicate detection catches injected duplicate natural keys", () => {
  const rows = readCsvObjects(path.join(PROCESSED, "pilot_2023_validated.csv"));
  const withDup = [...rows, { ...rows[0] }];
  const res = validateAndPreparePilotImport({ rowsOverride: withDup });
  assert.equal(res.totalInput, 165);
  assert.equal(res.readyCount, 164);
  assert.equal(res.duplicateCount, 1);
  assert.equal(res.errorCount, 0);
});

test("FK and safety validation reject bad measure polarity or publish flags", () => {
  const rows = readCsvObjects(path.join(PROCESSED, "pilot_2023_validated.csv"));
  const tampered = [
    { ...rows[0], number_resistant: "10" },
    { ...rows[1], is_published: "true" },
    { ...rows[2], organism_code: "unknown-org" },
  ];
  const res = validateAndPreparePilotImport({ rowsOverride: tampered });
  assert.equal(res.readyCount, 0);
  assert.equal(res.errorCount, 3);
});

test("staged SQL bundle is atomic, idempotent, deterministic, and strictly unpublished", () => {
  const prepared = validateAndPreparePilotImport();
  const sql = generateStagedSqlBundle(prepared);
  const committedSql = fs.readFileSync(
    path.join(PROCESSED, "pilot_2023_staged_import.sql"),
    "utf8"
  );
  assert.equal(sql, committedSql);
  assert.ok(sql.includes("BEGIN;"));
  assert.ok(sql.includes("COMMIT;"));
  assert.ok(sql.includes("ON CONFLICT DO NOTHING;"));
  assert.ok(sql.includes("Expected exactly 164 staged rows"));
  assert.equal((sql.match(/INSERT INTO public\.resistance_observations/g) || []).length, 164);
  assert.ok(sql.includes("FILTER (WHERE ro.is_published = true)"));
  assert.ok(sql.includes("FILTER (WHERE ro.publication_eligible = true)"));
  assert.ok(sql.includes("FILTER (WHERE ro.data_quality_status <> 'pending')"));
  assert.ok(
    sql.includes(
      "FILTER (WHERE ro.reported_measure_type <> 'resistant' AND (ro.number_resistant IS NOT NULL OR ro.reported_resistance_pct IS NOT NULL))"
    )
  );
  assert.ok(!sql.includes("FILTER (WHERE is_published = true)"));
  assert.ok(!sql.includes("true,\n  'pending'"));
  // Generated columns must never appear in INSERT column list
  assert.ok(!/INSERT INTO public\.resistance_observations[\s\S]*?\bderived_reported_percentage\b[\s\S]*?SELECT/.test(sql));
});

test("migration 0005 verification SQL exists and uses rollback for negative tests", () => {
  const verifyPath = path.join(
    REPO_ROOT,
    "supabase",
    "verification",
    "verify_migration_0005.sql"
  );
  const sql = fs.readFileSync(verifyPath, "utf8");
  assert.ok(sql.includes("obs_measure_polarity_isolation"));
  assert.ok(sql.includes("obs_publication_gate"));
  assert.ok(sql.includes("uidx_resistance_observations_v2_natural_key"));
  assert.ok(sql.includes("BEGIN;"));
  assert.ok(sql.includes("ROLLBACK;"));
});
