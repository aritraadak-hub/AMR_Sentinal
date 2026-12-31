/**
 * AMR Sentinel — Real-Data Step 2C: Verify & Offline-Stage Additional 2023 ICMR-AMRSN % S Data
 *
 * Audits & cross-checks against verbatim transcriptions of
 * `data/raw/1725536060_annual_report_2023.pdf` (SHA-256 verified):
 *   - All 598 rows for report_year=2023 from `data/raw/amr_rc_trends.csv`
 *     (537 Step 1 ready candidates + 61 Step 1 excluded rows)
 *     across Tables 3.10 (E. coli), 3.11 (K. pneumoniae), and 7.3 (S. aureus).
 *   - All 14 latest-edition 2023 ready candidates from `data/raw/amr_trends.csv`
 *     from Table 7.9 (MRSA, 2017–2023).
 *
 * Offline DRY-RUN ONLY:
 *   - NEVER writes to live Supabase
 *   - NEVER modifies data/raw/ or frozen migrations 0001–0005
 *   - NEVER converts susceptibility (% S) into resistance (% R)
 *   - Keeps ALL records data_quality_status='pending', publication_eligible=false,
 *     is_published=false.
 *   - Refuses --apply and --live flags.
 */

import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { parseCsv } from "./audit_raw_csvs_step1.mjs";
import {
  MISSING_REPORTS_METADATA,
  REPORT_2023_META,
  T310_ABX,
  T310_ROWS,
  T311_ROWS,
  T73_ABX,
  T73_ROWS,
  T79_MRSA_YEARS,
} from "./step2c_2023_source_tables.mjs";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const REPO_ROOT = path.resolve(__dirname, "..", "..");

export const EXPECTED_RAW_HASHES_2C = {
  "data/raw/amr_rc_trends.csv":
    "9ab36d94b936dcfc1701b9c1579cf53f4582d1e303479209083ea46a39d2db4b",
  "data/raw/amr_trends.csv":
    "0bdf50c5e9b15d01961e1f1bc52beb2a37e00b911c4e3a142b7f6761270e9860",
  "data/raw/1725536060_annual_report_2023.pdf":
    "09c5afde7a7d1401d275993f60e97ae4b5f12630ba29497331429fa09430dbdc",
};

const DATASET_SLUG = "icmr-amrsn-annual-report-2023";
const DATA_SOURCE_CODE = "icmr-amrsn";

const ORG_MAP = {
  "Escherichia coli": "escherichia-coli",
  "Klebsiella pneumoniae": "klebsiella-pneumoniae",
  "Staphylococcus aureus": "staphylococcus-aureus",
  MRSA: "mrsa",
};

const ABX_CODE_MAP = {
  cotrimoxazole: "trimethoprim-sulfamethoxazole",
};

const ABX_NAME_MAP = {
  amikacin: "Amikacin",
  cefotaxime: "Cefotaxime",
  cefoxitin: "Cefoxitin",
  ceftazidime: "Ceftazidime",
  ciprofloxacin: "Ciprofloxacin",
  clindamycin: "Clindamycin",
  ertapenem: "Ertapenem",
  erythromycin: "Erythromycin",
  imipenem: "Imipenem",
  levofloxacin: "Levofloxacin",
  linezolid: "Linezolid",
  meropenem: "Meropenem",
  oxacillin: "Oxacillin",
  "piperacillin-tazobactam": "Piperacillin-tazobactam",
  teicoplanin: "Teicoplanin",
  tetracycline: "Tetracycline",
  tigecycline: "Tigecycline",
  "trimethoprim-sulfamethoxazole": "Trimethoprim-sulfamethoxazole",
  vancomycin: "Vancomycin",
};

function sha256File(filePath) {
  return crypto.createHash("sha256").update(fs.readFileSync(filePath)).digest("hex");
}

function readCsvObjects(filePath) {
  return parseCsv(fs.readFileSync(filePath, "utf8")).records;
}

function round3(n) {
  return Math.round(n * 1000) / 1000;
}

