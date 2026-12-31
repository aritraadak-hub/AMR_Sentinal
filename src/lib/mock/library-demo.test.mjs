import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  DEMO_DATASETS,
  DEMO_RESEARCH_RECORDS,
  filterDatasets,
  filterResearchRecords,
  formatLibraryCitation,
} from "./library-demo.ts";

describe("Offline Dataset Library demo catalog & filters", () => {
  it("keeps all synthetic dataset fixtures explicitly unpublished and labelled", () => {
    for (const ds of DEMO_DATASETS) {
      assert.equal(ds.isPublished, false);
      assert.equal(ds.syntheticDemo, true);
    }
  });

  it("filters datasets by search, source type, scope, validation status, and measure", () => {
    const emptyFilters = {
      query: "",
      sourceType: "",
      scope: "",
      validationStatus: "",
      measure: "",
    };

    assert.equal(filterDatasets(DEMO_DATASETS, emptyFilters).length, 4);
    assert.equal(
      filterDatasets(DEMO_DATASETS, { ...emptyFilters, measure: "NS" }).length,
      1
    );
    assert.equal(
      filterDatasets(DEMO_DATASETS, { ...emptyFilters, scope: "subnational" })
        .length,
      2
    );
    assert.equal(
      filterDatasets(DEMO_DATASETS, {
        ...emptyFilters,
        validationStatus: "passed_with_warnings",
      }).length,
      1
    );
    assert.equal(
      filterDatasets(DEMO_DATASETS, { ...emptyFilters, query: "Gamma" }).length,
      1
    );
    assert.equal(
      filterDatasets(DEMO_DATASETS, { ...emptyFilters, query: "nonexistent-xyz" })
        .length,
      0
    );
  });
});

describe("Offline Research Library templates & citations", () => {
  it("filters research templates cleanly including unspecified year", () => {
    const emptyFilters = {
      query: "",
      category: "",
      year: "",
      documentType: "",
    };

    assert.equal(filterResearchRecords(DEMO_RESEARCH_RECORDS, emptyFilters).length, 4);
    assert.equal(
      filterResearchRecords(DEMO_RESEARCH_RECORDS, {
        ...emptyFilters,
        category: "surveillance_guideline",
      }).length,
      2
    );
    assert.equal(
      filterResearchRecords(DEMO_RESEARCH_RECORDS, {
        ...emptyFilters,
        year: "unspecified",
      }).length,
      1
    );
    assert.equal(
      filterResearchRecords(DEMO_RESEARCH_RECORDS, {
        ...emptyFilters,
        query: "nomenclature",
      }).length,
      1
    );
  });

  it("generates honest template citations with ZERO fabricated DOIs, URLs, or authors", () => {
    for (const rec of DEMO_RESEARCH_RECORDS) {
      assert.equal(rec.syntheticTemplate, true);
      for (const fmt of ["apa", "bibtex", "plainText"]) {
        const citation = formatLibraryCitation(rec, fmt);
        assert.match(citation, /Synthetic template entry/);
        assert.doesNotMatch(citation, /https?:\/\/|10\.\d{4}\/|et al\.|Journal of/i);
      }
    }
    const noYear = DEMO_RESEARCH_RECORDS.find((r) => r.year === null);
    assert.match(formatLibraryCitation(noYear, "apa"), /\(n\.d\.\)/);
  });
});
