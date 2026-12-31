/**
 * AMR Sentinel — Step 1 Offline Audit of the 7 Remaining Raw CSV Datasets
 *
 * Strictly read-only on data/raw/. Zero live Supabase writes.
 * Never converts susceptibility (% S) into resistance (% R).
 * Never fabricates missing values or coerces NULL to 0.
 *
 * Usage:
 *   node scripts/data/audit_raw_csvs_step1.mjs
 */

import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

const ROOT = process.cwd();
const RAW_DIR = path.join(ROOT, "data", "raw");
const PROCESSED_DIR = path.join(ROOT, "data", "processed");
const OUTPUT_JSON = path.join(PROCESSED_DIR, "step1_raw_csv_audit_summary.json");

export const TARGET_CSVS = [
  "amr_trends.csv",
  "amr_rc_trends.csv",
  "narsnet_trends.csv",
  "amr_data_geocoded.csv",
  "amr_data_real.csv",
  "consolidated_amr_its_data.csv",
  "hospital_locations.csv",
];

/** Proper RFC 4180 CSV parser supporting quoted fields, embedded commas & quotes. */
export function parseCsv(text) {
  const clean = text.replace(/^\uFEFF/, "");
  const rows = [];
  let row = [];
  let field = "";
  let inQuotes = false;

  for (let i = 0; i < clean.length; i++) {
    const ch = clean[i];
    const next = clean[i + 1];

    if (inQuotes) {
      if (ch === '"' && next === '"') {
        field += '"';
        i++;
      } else if (ch === '"') {
        inQuotes = false;
      } else {
        field += ch;
      }
    } else if (ch === '"') {
      inQuotes = true;
    } else if (ch === ",") {
      row.push(field);
      field = "";
    } else if (ch === "\r" && next === "\n") {
      row.push(field);
      rows.push(row);
      row = [];
      field = "";
      i++;
    } else if (ch === "\n" || ch === "\r") {
      row.push(field);
      rows.push(row);
      row = [];
      field = "";
    } else {
      field += ch;
    }
  }

  if (field.length > 0 || row.length > 0) {
    row.push(field);
    rows.push(row);
  }

  if (rows.length === 0) return { headers: [], records: [] };
  const headers = rows[0].map((h) => h.trim());
  const records = [];
  for (let r = 1; r < rows.length; r++) {
    const vals = rows[r];
    if (vals.length === 1 && vals[0].trim() === "") continue;
    const obj = {};
    for (let c = 0; c < headers.length; c++) {
      obj[headers[c]] = vals[c] === undefined ? "" : vals[c].trim();
    }
    records.push(obj);
  }
  return { headers, records };
}

function sha256File(filePath) {
  const hash = crypto.createHash("sha256");
  hash.update(fs.readFileSync(filePath));
  return hash.digest("hex");
}

function parseNum(raw) {
  if (raw === undefined || raw === null || String(raw).trim() === "") return null;
  const num = Number(raw);
  return Number.isFinite(num) ? num : NaN;
}

function listLocalPdfBasenames() {
  return new Set(
    fs
      .readdirSync(RAW_DIR)
      .filter((name) => name.toLowerCase().endsWith(".pdf"))
      .map((name) => name.toLowerCase())
  );
}

function urlBasename(rawUrl) {
  if (!rawUrl) return null;
  try {
    const u = new URL(rawUrl);
    const parts = u.pathname.split("/").filter(Boolean);
    return parts.length > 0 ? decodeURIComponent(parts[parts.length - 1]).toLowerCase() : null;
  } catch {
    return null;
  }
}

function increment(map, key) {
  map[key] = (map[key] ?? 0) + 1;
}

