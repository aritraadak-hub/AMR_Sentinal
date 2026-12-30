/**
 * AMR Sentinel — Phase 04.4: Deterministic Pilot Extraction & Validation
 *
 * Extracts ONLY verbatim verified rows from 4 audited tables of
 * data/raw/1725536060_annual_report_2023.pdf (never reuses corrupted master CSV).
 *
 * Writes:
 *   - data/processed/pilot_2023_validated.csv
 *   - data/processed/pilot_2023_quarantine.csv
 *
 * Guarantees:
 *   - Explicit measure polarity (S / I / R / non_susceptible); never defaults to R
 *   - Never computes 100 - S as resistance
 *   - Strict polarity isolation (number_resistant / reported_resistance_pct empty for S/I/NS)
 *   - Suppressed percentages ("-") remain empty (NULL), never 0
 *   - All records remain unpublished (is_published=false, publication_eligible=false)
 */

import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath } from "node:url";
import { serializeCsv } from "./clean_amr_india.mjs";
import {
  buildPilotRawRecords,
  PILOT_PDF_META,
} from "./pilot_2023_source_tables.mjs";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const REPO_ROOT = path.resolve(__dirname, "..", "..");

const PDF_PATH = path.join(
  REPO_ROOT,
  "data",
  "raw",
  PILOT_PDF_META.source_report_name
);
const DEFAULT_OUTPUT_DIR = path.join(REPO_ROOT, "data", "processed");

const VALID_MEASURES = new Set([
  "resistant",
  "susceptible",
  "intermediate",
  "non_susceptible",
]);

function roundTo(num, decimals) {
  const factor = 10 ** decimals;
  return Math.round((num + Number.EPSILON) * factor) / factor;
}

export function buildV2NaturalKey(rec) {
  return [
    rec.dataset_slug,
    rec.country_iso3,
    rec.organism_code,
    rec.antibiotic_code,
    rec.surveillance_year === "" ? "-1" : String(rec.surveillance_year),
    rec.period_start_year === "" ? "-1" : String(rec.period_start_year),
    rec.period_end_year === "" ? "-1" : String(rec.period_end_year),
    String(rec.reported_measure_type || "").trim().toLowerCase(),
    String(rec.specimen_scope || rec.specimen_category || "")
      .trim()
      .toLowerCase(),
    String(rec.care_setting || "").trim().toLowerCase(),
    String(rec.subnational_region || "").trim().toLowerCase(),
    String(rec.age_group || "").trim().toLowerCase(),
    String(rec.stratification_label || "").trim().toLowerCase(),
  ].join("|");
}

function bump(map, key) {
  map.set(key, (map.get(key) || 0) + 1);
}

