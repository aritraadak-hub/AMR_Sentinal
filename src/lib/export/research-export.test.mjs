import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  buildExportFilename,
  csvEscape,
  formatCitations,
  formatObservationsCsv,
  formatObservationsJson,
  formatTrendSeriesCsv,
  formatTrendSeriesJson,
} from "./research-export.ts";

const META = {
  viewName: "Resistance Explorer",
  syntheticDemo: true,
  measureType: "susceptible",
  measureCode: "S",
  measureLabel: "Susceptible (S)",
  filters: {
    region: "Demo Region North",
    yearStart: 2020,
    yearEnd: 2024,
    compareBy: "organism",
  },
  summary: {
    observationCount: 2,
    astCount: 18,
    numeratorCount: 12,
    weightedPct: 66.7,
    smallSampleRows: 1,
    nullOrInvalidRows: 1,
  },
  generatedAt: "2026-12-31T00:00:00.000Z",
};

const ROWS = [
  {
    id: "DEMO-S-001",
    year: 2024,
    region: "Demo Region, North",
    organism: '=SUM(A1:A2)',
    antibiotic: 'Agent "X"',
    measureType: "susceptible",
    testedCount: 18,
    numeratorCount: 12,
    percentage: 66.666,
  },
  {
    id: "DEMO-S-002",
    year: 2020,
    region: "Demo Region North",
    organism: "Demo Organism Delta",
    antibiotic: "Demo Agent 4",
    measureType: "susceptible",
    testedCount: null,
    numeratorCount: null,
    percentage: null,
  },
];

describe("Research export utilities (CSV / JSON / Citations)", () => {
  it("escapes commas, quotes, newlines and neutralizes CSV formula injection", () => {
    assert.equal(csvEscape("plain"), "plain");
    assert.equal(csvEscape("a,b"), '"a,b"');
    assert.equal(csvEscape('Agent "X"'), '"Agent ""X"""');
    assert.equal(csvEscape("=SUM(A1)"), "'=SUM(A1)");
    assert.equal(csvEscape("+1+2"), "'+1+2");
    assert.equal(csvEscape("@cmd"), "'@cmd");
    assert.equal(csvEscape(25.5), "25.5");
    assert.equal(csvEscape(null), "");
  });

  it("exports observation CSV preserving polarity, denominators, null values, and demo notes", () => {
    const csv = formatObservationsCsv(ROWS, META);
    assert.match(csv, /SYNTHETIC DEMO DATA ONLY/);
    assert.match(csv, /Susceptible \(S\) \(S\)/);
    assert.match(csv, /never computes resistance as 100 - % S/);
    assert.match(csv, /DEMO-S-001,2024,"Demo Region, North",'=SUM\(A1:A2\),"Agent ""X""",susceptible,S,12,18,66\.7,true,valid,synthetic_demo/);
    assert.match(csv, /DEMO-S-002,2020,Demo Region North,Demo Organism Delta,Demo Agent 4,susceptible,S,,,,false,null_or_invalid,synthetic_demo/);
  });

  it("exports observation JSON with strict null preservation and methodology notes", () => {
    const parsed = JSON.parse(formatObservationsJson(ROWS, META));
    assert.equal(parsed.metadata.syntheticDemo, true);
    assert.equal(parsed.metadata.measureCode, "S");
    assert.equal(parsed.metadata.summary.uniqueIsolates, null);
    assert.ok(parsed.metadata.methodologyNotes.length >= 5);
    assert.equal(parsed.records[0].smallSampleFlag, true);
    assert.equal(parsed.records[1].testedAstCount, null);
    assert.equal(parsed.records[1].percentage, null);
    assert.equal(parsed.records[1].denominatorStatus, "null_or_invalid");
  });

  it("exports trend CSV and JSON preserving missing-year null gaps", () => {
    const series = [
      {
        id: "gamma",
        label: "Demo Organism Gamma",
        points: [
          { year: 2021, pct: 74.2, astCount: 200, numeratorCount: 148, observationCount: 4, smallSampleRows: 0 },
          { year: 2022, pct: null, astCount: 0, numeratorCount: 0, observationCount: 0, smallSampleRows: 0 },
        ],
      },
    ];
    const csv = formatTrendSeriesCsv(series, { ...META, viewName: "Trend Analysis" });
    assert.match(csv, /organism,Demo Organism Gamma,2022,susceptible,S,,,0,,0,synthetic_demo/);

    const json = JSON.parse(formatTrendSeriesJson(series, { ...META, viewName: "Trend Analysis" }));
    assert.equal(json.series[0].points[1].weightedPercentage, null);
    assert.equal(json.series[0].points[1].testedAstCount, null);
  });

  it("generates APA, BibTeX, and plain-text citations using ONLY available metadata", () => {
    const bundle = formatCitations(META);
    for (const text of [bundle.apa, bundle.bibtex, bundle.plainText]) {
      assert.match(text, /AMR Sentinel/);
      assert.match(text, /Susceptible \(S\)/);
      assert.match(text, /Synthetic demonstration data/);
      assert.doesNotMatch(text, /https?:\/\/|10\.\d{4}\/|et al\.|Journal of/i);
    }
    assert.match(bundle.bibtex, /^@misc\{amr_sentinel_resistance_explorer_s_2026,/);
  });

  it("builds safe deterministic export filenames", () => {
    assert.equal(
      buildExportFilename("Trend Analysis", "NS", "csv", true, "2026-12-31T00:00:00.000Z"),
      "amr-sentinel-trend-analysis-ns-demo-2026-12-31.csv"
    );
  });
});
