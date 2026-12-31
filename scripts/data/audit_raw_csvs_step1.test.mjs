import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { describe, it } from "node:test";
import { TARGET_CSVS, parseCsv, runStep1Audit } from "./audit_raw_csvs_step1.mjs";

const SUMMARY_PATH = path.join(process.cwd(), "data", "processed", "step1_raw_csv_audit_summary.json");

describe("Step 1 offline audit of 7 remaining raw CSV datasets", () => {
  it("parses quoted commas and escaped quotes per RFC 4180", () => {
    const { headers, records } = parseCsv(
      'name,flags\n"AIIMS, New Delhi","a,""b"",c"\n'
    );
    assert.deepEqual(headers, ["name", "flags"]);
    assert.deepEqual(records, [{ name: "AIIMS, New Delhi", flags: 'a,"b",c' }]);
  });

  it("accounts for every row across all 7 CSVs with zero modifications or conversions", () => {
    const result = runStep1Audit();
    assert.equal(result.rawFilesModified, false);
    assert.equal(result.liveDatabaseTouched, false);
    assert.equal(result.susceptibilityConvertedToResistance, false);
    assert.equal(result.totals.totalFiles, TARGET_CSVS.length);

    let summed = 0;
    for (const filename of TARGET_CSVS) {
      const f = result.files[filename];
      assert.ok(f, `Missing audit for ${filename}`);
      assert.equal(
        f.classification.ready_candidate +
          f.classification.needs_source_verification +
          f.classification.quarantined,
        f.rows
      );
      summed += f.rows;
    }
    assert.equal(summed, result.totals.totalRows);
    assert.equal(
      result.totals.ready_candidate +
        result.totals.needs_source_verification +
        result.totals.quarantined,
      result.totals.totalRows
    );
  });

  it("matches persisted deterministic summary JSON exactly", () => {
    assert.ok(fs.existsSync(SUMMARY_PATH), "step1_raw_csv_audit_summary.json must exist");
    const persisted = JSON.parse(fs.readFileSync(SUMMARY_PATH, "utf8"));
    const fresh = runStep1Audit();
    assert.deepEqual(persisted, fresh);
  });

  it("quarantines corrupt NARS-Net rows and flags missing provenance in unsourced CSVs", () => {
    const result = runStep1Audit();
    assert.ok(result.files["narsnet_trends.csv"].corruptInSource > 0);
    assert.equal(result.files["amr_data_real.csv"].classification.ready_candidate, 0);
    assert.equal(result.files["consolidated_amr_its_data.csv"].classification.ready_candidate, 0);
    assert.equal(result.files["amr_data_geocoded.csv"].classification.ready_candidate, 0);
    assert.equal(result.files["hospital_locations.csv"].classification.ready_candidate, 0);
  });
});