export function runPilot2023Extraction(outputDir = DEFAULT_OUTPUT_DIR) {
  // Verify source PDF integrity unchanged before processing
  const pdfSha256 = crypto
    .createHash("sha256")
    .update(fs.readFileSync(PDF_PATH))
    .digest("hex");

  if (pdfSha256 !== PILOT_PDF_META.source_pdf_sha256) {
    throw new Error(
      `Source PDF SHA-256 mismatch! Expected ${PILOT_PDF_META.source_pdf_sha256}, got ${pdfSha256}`
    );
  }

  const rawPilot = buildPilotRawRecords();
  const seenKeys = new Map();

  const validated = [];
  const quarantine = [];
  const blockingCounts = new Map();
  const warningCounts = new Map();
  const measureCounts = new Map();
  const tableCounts = new Map();

  for (const r of rawPilot) {
    const blocking = [];
    const warnings = [];

    // 1. Explicit measure polarity check (no default to resistance!)
    if (!VALID_MEASURES.has(r.reported_measure_type)) {
      blocking.push("INVALID_OR_MISSING_MEASURE_TYPE");
    }

    // 2. Period check (single year or complete range)
    const hasYear =
      Number.isInteger(r.surveillance_year) &&
      r.surveillance_year >= 1900 &&
      r.surveillance_year <= 2100;
    const hasPeriod =
      Number.isInteger(r.period_start_year) &&
      Number.isInteger(r.period_end_year) &&
      r.period_end_year >= r.period_start_year;
    if (!hasYear && !hasPeriod) {
      blocking.push("INVALID_YEAR_OR_PERIOD");
    }

    // 3. Counts & percentage checks
    const den = r.number_tested;
    const num = r.reported_numerator;
    const pct = r.reported_percentage;

    if (!Number.isInteger(den) || den < 0) {
      blocking.push("INVALID_DENOMINATOR");
    } else if (den === 0) {
      blocking.push("ZERO_DENOMINATOR");
    } else if (den < 30) {
      warnings.push("SMALL_DENOMINATOR_LT_30");
    }

    if (!Number.isInteger(num) || num < 0) {
      blocking.push("INVALID_NUMERATOR");
    } else if (Number.isInteger(den) && num > den) {
      blocking.push("NUMERATOR_EXCEEDS_DENOMINATOR");
    }

    let derivedPct = "";
    let pctDiff = "";
    if (Number.isInteger(den) && den > 0 && Number.isInteger(num) && num >= 0 && num <= den) {
      const calc = roundTo((num / den) * 100, 3);
      derivedPct = String(calc);
      if (pct !== null) {
        if (typeof pct !== "number" || !Number.isFinite(pct) || pct < 0 || pct > 100) {
          blocking.push("PERCENTAGE_OUT_OF_RANGE");
        } else {
          const diff = roundTo(Math.abs(calc - pct), 3);
          pctDiff = String(diff);
          if (diff > 0.25) {
            blocking.push("PERCENTAGE_ROUNDING_MISMATCH");
          }
        }
      } else {
        warnings.push("REPORTED_PCT_SUPPRESSED_IN_PDF");
      }
    }

    // 4. Cell-level flags from PDF transcription
    if (r.cell_flag === "UNEXPLAINED_ASTERISK") {
      blocking.push("UNEXPLAINED_ASTERISK_FOOTNOTE");
    } else if (r.cell_flag) {
      warnings.push(r.cell_flag);
    }

    // 5. Provenance completeness
    if (!r.source_table_ref || !Number.isInteger(r.pdf_page) || !r.printed_page) {
      blocking.push("INCOMPLETE_PROVENANCE");
    }

    // 6. Strict measure-polarity isolation (R-only columns stay empty for S / I / NS)
    const isResistant = r.reported_measure_type === "resistant";
    const rowOut = {
      pilot_record_id: r.pilot_record_id,
      disposition: "",
      dataset_slug: PILOT_PDF_META.dataset_slug,
      country_iso3: PILOT_PDF_META.country_iso3,
      country_name: PILOT_PDF_META.country_name,
      organism_code: r.organism_code,
      organism_name: r.organism_name,
      antibiotic_code: r.antibiotic_code,
      antibiotic_name: r.antibiotic_name,
      surveillance_year: String(r.surveillance_year),
      period_start_year: String(r.period_start_year),
      period_end_year: String(r.period_end_year),
      period_label: r.period_label,
      reported_measure_type: r.reported_measure_type,
      specimen_category: r.specimen_category,
      specimen_scope: r.specimen_scope,
      care_setting: r.care_setting,
      subnational_region: r.subnational_region,
      age_group: r.age_group,
      stratification_label: r.stratification_label,
      number_tested: String(den),
      reported_numerator: String(num),
      reported_percentage: pct !== null ? String(pct) : "",
      derived_reported_percentage_preview: derivedPct,
      pct_difference_pp: pctDiff,
      number_resistant: isResistant ? String(num) : "",
      reported_resistance_pct:
        isResistant && pct !== null ? String(pct) : "",
      data_quality_status: "",
      publication_eligible: "false",
      is_published: "false",
      source_report_name: PILOT_PDF_META.source_report_name,
      source_table_ref: r.source_table_ref,
      pdf_page: String(r.pdf_page),
      printed_page: r.printed_page,
      extraction_method: PILOT_PDF_META.extraction_method,
      source_footnote: r.source_footnote,
      source_row_ref: `${PILOT_PDF_META.source_report_name}#p${r.pdf_page}:${r.source_table_ref}:${r.pilot_record_id}`,
      provenance_notes: r.provenance_notes,
      blocking_flags: "",
      warning_flags: "",
      natural_key_v2: "",
    };

    const key = buildV2NaturalKey(rowOut);
    rowOut.natural_key_v2 = key;

    // Cross-table duplicate key check (e.g., Table 5.2 National replicates Table 5.1)
    if (blocking.length === 0) {
      if (seenKeys.has(key)) {
        blocking.push("DUPLICATE_NATURAL_KEY_CROSS_TABLE");
        warnings.push(`DUPLICATE_OF_${seenKeys.get(key)}`);
      } else {
        seenKeys.set(key, r.pilot_record_id);
      }
    }

    const bSorted = [...new Set(blocking)].sort();
    const wSorted = [...new Set(warnings)].sort();
    rowOut.blocking_flags = bSorted.join(";");
    rowOut.warning_flags = wSorted.join(";");

    for (const f of bSorted) bump(blockingCounts, f);
    for (const f of wSorted) bump(warningCounts, f);

    if (bSorted.length === 0) {
      rowOut.disposition = "pilot_validated";
      rowOut.data_quality_status = "pending";
      validated.push(rowOut);
      bump(measureCounts, r.reported_measure_type);
      bump(tableCounts, r.source_table_ref);
    } else {
      rowOut.disposition = "pilot_quarantined";
      rowOut.data_quality_status = bSorted.includes(
        "DUPLICATE_NATURAL_KEY_CROSS_TABLE"
      )
        ? "excluded"
        : "flagged";
      quarantine.push(rowOut);
    }
  }

  const headers = [
    "pilot_record_id",
    "disposition",
    "dataset_slug",
    "country_iso3",
    "country_name",
    "organism_code",
    "organism_name",
    "antibiotic_code",
    "antibiotic_name",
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
    "source_report_name",
    "source_table_ref",
    "pdf_page",
    "printed_page",
    "extraction_method",
    "source_footnote",
    "source_row_ref",
    "provenance_notes",
    "blocking_flags",
    "warning_flags",
    "natural_key_v2",
  ];

  fs.mkdirSync(outputDir, { recursive: true });
  fs.writeFileSync(
    path.join(outputDir, "pilot_2023_validated.csv"),
    serializeCsv(headers, validated),
    "utf8"
  );
  fs.writeFileSync(
    path.join(outputDir, "pilot_2023_quarantine.csv"),
    serializeCsv(headers, quarantine),
    "utf8"
  );

  const sortMap = (m) =>
    Object.fromEntries(
      [...m.entries()].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]))
    );

  return {
    pdfSha256,
    totalExtractedRows: rawPilot.length,
    pilotValidatedRows: validated.length,
    pilotQuarantinedRows: quarantine.length,
    validatedByMeasure: sortMap(measureCounts),
    validatedByTable: sortMap(tableCounts),
    blockingFlags: sortMap(blockingCounts),
    warningFlags: sortMap(warningCounts),
  };
}

const isDirectRun =
  process.argv[1] && path.resolve(process.argv[1]) === __filename;

if (isDirectRun) {
  const summary = runPilot2023Extraction();
  console.log("=== AMR Sentinel Phase 04.4 Pilot Extraction Summary ===");
  console.log(JSON.stringify(summary, null, 2));
}
