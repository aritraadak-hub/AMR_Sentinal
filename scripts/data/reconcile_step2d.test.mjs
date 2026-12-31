import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import {
  DEFAULT_SQL_OUT,
  DEFAULT_SUMMARY_OUT,
  generateStep2DSql,
  reconcileStep2D,
} from "./reconcile_step2d.mjs";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const REPO_ROOT = path.resolve(__dirname, "..", "..");
const SCRIPT_PATH = path.join(__dirname, "reconcile_step2d.mjs");
const VERIFY_SQL_PATH = path.join(
  REPO_ROOT,
  "supabase/verification/post_step2d_import_verify.sql"
);

test("Step 2D: reconciles 551 validated + 61 quarantined = 612 exact rows and 805 combined pool", () => {
  const { summary } = reconcileStep2D();
  assert.equal(summary.validationPassed, true);
  assert.equal(summary.errorCount, 0);
  assert.equal(summary.reconciliation.step2cValidated, 551);
  assert.equal(summary.reconciliation.step2cQuarantined, 61);
  assert.equal(summary.reconciliation.step2cAccountedTotal, 612);
  assert.deepEqual(summary.reconciliation.byTable, {
    "Table 3.10": 173,
    "Table 3.11": 172,
    "Table 7.3": 192,
    "Table 7.9": 14,
  });
  assert.deepEqual(summary.quarantineReconciliation.exactVennBreakdown, {
    pct_diff_gt_1pp: 3,
    pct_suppressed_in_source: 32,
    "pct_suppressed_in_source + zero_denominator": 12,
    zero_denominator: 14,
  });
  assert.equal(
    summary.combinedVerifiedUnpublishedPool.totalUniqueVerifiedObservations,
    805
  );
  assert.deepEqual(summary.combinedVerifiedUnpublishedPool.byMeasureType, {
    resistant: 90,
    susceptible: 711,
    intermediate: 4,
    non_susceptible: 0,
  });
});

test("Step 2D: rejects duplicates, missing values, missing source refs, polarity leaks, and quarantined rows", () => {
  const base = reconcileStep2D().validated;

  // Duplicate key + ID
  const dup = [base[0], { ...base[0] }];
  const dupRes = reconcileStep2D({ validatedRowsOverride: dup }).summary;
  assert.equal(dupRes.validationPassed, false);
  assert.equal(dupRes.integrityChecks.duplicateKeyCount, 1);

  // Missing reported percentage
  const missingPct = [{ ...base[0], reported_percentage: "" }];
  const missingRes = reconcileStep2D({ validatedRowsOverride: missingPct }).summary;
  assert.equal(missingRes.integrityChecks.missingFieldCount, 1);

  // Missing source reference
  const missingRef = [{ ...base[0], source_row_ref: "" }];
  const refRes = reconcileStep2D({ validatedRowsOverride: missingRef }).summary;
  assert.equal(refRes.integrityChecks.missingSourceRefCount, 1);

  // Polarity leak (S converted to R or resistance column populated)
  const badPol = [{ ...base[0], reported_measure_type: "resistant", number_resistant: "10" }];
  const polRes = reconcileStep2D({ validatedRowsOverride: badPol }).summary;
  assert.equal(polRes.integrityChecks.polarityViolationCount, 1);

  // Unpublished flag violation
  const badPub = [{ ...base[0], is_published: "true" }];
  const pubRes = reconcileStep2D({ validatedRowsOverride: badPub }).summary;
  assert.equal(pubRes.integrityChecks.publishFlagViolationCount, 1);
});

test("Step 2D: draft SQL & summary match disk byte-for-byte with verbatim % S and hardened assertions", () => {
  const reconciled = reconcileStep2D();
  const sql = generateStep2DSql(reconciled);
  const onDiskSql = fs.readFileSync(DEFAULT_SQL_OUT, "utf8");
  const onDiskSummary = fs.readFileSync(DEFAULT_SUMMARY_OUT, "utf8");

  assert.equal(onDiskSql, sql);
  assert.equal(onDiskSummary, `${JSON.stringify(reconciled.summary, null, 2)}\n`);
  assert.ok(sql.includes("\nBEGIN;\n"));
  assert.ok(sql.trimEnd().endsWith("COMMIT;"));
  assert.equal(
    (sql.match(/INSERT INTO public\.resistance_observations/g) ?? []).length,
    551
  );
  assert.ok(sql.includes("v_t310 <> 173"));
  assert.ok(sql.includes("v_t311 <> 172"));
  assert.ok(sql.includes("v_t73 <> 192"));
  assert.ok(sql.includes("v_t79 <> 14"));
  assert.ok(sql.includes("v_pdf_err_leaks > 0"));
  assert.ok(sql.includes("ro.reported_measure_type IS DISTINCT FROM 'susceptible'"));
  assert.ok(sql.includes("ro.is_published = true"));
  assert.ok(!sql.includes("'S2C-RC-358'") && !sql.includes("'S2C-RC-498'") && !sql.includes("'S2C-RC-529'"));
});

test("Step 2D: post-import verification SQL is strictly read-only SELECT queries", () => {
  const verifySql = fs.readFileSync(VERIFY_SQL_PATH, "utf8");
  // Strip SQL line comments before scanning for mutating keywords
  const codeOnly = verifySql.replace(/--.*$/gm, "");
  assert.doesNotMatch(
    codeOnly,
    /\b(INSERT|UPDATE|DELETE|DROP|ALTER|TRUNCATE|CREATE|GRANT|REVOKE)\b/i
  );
  for (const label of ["D1", "D2", "D3", "D4", "D5", "D6", "D7"]) {
    assert.ok(verifySql.includes(`-- ${label}:`), `Missing query ${label}`);
  }
});

test("Step 2D: --apply flag is strictly refused with non-zero exit code", () => {
  const res = spawnSync(process.execPath, [SCRIPT_PATH, "--apply"], {
    encoding: "utf8",
  });
  assert.notEqual(res.status, 0);
  assert.match(res.stderr, /REFUSED: Step 2D is strictly offline only/);
});
