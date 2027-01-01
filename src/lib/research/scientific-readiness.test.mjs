import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  BIAS_AND_LIMITATIONS,
  PRJEB107017_ASSEMBLIES,
  REPRODUCIBILITY_REQUIREMENTS,
  RESEARCH_SECTIONS_CATALOG,
  SUITABLE_EVALUATION_METRICS,
  VARIABLE_AUDIT,
  VERIFIED_EXPERIMENTS,
} from "./scientific-readiness.ts";

describe("Scientific readiness & honest evidence registry", () => {
  it("contains exactly 26 unique PRJEB107017 contig-level assembly records", () => {
    assert.equal(PRJEB107017_ASSEMBLIES.length, 26);
    const assemblies = new Set(PRJEB107017_ASSEMBLIES.map((r) => r.assembly));
    const bioSamples = new Set(PRJEB107017_ASSEMBLIES.map((r) => r.bioSample));
    assert.equal(assemblies.size, 26);
    assert.equal(bioSamples.size, 26);
    for (const row of PRJEB107017_ASSEMBLIES) {
      assert.equal(row.level, "Contig");
      assert.ok(row.assembly.startsWith("GCA_"));
      assert.ok(row.bioSample.startsWith("SAMEA"));
      assert.ok(row.wgs.length > 0);
      assert.ok(row.taxonomy.length > 0);
    }
  });

  it("keeps VERIFIED_EXPERIMENTS strictly empty until real runs are archived", () => {
    assert.equal(VERIFIED_EXPERIMENTS.length, 0);
  });

  it("marks every prespecified evaluation metric as not_evaluated", () => {
    assert.ok(SUITABLE_EVALUATION_METRICS.length >= 5);
    for (const spec of SUITABLE_EVALUATION_METRICS) {
      assert.equal(spec.status, "not_evaluated");
    }
  });

  it("covers all 9 requested research sections with explicit evidence layers", () => {
    assert.equal(RESEARCH_SECTIONS_CATALOG.length, 9);
    const numbers = RESEARCH_SECTIONS_CATALOG.map((s) => s.number);
    assert.deepEqual(numbers, ["01", "02", "03", "04", "05", "06", "07", "08", "09"]);
    assert.ok(VARIABLE_AUDIT.some((v) => v.domain === "Environmental" && v.status === "missing"));
    assert.ok(BIAS_AND_LIMITATIONS.some((b) => b.severity === "High"));
    assert.ok(REPRODUCIBILITY_REQUIREMENTS.some((r) => r.currentState === "implemented"));
  });
});