function auditSourcedTrendCsv(filename, records, measureType, keyCols, localPdfs, options = {}) {
  const stats = {
    rows: records.length,
    measureType,
    hasCountsBoth: 0,
    missingTested: 0,
    missingNumerator: 0,
    missingReportedPct: 0,
    missingSourceUrl: 0,
    missingSourceTable: 0,
    invalidNumeric: 0,
    negativeCount: 0,
    numeratorGtTested: 0,
    zeroDenominator: 0,
    pctOutOfRange: 0,
    diffGt025pp: 0,
    diffGt100pp: 0,
    corruptInSource: 0,
    numeratorNotPrinted: 0,
    pctSuppressedInSource: 0,
    smallSampleLt30: 0,
    panelChangedFlagged: 0,
    sourceReportYears: {},
    uniqueNaturalKeysWithoutReportYear: 0,
    duplicateGroupsWithoutReportYear: 0,
    duplicateRowsWithoutReportYear: 0,
    duplicateGroupsWithReportYear: 0,
    referencedPdfs: {},
    localPdfMatchedRows: 0,
    localPdfMissingRows: 0,
    classification: {
      ready_candidate: 0,
      needs_source_verification: 0,
      quarantined: 0,
    },
    reasonCounts: {},
  };

  const withReportCounts = new Map();
  const withoutReportCounts = new Map();
  const maxReportYearByKey = new Map();

  for (const r of records) {
    const fullKey = [...keyCols.map((c) => (r[c] ?? "").toLowerCase()), r.source_report_year ?? ""].join("|");
    const coreKey = keyCols.map((c) => (r[c] ?? "").toLowerCase()).join("|");
    withReportCounts.set(fullKey, (withReportCounts.get(fullKey) ?? 0) + 1);
    withoutReportCounts.set(coreKey, (withoutReportCounts.get(coreKey) ?? 0) + 1);
    const ry = Number(r.source_report_year) || 0;
    if (!maxReportYearByKey.has(coreKey) || ry > maxReportYearByKey.get(coreKey)) {
      maxReportYearByKey.set(coreKey, ry);
    }
  }

  stats.uniqueNaturalKeysWithoutReportYear = withoutReportCounts.size;
  for (const count of withoutReportCounts.values()) {
    if (count > 1) {
      stats.duplicateGroupsWithoutReportYear += 1;
      stats.duplicateRowsWithoutReportYear += count;
    }
  }
  for (const count of withReportCounts.values()) {
    if (count > 1) stats.duplicateGroupsWithReportYear += 1;
  }

  for (const r of records) {
    const reasons = [];
    const tested = parseNum(r.tested_n);
    const numerator = parseNum(options.numeratorCol ? r[options.numeratorCol] : "");
    const reportedPct = parseNum(
      r.reported_pct !== "" ? r.reported_pct : options.pctCol ? r[options.pctCol] : ""
    );
    const flags = (r.flags ?? "").toLowerCase();
    const numStatus = (r.numerator_status ?? "").toLowerCase();
    const ry = r.source_report_year || "unknown";
    increment(stats.sourceReportYears, ry);

    const pdfName = urlBasename(r.source_url);
    if (pdfName) {
      const present = localPdfs.has(pdfName);
      if (!stats.referencedPdfs[pdfName]) {
        stats.referencedPdfs[pdfName] = { rows: 0, localPresent: present };
      }
      stats.referencedPdfs[pdfName].rows += 1;
      if (present) stats.localPdfMatchedRows += 1;
      else stats.localPdfMissingRows += 1;
    }

    if (!r.source_url) {
      stats.missingSourceUrl += 1;
      reasons.push("missing_source_url");
    }
    if (!r.source_table) {
      stats.missingSourceTable += 1;
      reasons.push("missing_source_table");
    }
    if (tested === null) stats.missingTested += 1;
    if (numerator === null) stats.missingNumerator += 1;
    if (reportedPct === null) stats.missingReportedPct += 1;
    if (tested !== null && numerator !== null) stats.hasCountsBoth += 1;

    if (Number.isNaN(tested) || Number.isNaN(numerator) || Number.isNaN(reportedPct)) {
      stats.invalidNumeric += 1;
      reasons.push("invalid_numeric");
    }
    if ((tested !== null && tested < 0) || (numerator !== null && numerator < 0)) {
      stats.negativeCount += 1;
      reasons.push("negative_count");
    }
    if (tested === 0) {
      stats.zeroDenominator += 1;
      reasons.push("zero_denominator");
    }
    if (tested !== null && tested > 0 && tested < 30) {
      stats.smallSampleLt30 += 1;
    }
    if (tested !== null && numerator !== null && !Number.isNaN(tested) && !Number.isNaN(numerator) && numerator > tested) {
      stats.numeratorGtTested += 1;
      reasons.push("numerator_gt_tested");
    }
    if (reportedPct !== null && !Number.isNaN(reportedPct) && (reportedPct < 0 || reportedPct > 100)) {
      stats.pctOutOfRange += 1;
      reasons.push("pct_out_of_range");
    }

    let diff = null;
    if (tested !== null && numerator !== null && tested > 0 && numerator >= 0 && numerator <= tested && reportedPct !== null && !Number.isNaN(reportedPct)) {
      const computed = (numerator / tested) * 100;
      diff = Math.abs(reportedPct - computed);
      if (diff > 1.0) {
        stats.diffGt100pp += 1;
        reasons.push("pct_diff_gt_1pp");
      } else if (diff > 0.25) {
        stats.diffGt025pp += 1;
        reasons.push("pct_diff_025_to_1pp");
      }
    }

    if (numStatus === "corrupt_in_source" || flags.includes("corrupt_in_source")) {
      stats.corruptInSource += 1;
      reasons.push("corrupt_in_source");
    }
    if (numStatus === "not_printed_in_source" || flags.includes("numerator_not_printed_in_source")) {
      stats.numeratorNotPrinted += 1;
      reasons.push("numerator_not_printed_in_source");
    }
    if (flags.includes("pct_suppressed_in_source")) {
      stats.pctSuppressedInSource += 1;
      reasons.push("pct_suppressed_in_source");
    }
    if (flags.includes("panel_changed")) {
      stats.panelChangedFlagged += 1;
    }

    const fullKey = [...keyCols.map((c) => (r[c] ?? "").toLowerCase()), r.source_report_year ?? ""].join("|");
    const coreKey = keyCols.map((c) => (r[c] ?? "").toLowerCase()).join("|");
    const isExactDup = withReportCounts.get(fullKey) > 1;
    const isOlderEdition = (Number(r.source_report_year) || 0) < (maxReportYearByKey.get(coreKey) ?? 0);

    if (isExactDup) reasons.push("duplicate_exact_key");
    if (isOlderEdition) reasons.push("superseded_by_newer_edition");

    const hardQuarantine =
      reasons.includes("invalid_numeric") ||
      reasons.includes("negative_count") ||
      reasons.includes("zero_denominator") ||
      reasons.includes("numerator_gt_tested") ||
      reasons.includes("pct_out_of_range") ||
      reasons.includes("pct_diff_gt_1pp") ||
      reasons.includes("corrupt_in_source") ||
      reasons.includes("duplicate_exact_key") ||
      reasons.includes("superseded_by_newer_edition");

    const needsVerify =
      !hardQuarantine &&
      (reasons.includes("missing_source_url") ||
        reasons.includes("missing_source_table") ||
        reasons.includes("pct_diff_025_to_1pp") ||
        reasons.includes("numerator_not_printed_in_source") ||
        reasons.includes("pct_suppressed_in_source") ||
        !pdfName ||
        !localPdfs.has(pdfName));

    let bucket;
    if (hardQuarantine) bucket = "quarantined";
    else if (needsVerify) bucket = "needs_source_verification";
    else bucket = "ready_candidate";

    stats.classification[bucket] += 1;
    if (reasons.length === 0 && bucket === "needs_source_verification") {
      increment(stats.reasonCounts, "source_pdf_not_local");
    } else {
      for (const reason of reasons) increment(stats.reasonCounts, reason);
    }
  }

  return stats;
}