function csvCell(value) {
  if (value === null || value === undefined) return "";
  const s = String(value);
  if (/[",\r\n]/.test(s)) return `"${s.replace(/"/g, '""')}"`;
  return s;
}

function toCsv(headers, rows) {
  const lines = [headers.join(",")];
  for (const row of rows) lines.push(headers.map((h) => csvCell(row[h])).join(","));
  return `${lines.join("\n")}\n`;
}

function sqlLit(value) {
  if (value === null || value === undefined || value === "") return "NULL";
  return `'${String(value).replace(/'/g, "''")}'`;
}

function sqlInt(value) {
  if (value === null || value === undefined || value === "") return "NULL";
  const n = Number(value);
  if (!Number.isInteger(n)) throw new Error(`Expected int SQL value, got: ${value}`);
  return String(n);
}

function sqlNum(value) {
  if (value === null || value === undefined || value === "") return "NULL";
  const n = Number(value);
  if (!Number.isFinite(n)) throw new Error(`Expected numeric SQL value, got: ${value}`);
  return String(n);
}

function sqlBool(value) {
  if (value === null || value === undefined || value === "") return "NULL";
  if (value === true || value === "true") return "true";
  if (value === false || value === "false") return "false";
  throw new Error(`Expected boolean SQL value, got: ${value}`);
}

function sqlTextArray(listStr) {
  const items = String(listStr || "")
    .split(/;|\s*,(?![^()]*\))/)
    .map((s) => s.trim())
    .filter(Boolean);
  if (items.length === 0) return "'{}'::text[]";
  return `ARRAY[${items.map(sqlLit).join(", ")}]::text[]`;
}

function lookupPdfCell(sourceTable, organism, regionalCentre, antibiotic, year) {
  if (sourceTable === "Table 3.10" && organism === "Escherichia coli") {
    const entry = T310_ROWS[regionalCentre];
    const idx = T310_ABX.indexOf(antibiotic);
    if (!entry || idx < 0) return null;
    const [num, den, pct] = entry.cells[idx];
    return { pdfPage: entry.pdfPage, printedPage: entry.printedPage, num, den, pct };
  }
  if (sourceTable === "Table 3.11" && organism === "Klebsiella pneumoniae") {
    const entry = T311_ROWS[regionalCentre];
    const idx = T310_ABX.indexOf(antibiotic);
    if (!entry || idx < 0) return null;
    const [num, den, pct] = entry.cells[idx];
    return { pdfPage: entry.pdfPage, printedPage: entry.printedPage, num, den, pct };
  }
  if (sourceTable === "Table 7.3" && organism === "Staphylococcus aureus") {
    const entry = T73_ROWS[regionalCentre];
    const idx = T73_ABX.indexOf(antibiotic);
    if (!entry || idx < 0) return null;
    const [num, den, pct] = entry.cells[idx];
    return { pdfPage: entry.pdfPage, printedPage: entry.printedPage, num, den, pct };
  }
  if (sourceTable === "Table 7.9" && organism === "MRSA") {
    const yrMap = T79_MRSA_YEARS[antibiotic];
    const triple = yrMap?.[Number(year)];
    if (!triple) return null;
    const [num, den, pct] = triple;
    return { pdfPage: 175, printedPage: "174", num, den, pct };
  }
  return null;
}

function buildNaturalKeyV2(row) {
  return [
    row.dataset_slug,
    row.country_iso3,
    row.organism_code,
    row.antibiotic_code,
    row.surveillance_year,
    row.period_start_year,
    row.period_end_year,
    row.reported_measure_type,
    row.specimen_scope,
    row.care_setting,
    row.subnational_region,
    row.age_group,
    row.stratification_label,
  ].join("|");
}

function canonicalAbx(raw) {
  const code = ABX_CODE_MAP[raw] ?? raw;
  const name = ABX_NAME_MAP[code];
  if (!name) throw new Error(`Unmapped antibiotic: ${raw} -> ${code}`);
  return { code, name };
}

export function buildStep2COutputs(repoRoot = REPO_ROOT) {
  const actualHashes = {};
  for (const [relPath, expected] of Object.entries(EXPECTED_RAW_HASHES_2C)) {
    const abs = path.join(repoRoot, relPath);
    if (!fs.existsSync(abs)) throw new Error(`Missing required file: ${relPath}`);
    const sha = sha256File(abs);
    actualHashes[relPath] = sha;
    if (sha !== expected) {
      throw new Error(`SHA-256 mismatch on ${relPath}: expected ${expected}, got ${sha}`);
    }
  }

  // Check missing 2022/2024 PDFs explicitly
  const missingReportStatus = MISSING_REPORTS_METADATA.map((m) => ({
    ...m,
    local_present: fs.existsSync(path.join(repoRoot, "data", "raw", m.expected_filename)),
  }));

  const orgRefs = readCsvObjects(path.join(repoRoot, "data/processed/step2c_organisms_reference.csv"));
  const abxRefs = readCsvObjects(path.join(repoRoot, "data/processed/step2c_antibiotics_reference.csv"));
  const validOrgCodes = new Set(orgRefs.map((r) => r.code));
  const validAbxCodes = new Set(abxRefs.map((r) => r.code));

  const rcAll = readCsvObjects(path.join(repoRoot, "data/raw/amr_rc_trends.csv"));
  const rc2023 = rcAll.filter((r) => r.source_report_year === "2023");

  const trAll = readCsvObjects(path.join(repoRoot, "data/raw/amr_trends.csv"));
  const maxReportYear = new Map();
  for (const r of trAll) {
    const k = `${r.organism}|${r.antibiotic}|${r.year}`.toLowerCase();
    const ry = Number(r.source_report_year) || 0;
    if (!maxReportYear.has(k) || ry > maxReportYear.get(k)) maxReportYear.set(k, ry);
  }
  const trLatest2023 = trAll.filter((r) => {
    const k = `${r.organism}|${r.antibiotic}|${r.year}`.toLowerCase();
    if (Number(r.source_report_year) !== maxReportYear.get(k)) return false;
    if (r.source_report_year !== "2023") return false;
    const tested = Number(r.tested_n);
    const sus = Number(r.susceptible_n);
    const rep = r.reported_pct === "" ? NaN : Number(r.reported_pct);
    const flags = (r.flags ?? "").toLowerCase();
    if (flags.includes("pct_suppressed_in_source") || !Number.isFinite(tested) || tested <= 0 || !Number.isFinite(sus) || sus < 0 || sus > tested || !Number.isFinite(rep)) {
      return false;
    }
    return Math.abs(rep - (sus / tested) * 100) <= 0.25;
  });

  const validated = [];
  const quarantined = [];
  const seenKeys = new Set();
  const tableStats = {};

  function bumpTable(table, organism, bucket) {
    const key = `${table}|${organism}`;
    if (!tableStats[key]) {
      tableStats[key] = { table, organism, total: 0, validated: 0, quarantined: 0 };
    }
    tableStats[key].total += 1;
    tableStats[key][bucket] += 1;
  }

  let seq = 1;

  // Sort deterministically
  const sortedRc2023 = [...rc2023].sort((a, b) =>
    `${a.source_table}|${a.organism}|${a.regional_centre}|${a.antibiotic}`.localeCompare(
      `${b.source_table}|${b.organism}|${b.regional_centre}|${b.antibiotic}`
    )
  );

  for (const r of sortedRc2023) {
    const orgCode = ORG_MAP[r.organism];
    const abx = canonicalAbx(r.antibiotic);
    if (!orgCode || !validOrgCodes.has(orgCode)) throw new Error(`Invalid organism: ${r.organism}`);
    if (!validAbxCodes.has(abx.code)) throw new Error(`Invalid antibiotic: ${abx.code}`);

    const pdfCell = lookupPdfCell(r.source_table, r.organism, r.regional_centre, r.antibiotic, r.year);
    if (!pdfCell) {
      throw new Error(`Missing PDF transcription for ${r.source_table} ${r.organism} ${r.regional_centre} ${r.antibiotic}`);
    }

    const tested = Number(r.tested_n);
    const sus = Number(r.susceptible_n);
    const repPct = r.reported_pct === "" ? null : Number(r.reported_pct);
    const flags = (r.flags ?? "");
    const flagsLower = flags.toLowerCase();

    const pdfMatches =
      pdfCell.num === sus &&
      pdfCell.den === tested &&
      ((pdfCell.pct === null && repPct === null) ||
        (pdfCell.pct !== null && repPct !== null && Math.abs(pdfCell.pct - repPct) < 1e-6));

    const reasons = [];
    if (tested === 0) reasons.push("zero_denominator");
    if (flagsLower.includes("pct_suppressed_in_source")) reasons.push("pct_suppressed_in_source");
    if (repPct === null && !reasons.includes("pct_suppressed_in_source")) reasons.push("missing_reported_pct");
    if (!pdfMatches) {
      reasons.push(
        `pdf_mismatch(csv=${sus}/${tested}@${repPct ?? "null"},pdf=${pdfCell.num}/${pdfCell.den}@${pdfCell.pct ?? "null"})`
      );
    }
    const derivedPct = tested > 0 ? round3((sus / tested) * 100) : null;
    const diffPp = derivedPct !== null && repPct !== null ? round3(Math.abs(repPct - derivedPct)) : null;
    if (diffPp !== null && diffPp > 1.0) reasons.push(`pct_diff_gt_1pp(${diffPp})`);
    else if (diffPp !== null && diffPp > 0.25) reasons.push(`pct_diff_025_to_1pp(${diffPp})`);

    const rec = {
      step2c_record_id: `S2C-RC-${String(seq++).padStart(3, "0")}`,
      source_csv: "amr_rc_trends.csv",
      disposition: reasons.length === 0 ? "step2c_validated" : "quarantined",
      dataset_slug: DATASET_SLUG,
      data_source_code: DATA_SOURCE_CODE,
      country_iso3: "IND",
      country_name: "India",
      organism_code: orgCode,
      organism_name: r.organism,
      antibiotic_code: abx.code,
      antibiotic_name: abx.name,
      raw_antibiotic_label: r.antibiotic,
      surveillance_year: Number(r.year),
      period_start_year: Number(r.year),
      period_end_year: Number(r.year),
      period_label: String(r.year),
      reported_measure_type: "susceptible",
      specimen_category: "",
      specimen_scope: "all_except_faeces_urine",
      care_setting: "all",
      subnational_region: r.regional_centre,
      age_group: "",
      stratification_label: "",
      number_tested: tested,
      reported_numerator: sus,
      reported_percentage: repPct === null ? "" : repPct,
      derived_reported_percentage_preview: derivedPct === null ? "" : derivedPct,
      pct_difference_pp: diffPp === null ? "" : diffPp,
      number_resistant: "",
      reported_resistance_pct: "",
      data_quality_status: "pending",
      publication_eligible: false,
      is_published: false,
      pdf_match: pdfMatches ? "exact_pdf_match" : "mismatch",
      source_report_name: REPORT_2023_META.source_report_name,
      source_table_ref: r.source_table,
      pdf_page: pdfCell.pdfPage,
      printed_page: pdfCell.printedPage,
      source_url: r.source_url,
      extraction_method: "pdf_table_verified",
      source_footnote: "",
      source_row_ref: `${REPORT_2023_META.source_report_name}#p${pdfCell.pdfPage}:${r.source_table}:${r.regional_centre}:${abx.code}`,
      provenance_notes: `Verified against ${REPORT_2023_META.source_report_name} PDF p. ${pdfCell.pdfPage} (printed p. ${pdfCell.printedPage}), ${r.source_table}; regional_centre=${r.regional_centre}; all samples except faeces and urine.`,
      blocking_reasons: reasons.join(";"),
      warning_flags: flags,
      natural_key_v2: "",
    };
    rec.natural_key_v2 = buildNaturalKeyV2(rec);

    if (reasons.length === 0) {
      if (seenKeys.has(rec.natural_key_v2)) {
        throw new Error(`Duplicate natural key: ${rec.natural_key_v2}`);
      }
      seenKeys.add(rec.natural_key_v2);
      validated.push(rec);
      bumpTable(r.source_table, r.organism, "validated");
    } else {
      quarantined.push(rec);
      bumpTable(r.source_table, r.organism, "quarantined");
    }
  }

  // Process the 14 latest-edition 2023 MRSA rows from amr_trends.csv
  const sortedTr = [...trLatest2023].sort((a, b) =>
    `${a.source_table}|${a.organism}|${a.antibiotic}|${a.year}`.localeCompare(
      `${b.source_table}|${b.organism}|${b.antibiotic}|${b.year}`
    )
  );
  let trSeq = 1;
  for (const r of sortedTr) {
    const orgCode = ORG_MAP[r.organism];
    const abx = canonicalAbx(r.antibiotic);
    const pdfCell = lookupPdfCell(r.source_table, r.organism, "", r.antibiotic, r.year);
    if (!pdfCell) {
      throw new Error(`Missing PDF transcription for ${r.source_table} ${r.organism} ${r.antibiotic} ${r.year}`);
    }

    const tested = Number(r.tested_n);
    const sus = Number(r.susceptible_n);
    const repPct = r.reported_pct === "" ? null : Number(r.reported_pct);
    const pdfMatches =
      pdfCell.num === sus &&
      pdfCell.den === tested &&
      pdfCell.pct !== null &&
      repPct !== null &&
      Math.abs(pdfCell.pct - repPct) < 1e-6;
    const derivedPct = tested > 0 ? round3((sus / tested) * 100) : null;
    const diffPp = derivedPct !== null && repPct !== null ? round3(Math.abs(repPct - derivedPct)) : null;

    const reasons = [];
    if (!pdfMatches) {
      reasons.push(
        `pdf_mismatch(csv=${sus}/${tested}@${repPct ?? "null"},pdf=${pdfCell.num}/${pdfCell.den}@${pdfCell.pct ?? "null"})`
      );
    }
    if (diffPp !== null && diffPp > 0.25) reasons.push(`pct_diff_gt_025pp(${diffPp})`);

    const rec = {
      step2c_record_id: `S2C-NAT-${String(trSeq++).padStart(3, "0")}`,
      source_csv: "amr_trends.csv",
      disposition: reasons.length === 0 ? "step2c_validated" : "quarantined",
      dataset_slug: DATASET_SLUG,
      data_source_code: DATA_SOURCE_CODE,
      country_iso3: "IND",
      country_name: "India",
      organism_code: orgCode,
      organism_name: "Staphylococcus aureus (MRSA)",
      antibiotic_code: abx.code,
      antibiotic_name: abx.name,
      raw_antibiotic_label: r.antibiotic,
      surveillance_year: Number(r.year),
      period_start_year: Number(r.year),
      period_end_year: Number(r.year),
      period_label: String(r.year),
      reported_measure_type: "susceptible",
      specimen_category: "",
      specimen_scope: "all_samples",
      care_setting: "all",
      subnational_region: "national",
      age_group: "",
      stratification_label: "",
      number_tested: tested,
      reported_numerator: sus,
      reported_percentage: repPct === null ? "" : repPct,
      derived_reported_percentage_preview: derivedPct === null ? "" : derivedPct,
      pct_difference_pp: diffPp === null ? "" : diffPp,
      number_resistant: "",
      reported_resistance_pct: "",
      data_quality_status: "pending",
      publication_eligible: false,
      is_published: false,
      pdf_match: pdfMatches ? "exact_pdf_match" : "mismatch",
      source_report_name: REPORT_2023_META.source_report_name,
      source_table_ref: r.source_table,
      pdf_page: pdfCell.pdfPage,
      printed_page: pdfCell.printedPage,
      source_url: r.source_url,
      extraction_method: "pdf_table_verified",
      source_footnote:
        Number(r.year) === 2023
          ? "Note: Table 7.9 (2023) matches Table 7.1 (N=4,311); Table 7.2 prints slightly different denominators (cotrimoxazole N=4,343; linezolid N=4,312)."
          : "",
      source_row_ref: `${REPORT_2023_META.source_report_name}#p${pdfCell.pdfPage}:${r.source_table}:MRSA:${abx.code}:${r.year}`,
      provenance_notes: `Verified against ${REPORT_2023_META.source_report_name} PDF p. ${pdfCell.pdfPage} (printed p. ${pdfCell.printedPage}), ${r.source_table} ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-${r.year}.`,
      blocking_reasons: reasons.join(";"),
      warning_flags: r.flags ?? "",
      natural_key_v2: "",
    };
    rec.natural_key_v2 = buildNaturalKeyV2(rec);

    if (reasons.length === 0) {
      if (seenKeys.has(rec.natural_key_v2)) {
        throw new Error(`Duplicate natural key: ${rec.natural_key_v2}`);
      }
      seenKeys.add(rec.natural_key_v2);
      validated.push(rec);
      bumpTable(r.source_table, r.organism, "validated");
    } else {
      quarantined.push(rec);
      bumpTable(r.source_table, r.organism, "quarantined");
    }
  }

  // Verify zero overlap with pilot_2023_validated.csv natural keys
  const pilotRows = readCsvObjects(path.join(repoRoot, "data/processed/pilot_2023_validated.csv"));
  const pilotKeys = new Set(pilotRows.map((p) => p.natural_key_v2));
  const pilotOverlap = validated.filter((v) => pilotKeys.has(v.natural_key_v2));
  if (pilotOverlap.length > 0) {
    throw new Error(`Overlap detected with pilot_2023_validated.csv: ${pilotOverlap.length} rows`);
  }

  const byReason = {};
  for (const q of quarantined) {
    for (const part of q.blocking_reasons.split(";").filter(Boolean)) {
      const bucket = part.replace(/\(.*\)$/, "");
      byReason[bucket] = (byReason[bucket] ?? 0) + 1;
    }
  }

  const summary = {
    step: "Step 2C — Additional 2023 ICMR-AMRSN % S Dataset Verification & Offline Staging",
    mode: "offline_dry_run_only",
    rawFilesModified: false,
    liveDatabaseTouched: false,
    susceptibilityConvertedToResistance: false,
    rawSha256Verified: actualHashes,
    missingSourceReports: missingReportStatus,
    totals: {
      rc2023Total: sortedRc2023.length,
      rc2023Validated: validated.filter((v) => v.source_csv === "amr_rc_trends.csv").length,
      rc2023Quarantined: quarantined.filter((q) => q.source_csv === "amr_rc_trends.csv").length,
      trendsLatest2023Total: sortedTr.length,
      trendsLatest2023Validated: validated.filter((v) => v.source_csv === "amr_trends.csv").length,
      trendsLatest2023Quarantined: quarantined.filter((q) => q.source_csv === "amr_trends.csv").length,
      totalValidated: validated.length,
      totalQuarantined: quarantined.length,
      duplicateNaturalKeys: 0,
      pilot2023KeyOverlap: 0,
      smallSampleLt30Validated: validated.filter((v) => v.number_tested < 30).length,
      allSusceptible: validated.every((v) => v.reported_measure_type === "susceptible"),
      allResistanceColsBlank: validated.every(
        (v) => v.number_resistant === "" && v.reported_resistance_pct === ""
      ),
      allPendingUnpublishedIneligible: validated.every(
        (v) =>
          v.data_quality_status === "pending" &&
          v.publication_eligible === false &&
          v.is_published === false
      ),
    },
    tableBreakdown: Object.values(tableStats).sort((a, b) => a.table.localeCompare(b.table)),
    quarantineReasons: byReason,
    pdfMismatches: quarantined
      .filter((q) => q.pdf_match === "mismatch")
      .map((q) => ({
        id: q.step2c_record_id,
        table: q.source_table_ref,
        organism: q.organism_name,
        region: q.subnational_region,
        antibiotic: q.raw_antibiotic_label,
        year: q.surveillance_year,
        blocking_reasons: q.blocking_reasons,
      })),
  };

  return { validated, quarantined, orgRefs, abxRefs, summary };
}

export function generateStep2CSql(outputs) {
  const { validated, orgRefs, abxRefs, summary } = outputs;
  if (!summary.totals.allSusceptible || !summary.totals.allResistanceColsBlank) {
    throw new Error("Polarity violation detected in Step 2C SQL generation.");
  }

  const lines = [
    "-- =============================================================================",
    "-- AMR Sentinel — Real-Data Step 2C: ICMR-AMRSN 2023 % S Staged Import (DRAFT)",
    "-- =============================================================================",
    "-- Source: data/raw/1725536060_annual_report_2023.pdf (Tables 3.10, 3.11, 7.3, 7.9)",
    `-- Validated & staged here: ${validated.length} susceptible (% S) rows`,
    `--   - Regional centres (amr_rc_trends.csv): ${summary.totals.rc2023Validated} rows`,
    `--   - MRSA yearly trend (amr_trends.csv):   ${summary.totals.trendsLatest2023Validated} rows`,
    `-- Quarantined & EXCLUDED: ${summary.totals.totalQuarantined} rows`,
    "-- Prerequisites: Migrations 0001–0005 applied.",
    "-- Guarantees:",
    "--   - Transactional (BEGIN ... COMMIT), idempotent (ON CONFLICT DO NOTHING).",
    "--   - NEVER overwrites pilot 2023 or Step 2A reference rows.",
    "--   - Strict polarity isolation: reported_measure_type = 'susceptible',",
    "--     number_resistant = NULL, reported_resistance_pct = NULL.",
    "--   - ALL rows remain is_published = false, publication_eligible = false,",
    "--     data_quality_status = 'pending'.",
    "--",
    "-- DO NOT EXECUTE AUTOMATICALLY. Gate G2 remains pending.",
    "-- =============================================================================",
    "",
    "BEGIN;",
    "",
    "-- 1. Ensure India & ICMR-AMRSN source/dataset exist (unpublished draft)",
    "INSERT INTO public.countries (iso3_code, iso2_code, numeric_code, name, official_name, is_published)",
    "VALUES ('IND', 'IN', '356', 'India', 'Republic of India', false)",
    "ON CONFLICT (iso3_code) DO NOTHING;",
    "",
    "INSERT INTO public.data_sources (code, name, acronym, source_type, is_published)",
    "VALUES ('icmr-amrsn', 'Indian Council of Medical Research — Antimicrobial Resistance Surveillance & Research Network', 'ICMR-AMRSN', 'national_surveillance', false)",
    "ON CONFLICT (code) DO NOTHING;",
    "",
    "INSERT INTO public.datasets (",
    "  data_source_id, slug, title, version, coverage_start_year, coverage_end_year,",
    "  status, validation_status, record_count, is_published",
    ")",
    "SELECT ds.id, 'icmr-amrsn-annual-report-2023', 'ICMR-AMRSN Annual Report 2023 (Pilot Subset — Tables 3.7, 4.1, 5.1, 5.2)', '2023-pilot-v1', 2017, 2023, 'draft', 'pending', 164, false",
    "FROM public.data_sources ds WHERE ds.code = 'icmr-amrsn'",
    "ON CONFLICT (slug) DO NOTHING;",
    "",
    "-- 2. Ensure verified parent species exist before MRSA phenotype subset (unpublished)",
  ];

  const parentOrgs = orgRefs.filter((o) => o.is_phenotype_subset !== "true");
  const childOrgs = orgRefs.filter((o) => o.is_phenotype_subset === "true");

  for (const o of parentOrgs) {
    lines.push(
      "INSERT INTO public.organisms (",
      "  code, scientific_name, common_name, taxonomic_rank, gram_status,",
      "  ncbi_taxon_id, who_priority_tier, is_phenotype_subset, description, is_published",
      ") VALUES (",
      `  ${sqlLit(o.code)}, ${sqlLit(o.scientific_name)}, ${sqlLit(o.common_name)},`,
      `  ${sqlLit(o.taxonomic_rank)}, ${sqlLit(o.gram_status)},`,
      `  ${sqlInt(o.ncbi_taxon_id)}, ${sqlLit(o.who_priority_tier)},`,
      `  false, ${sqlLit(o.notes)}, false`,
      ") ON CONFLICT (code) DO NOTHING;"
    );
  }
  for (const o of childOrgs) {
    lines.push(
      "INSERT INTO public.organisms (",
      "  code, scientific_name, common_name, taxonomic_rank, gram_status,",
      "  ncbi_taxon_id, who_priority_tier, is_phenotype_subset, parent_organism_id, description, is_published",
      ")",
      "SELECT",
      `  ${sqlLit(o.code)}, ${sqlLit(o.scientific_name)}, ${sqlLit(o.common_name)},`,
      `  ${sqlLit(o.taxonomic_rank)}, ${sqlLit(o.gram_status)},`,
      "  NULL, NULL, true, p.id,",
      `  ${sqlLit(o.notes)}, false`,
      `FROM public.organisms p WHERE p.code = ${sqlLit(o.parent_organism_code)}`,
      "ON CONFLICT (code) DO NOTHING;"
    );
  }

  lines.push("");
  lines.push("-- 3. Ensure 19 antibiotics exist (unpublished; ON CONFLICT DO NOTHING)");
  for (const a of abxRefs) {
    lines.push(
      "INSERT INTO public.antibiotics (",
      "  code, name, antibiotic_class, subclass, atc_code,",
      "  aware_category, who_essential, description, is_published",
      ") VALUES (",
      `  ${sqlLit(a.code)}, ${sqlLit(a.name)}, ${sqlLit(a.antibiotic_class)},`,
      `  ${sqlLit(a.subclass)}, ${sqlLit(a.atc_code)},`,
      `  ${sqlLit(a.aware_category)}, ${sqlBool(a.who_essential)},`,
      `  ${sqlLit(a.notes)}, false`,
      ") ON CONFLICT (code) DO NOTHING;"
    );
  }

  lines.push("");
  lines.push(`-- 4. Stage ${validated.length} PDF-verified susceptible (% S) observations (unpublished, pending)`);

  for (const r of validated) {
    lines.push(
      "INSERT INTO public.resistance_observations (",
      "  dataset_id, country_id, organism_id, antibiotic_id,",
      "  surveillance_year, period_start_year, period_end_year, period_label,",
      "  reported_measure_type, specimen_category, specimen_scope,",
      "  care_setting, subnational_region, age_group, stratification_label,",
      "  number_tested, reported_numerator, reported_percentage,",
      "  number_resistant, reported_resistance_pct,",
      "  data_quality_status, publication_eligible, is_published,",
      "  quality_flags, source_report_name, source_table_ref,",
      "  pdf_page, printed_page, extraction_method, source_footnote,",
      "  source_row_ref, provenance_notes",
      ")",
      "SELECT",
      "  d.id, c.id, o.id, a.id,",
      `  ${sqlInt(r.surveillance_year)}, ${sqlInt(r.period_start_year)}, ${sqlInt(r.period_end_year)}, ${sqlLit(r.period_label)},`,
      `  'susceptible', ${sqlLit(r.specimen_category)}, ${sqlLit(r.specimen_scope)},`,
      `  ${sqlLit(r.care_setting)}, ${sqlLit(r.subnational_region)}, ${sqlLit(r.age_group)}, ${sqlLit(r.stratification_label)},`,
      `  ${sqlInt(r.number_tested)}, ${sqlInt(r.reported_numerator)}, ${sqlNum(r.reported_percentage)},`,
      "  NULL, NULL,",
      "  'pending', false, false,",
      `  ${sqlTextArray(r.warning_flags)}, ${sqlLit(r.source_report_name)}, ${sqlLit(r.source_table_ref)},`,
      `  ${sqlInt(r.pdf_page)}, ${sqlLit(r.printed_page)}, ${sqlLit(r.extraction_method)}, ${sqlLit(r.source_footnote)},`,
      `  ${sqlLit(r.source_row_ref)}, ${sqlLit(r.provenance_notes)}`,
      "FROM public.datasets d",
      `JOIN public.countries c ON c.iso3_code = ${sqlLit(r.country_iso3)}`,
      `JOIN public.organisms o ON o.code = ${sqlLit(r.organism_code)}`,
      `JOIN public.antibiotics a ON a.code = ${sqlLit(r.antibiotic_code)}`,
      `WHERE d.slug = ${sqlLit(r.dataset_slug)}`,
      "ON CONFLICT DO NOTHING;"
    );
  }

  lines.push("");
  lines.push("-- 5. Exact Step 2C accounting & safety assertions (rolls back entire txn on failure)");
  lines.push("DO $$");
  lines.push("DECLARE");
  lines.push("  v_total integer;");
  lines.push("  v_published integer;");
  lines.push("  v_eligible integer;");
  lines.push("  v_non_pending integer;");
  lines.push("  v_bad_polarity integer;");
  lines.push("BEGIN");
  lines.push("  SELECT count(*),");
  lines.push("         count(*) FILTER (WHERE ro.is_published = true),");
  lines.push("         count(*) FILTER (WHERE ro.publication_eligible = true),");
  lines.push("         count(*) FILTER (WHERE ro.data_quality_status <> 'pending'),");
  lines.push("         count(*) FILTER (WHERE ro.reported_measure_type IS DISTINCT FROM 'susceptible' OR ro.number_resistant IS NOT NULL OR ro.reported_resistance_pct IS NOT NULL)");
  lines.push("  INTO v_total, v_published, v_eligible, v_non_pending, v_bad_polarity");
  lines.push("  FROM public.resistance_observations ro");
  lines.push("  JOIN public.datasets d ON d.id = ro.dataset_id");
  lines.push(`  WHERE d.slug = '${DATASET_SLUG}'`);
  lines.push("    AND ro.source_table_ref IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9');");
  lines.push("");
  lines.push(`  IF v_total <> ${validated.length} THEN`);
  lines.push(`    RAISE EXCEPTION 'Expected exactly ${validated.length} Step 2C rows, found %', v_total;`);
  lines.push("  END IF;");
  lines.push("  IF v_published > 0 OR v_eligible > 0 OR v_non_pending > 0 THEN");
  lines.push("    RAISE EXCEPTION 'Safety check failed: Step 2C rows must remain unpublished, ineligible, and pending';");
  lines.push("  END IF;");
  lines.push("  IF v_bad_polarity > 0 THEN");
  lines.push("    RAISE EXCEPTION 'Polarity leak: found % non-susceptible or resistance-column row(s) in Step 2C', v_bad_polarity;");
  lines.push("  END IF;");
  lines.push("  RAISE NOTICE 'OK: % Step 2C susceptible rows staged safely (unpublished, ineligible, pending).', v_total;");
  lines.push("END;");
  lines.push("$$;");
  lines.push("");
  lines.push("COMMIT;");
  lines.push("");

  return lines.join("\n");
}

export const OBS_HEADERS_2C = [
  "step2c_record_id",
  "source_csv",
  "disposition",
  "dataset_slug",
  "data_source_code",
  "country_iso3",
  "country_name",
  "organism_code",
  "organism_name",
  "antibiotic_code",
  "antibiotic_name",
  "raw_antibiotic_label",
  "surveillance_year",
  "period_start_year",
  "period_end_year",
  "period_label",
  "reported_measure_type",
  "specimen_category",
  "specimen_scope",
  "care_setting",
  "subnational_region",
  "age_group",
  "stratification_label",
  "number_tested",
  "reported_numerator",
  "reported_percentage",
  "derived_reported_percentage_preview",
  "pct_difference_pp",
  "number_resistant",
  "reported_resistance_pct",
  "data_quality_status",
  "publication_eligible",
  "is_published",
  "pdf_match",
  "source_report_name",
  "source_table_ref",
  "pdf_page",
  "printed_page",
  "source_url",
  "extraction_method",
  "source_footnote",
  "source_row_ref",
  "provenance_notes",
  "blocking_reasons",
  "warning_flags",
  "natural_key_v2",
];

function main() {
  const args = process.argv.slice(2);
  if (args.includes("--apply") || args.includes("--live")) {
    console.error(
      "REFUSED: Step 2C is strictly offline only. Execute draft SQL manually only after explicit approval."
    );
    process.exit(1);
  }

  const writeFiles = args.includes("--write");
  const outputs = buildStep2COutputs(REPO_ROOT);

  if (writeFiles) {
    const outDir = path.join(REPO_ROOT, "data", "processed");
    fs.writeFileSync(path.join(outDir, "step2c_validated.csv"), toCsv(OBS_HEADERS_2C, outputs.validated), "utf8");
    fs.writeFileSync(path.join(outDir, "step2c_quarantine.csv"), toCsv(OBS_HEADERS_2C, outputs.quarantined), "utf8");
    fs.writeFileSync(path.join(outDir, "step2c_summary.json"), `${JSON.stringify(outputs.summary, null, 2)}\n`, "utf8");
    fs.writeFileSync(path.join(outDir, "step2c_2023_staged_import.sql"), generateStep2CSql(outputs), "utf8");
  }

  console.log(
    JSON.stringify(
      {
        mode: writeFiles ? "offline_files_written" : "dry_run_only",
        ...outputs.summary.totals,
        tableBreakdown: outputs.summary.tableBreakdown,
        quarantineReasons: outputs.summary.quarantineReasons,
        pdfMismatchCount: outputs.summary.pdfMismatches.length,
        pdfMismatches: outputs.summary.pdfMismatches,
        missingReports: outputs.summary.missingSourceReports.map((m) => ({
          year: m.report_year,
          file: m.expected_filename,
          localPresent: m.local_present,
        })),
      },
      null,
      2
    )
  );
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  main();
}