function auditGeocodedCsv(records) {
  const keys = new Map();
  let dupGroups = 0;
  let invalidCoords = 0;
  let pctGt100 = 0;
  let numGtTested = 0;
  let diffGt1pp = 0;
  let diff025to1pp = 0;
  let missingCounts = 0;

  for (const r of records) {
    const k = [r.Year, r.Center_Name, r.Pathogen, r.Antibiotic].map((x) => (x ?? "").toLowerCase()).join("|");
    keys.set(k, (keys.get(k) ?? 0) + 1);
    const lat = parseNum(r.Latitude);
    const lng = parseNum(r.Longitude);
    if (lat === null || lng === null || Number.isNaN(lat) || Number.isNaN(lng) || lat < -90 || lat > 90 || lng < -180 || lng > 180) {
      invalidCoords += 1;
    }
    const total = parseNum(r.Total_Isolates);
    const res = parseNum(r.Resistant_Isolates);
    const pct = parseNum(r.Resistance_Percentage);
    if (total === null || res === null) missingCounts += 1;
    if (total !== null && res !== null && res > total) numGtTested += 1;
    if (pct !== null && (pct < 0 || pct > 100)) pctGt100 += 1;
    if (total !== null && total > 0 && res !== null && pct !== null) {
      const diff = Math.abs(pct - (res / total) * 100);
      if (diff > 1.0) diffGt1pp += 1;
      else if (diff > 0.25) diff025to1pp += 1;
    }
  }
  for (const c of keys.values()) if (c > 1) dupGroups += 1;

  const quarantineCount = numGtTested + pctGt100 + diffGt1pp;
  return {
    rows: records.length,
    measureType: "resistant (claimed — NO source citation)",
    uniqueKeys: keys.size,
    duplicateGroups: dupGroups,
    invalidCoords,
    missingCounts,
    numeratorGtTested: numGtTested,
    pctOutOfRange: pctGt100,
    diffGt025to1pp: diff025to1pp,
    diffGt100pp: diffGt1pp,
    hasSourceUrl: false,
    hasSourceTable: false,
    classification: {
      ready_candidate: 0,
      needs_source_verification: Math.max(0, records.length - quarantineCount),
      quarantined: quarantineCount,
    },
    reasonCounts: {
      missing_source_provenance: records.length,
      ...(diffGt1pp ? { pct_diff_gt_1pp: diffGt1pp } : {}),
      ...(diff025to1pp ? { pct_diff_025_to_1pp: diff025to1pp } : {}),
      ...(numGtTested ? { numerator_gt_tested: numGtTested } : {}),
      ...(pctGt100 ? { pct_out_of_range: pctGt100 } : {}),
    },
  };
}

function auditRealSummaryCsv(records) {
  let pctOutOfRange = 0;
  let invalidCoords = 0;
  const keys = new Map();
  for (const r of records) {
    const k = [r.RC_Code, r.Center_Name, r.Pathogen, r.Antibiotic_Gene].map((x) => (x ?? "").toLowerCase()).join("|");
    keys.set(k, (keys.get(k) ?? 0) + 1);
    const pct = parseNum(r.Resistance_Percentage);
    if (pct === null || Number.isNaN(pct) || pct < 0 || pct > 100) pctOutOfRange += 1;
    const lat = parseNum(r.Latitude);
    const lng = parseNum(r.Longitude);
    if (lat === null || lng === null || lat < -90 || lat > 90 || lng < -180 || lng > 180) invalidCoords += 1;
  }
  let dupGroups = 0;
  for (const c of keys.values()) if (c > 1) dupGroups += 1;

  return {
    rows: records.length,
    measureType: "resistant (claimed — NO year, NO denominator, NO source citation)",
    uniqueKeys: keys.size,
    duplicateGroups: dupGroups,
    invalidCoords,
    pctOutOfRange,
    hasYear: false,
    hasDenominator: false,
    hasSourceUrl: false,
    classification: {
      ready_candidate: 0,
      needs_source_verification: 0,
      quarantined: records.length,
    },
    reasonCounts: {
      missing_surveillance_year: records.length,
      missing_denominator: records.length,
      missing_source_provenance: records.length,
      ...(dupGroups ? { duplicate_groups: dupGroups } : {}),
    },
  };
}

function auditConsolidatedItsCsv(records) {
  const keys = new Map();
  let pctOutOfRange = 0;
  for (const r of records) {
    const k = [r.Year, r.Pathogen, r.Antibiotic].map((x) => (x ?? "").toLowerCase()).join("|");
    keys.set(k, (keys.get(k) ?? 0) + 1);
    const pct = parseNum(r.Resistance_Pct);
    if (pct === null || Number.isNaN(pct) || pct < 0 || pct > 100) pctOutOfRange += 1;
  }
  let dupGroups = 0;
  let dupRows = 0;
  for (const c of keys.values()) {
    if (c > 1) {
      dupGroups += 1;
      dupRows += c;
    }
  }
  return {
    rows: records.length,
    measureType: "resistant (claimed — generic Source label only, NO denominator)",
    uniqueKeys: keys.size,
    duplicateGroups: dupGroups,
    duplicateRows: dupRows,
    pctOutOfRange,
    hasDenominator: false,
    hasSourceUrl: false,
    classification: {
      ready_candidate: 0,
      needs_source_verification: 0,
      quarantined: records.length,
    },
    reasonCounts: {
      missing_denominator: records.length,
      missing_source_provenance: records.length,
      conflicting_duplicate_keys: dupRows,
    },
  };
}

function auditHospitalLocationsCsv(records) {
  let invalidCoords = 0;
  const names = new Map();
  for (const r of records) {
    const n = (r.Center_Name ?? "").toLowerCase();
    names.set(n, (names.get(n) ?? 0) + 1);
    const lat = parseNum(r.Latitude);
    const lng = parseNum(r.Longitude);
    if (lat === null || lng === null || lat < -90 || lat > 90 || lng < -180 || lng > 180) invalidCoords += 1;
  }
  let dupNames = 0;
  for (const c of names.values()) if (c > 1) dupNames += 1;

  return {
    rows: records.length,
    measureType: "reference_geocoding_only (NOT surveillance observations)",
    uniqueCenters: names.size,
    duplicateCenters: dupNames,
    invalidCoords,
    hasSourceUrl: false,
    classification: {
      ready_candidate: 0,
      needs_source_verification: records.length - invalidCoords,
      quarantined: invalidCoords,
    },
    reasonCounts: {
      non_observation_reference_table: records.length,
      missing_source_provenance: records.length,
    },
  };
}

function loadJsonRowCount(filename) {
  const full = path.join(RAW_DIR, filename);
  if (!fs.existsSync(full)) return null;
  const parsed = JSON.parse(fs.readFileSync(full, "utf8"));
  return Array.isArray(parsed) ? parsed.length : null;
}

export function runStep1Audit() {
  const localPdfs = listLocalPdfBasenames();
  const files = {};

  for (const filename of TARGET_CSVS) {
    const fullPath = path.join(RAW_DIR, filename);
    const rawText = fs.readFileSync(fullPath, "utf8");
    const { headers, records } = parseCsv(rawText);
    const sha256 = sha256File(fullPath);

    let audit;
    if (filename === "amr_trends.csv") {
      audit = auditSourcedTrendCsv(filename, records, "susceptible", ["organism", "antibiotic", "year"], localPdfs, {
        numeratorCol: "susceptible_n",
        pctCol: "susceptible_pct",
      });
      audit.pairedJsonRows = loadJsonRowCount("amr_trends.json");
    } else if (filename === "amr_rc_trends.csv") {
      audit = auditSourcedTrendCsv(
        filename,
        records,
        "susceptible",
        ["organism", "regional_centre", "antibiotic", "year"],
        localPdfs,
        { numeratorCol: "susceptible_n", pctCol: "susceptible_pct" }
      );
      audit.pairedJsonRows = loadJsonRowCount("amr_rc_trends.json");
    } else if (filename === "narsnet_trends.csv") {
      audit = auditSourcedTrendCsv(
        filename,
        records,
        "resistant",
        ["network", "organism", "antibiotic", "specimen", "year"],
        localPdfs,
        { numeratorCol: "resistant_n", pctCol: "resistant_pct" }
      );
      audit.pairedJsonRows = loadJsonRowCount("narsnet_trends.json");
    } else if (filename === "amr_data_geocoded.csv") {
      audit = auditGeocodedCsv(records);
    } else if (filename === "amr_data_real.csv") {
      audit = auditRealSummaryCsv(records);
    } else if (filename === "consolidated_amr_its_data.csv") {
      audit = auditConsolidatedItsCsv(records);
    } else if (filename === "hospital_locations.csv") {
      audit = auditHospitalLocationsCsv(records);
    }

    // Strict row-accounting invariant check
    const sumBuckets =
      audit.classification.ready_candidate +
      audit.classification.needs_source_verification +
      audit.classification.quarantined;
    if (sumBuckets !== records.length) {
      throw new Error(`Row accounting mismatch in ${filename}: ${sumBuckets} != ${records.length}`);
    }

    files[filename] = {
      sha256,
      headers,
      ...audit,
    };
  }

  const narsnetReport = JSON.parse(fs.readFileSync(path.join(RAW_DIR, "narsnet_extraction_report.json"), "utf8"));
  const rcReport = JSON.parse(fs.readFileSync(path.join(RAW_DIR, "rc_extraction_report.json"), "utf8"));
  const trendsReport = JSON.parse(fs.readFileSync(path.join(RAW_DIR, "extraction_report.json"), "utf8"));

  const totals = {
    totalFiles: TARGET_CSVS.length,
    totalRows: 0,
    ready_candidate: 0,
    needs_source_verification: 0,
    quarantined: 0,
  };
  for (const info of Object.values(files)) {
    totals.totalRows += info.rows;
    totals.ready_candidate += info.classification.ready_candidate;
    totals.needs_source_verification += info.classification.needs_source_verification;
    totals.quarantined += info.classification.quarantined;
  }

  return {
    step: "Step 1 — Offline Audit of 7 Remaining Raw CSV Datasets",
    rawFilesModified: false,
    liveDatabaseTouched: false,
    susceptibilityConvertedToResistance: false,
    localPdfCount: localPdfs.size,
    totals,
    metadataReportCrossCheck: {
      extraction_report_total_rows: trendsReport.total_rows ?? null,
      extraction_report_failed: Array.isArray(trendsReport.failed) ? trendsReport.failed.length : trendsReport.failed ?? null,
      rc_extraction_report_total_rows: rcReport.total_rows ?? null,
      rc_extraction_report_failed: Array.isArray(rcReport.failed) ? rcReport.failed.length : rcReport.failed ?? null,
      narsnet_extraction_report_total_rows: narsnetReport.total_rows ?? null,
      narsnet_corrupt_numerators: Array.isArray(narsnetReport.corrupt_numerators)
        ? narsnetReport.corrupt_numerators.length
        : narsnetReport.corrupt_numerators ?? null,
      narsnet_failed: Array.isArray(narsnetReport.failed) ? narsnetReport.failed.length : narsnetReport.failed ?? null,
    },
    files,
  };
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  const result = runStep1Audit();
  fs.writeFileSync(OUTPUT_JSON, JSON.stringify(result, null, 2) + "\n", "utf8");
  console.log("WROTE:", OUTPUT_JSON);
  console.log("TOTALS:", JSON.stringify(result.totals));
  for (const [name, info] of Object.entries(result.files)) {
    console.log(`${name}: rows=${info.rows} ready=${info.classification.ready_candidate} verify=${info.classification.needs_source_verification} quarantine=${info.classification.quarantined}`);
  }
}
