/**
 * AMR Sentinel — Phase 04.3: Scientific Data Validation & Quarantine Generator
 *
 * Reads (strictly read-only):
 *   - data/raw/amr_india_master_2017_2024.csv
 *   - data/processed/amr_india_master_cleaned.csv
 *   - data/processed/amr_india_master_review.csv
 *
 * Writes:
 *   - data/processed/amr_india_validated_ready.csv   (0 rows — none safe for R-import!)
 *   - data/processed/amr_india_quarantine.csv        (all 9,289 rows with exact audit classification)
 *   - data/processed/pdf_audit_2023_findings.csv     (verbatim spot-check evidence from 2023 PDF)
 *
 * Guarantees:
 *   - Zero invented, inferred, or auto-inverted scientific values
 *   - Zero live database writes; zero credential exposure
 *   - Raw dataset and Phase 04.2 CSVs remain untouched
 *   - Deterministic, reproducible output
 */

import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath } from "node:url";
import { parseCsv, serializeCsv } from "./clean_amr_india.mjs";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const REPO_ROOT = path.resolve(__dirname, "..", "..");

const RAW_PATH = path.join(
  REPO_ROOT,
  "data",
  "raw",
  "amr_india_master_2017_2024.csv"
);
const CLEAN_042_PATH = path.join(
  REPO_ROOT,
  "data",
  "processed",
  "amr_india_master_cleaned.csv"
);
const REVIEW_042_PATH = path.join(
  REPO_ROOT,
  "data",
  "processed",
  "amr_india_master_review.csv"
);
const OUTPUT_DIR = path.join(REPO_ROOT, "data", "processed");

const LOCAL_AVAILABLE_PDFS = new Set(["1725536060_annual_report_2023.pdf"]);

// Verbatim visual & text findings checked directly against
// data/raw/1725536060_annual_report_2023.pdf (244 pages)
const PDF_AUDIT_2023_FINDINGS = [
  {
    finding_id: "PDF2023-001",
    raw_row_number: "5707",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "67",
    printed_page: "66",
    table_caption: "Table 2.14: % Susceptibility of Enterococcus faecalis isolates from urine",
    csv_organism: "Enterococcus faecalis",
    csv_antimicrobial: "Ciprofloxacin",
    csv_specimen: "",
    csv_n_tested: "739",
    csv_n_resistant: "573",
    csv_pct_resistant: "75.24",
    csv_notes: "stratified by Unnamed: 2; derived from ratio",
    pdf_actual_organism: "Enterococcus faecalis",
    pdf_actual_antimicrobial: "Ampicillin (counts) / Fosfomycin (pct)",
    pdf_actual_specimen: "urine",
    pdf_actual_stratum: "OPD (n=755)",
    pdf_actual_measure_type: "susceptible",
    pdf_actual_counts: "573 / 739",
    pdf_actual_pct: "77.5",
    defect_codes: "MEASURE_INVERSION_S_AS_R;DRUG_ROW_SHIFT;PCT_ROW_SHIFT;COLUMN_HEADER_CORRUPTION;DROPPED_SPECIMEN",
  },
  {
    finding_id: "PDF2023-002",
    raw_row_number: "5708",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "67",
    printed_page: "66",
    table_caption: "Table 2.14: % Susceptibility of Enterococcus faecalis isolates from urine",
    csv_organism: "Enterococcus faecalis",
    csv_antimicrobial: "Ciprofloxacin",
    csv_specimen: "",
    csv_n_tested: "630",
    csv_n_resistant: "376",
    csv_pct_resistant: "76.55",
    csv_notes: "stratified by Enterococcus faecalis; derived from ratio",
    pdf_actual_organism: "Enterococcus faecalis",
    pdf_actual_antimicrobial: "Ampicillin (counts) / Fosfomycin (pct)",
    pdf_actual_specimen: "urine",
    pdf_actual_stratum: "Ward (n=663)",
    pdf_actual_measure_type: "susceptible",
    pdf_actual_counts: "376 / 630",
    pdf_actual_pct: "59.7",
    defect_codes: "MEASURE_INVERSION_S_AS_R;DRUG_ROW_SHIFT;PCT_ROW_SHIFT;COLUMN_HEADER_CORRUPTION;DROPPED_SPECIMEN",
  },
  {
    finding_id: "PDF2023-003",
    raw_row_number: "6051",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "79",
    printed_page: "78",
    table_caption: "Table 3.3: Comparison of Susceptibility of Klebsiella pneumoniae",
    csv_organism: "Klebsiella pneumoniae",
    csv_antimicrobial: "Cefotaxime",
    csv_specimen: "",
    csv_n_tested: "6479",
    csv_n_resistant: "1119",
    csv_pct_resistant: "17.3",
    csv_notes: "stratified by Total; derived from ratio",
    pdf_actual_organism: "Klebsiella pneumoniae",
    pdf_actual_antimicrobial: "Cefotaxime",
    pdf_actual_specimen: "unspecified in caption",
    pdf_actual_stratum: "Total",
    pdf_actual_measure_type: "susceptible",
    pdf_actual_counts: "1119 / 6479",
    pdf_actual_pct: "17.3",
    defect_codes: "MEASURE_INVERSION_S_AS_R",
  },
  {
    finding_id: "PDF2023-004",
    raw_row_number: "6524",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "114",
    printed_page: "113",
    table_caption: "Table 4.1: Location-wise susceptible percentage of A. baumannii",
    csv_organism: "Acinetobacter baumannii",
    csv_antimicrobial: "Meropenem",
    csv_specimen: "",
    csv_n_tested: "3654",
    csv_n_resistant: "491",
    csv_pct_resistant: "13.4",
    csv_notes: "stratified by Ward; derived from ratio",
    pdf_actual_organism: "Acinetobacter baumannii",
    pdf_actual_antimicrobial: "Meropenem",
    pdf_actual_specimen: "all samples",
    pdf_actual_stratum: "Ward",
    pdf_actual_measure_type: "susceptible",
    pdf_actual_counts: "491 / 3654",
    pdf_actual_pct: "13.4",
    defect_codes: "MEASURE_INVERSION_S_AS_R",
  },
  {
    finding_id: "PDF2023-005",
    raw_row_number: "6527",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "114",
    printed_page: "113",
    table_caption: "Table 4.1: Location-wise susceptible percentage of A. baumannii",
    csv_organism: "Acinetobacter baumannii",
    csv_antimicrobial: "Colistin",
    csv_specimen: "",
    csv_n_tested: "2416",
    csv_n_resistant: "2385",
    csv_pct_resistant: "98.7",
    csv_notes: "stratified by Ward; derived from ratio",
    pdf_actual_organism: "Acinetobacter baumannii",
    pdf_actual_antimicrobial: "Colistin",
    pdf_actual_specimen: "all samples",
    pdf_actual_stratum: "Ward",
    pdf_actual_measure_type: "intermediate",
    pdf_actual_counts: "2385 / 2416",
    pdf_actual_pct: "98.7",
    defect_codes: "MEASURE_INVERSION_I_AS_R",
  },
  {
    finding_id: "PDF2023-006",
    raw_row_number: "6632",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "117",
    printed_page: "116",
    table_caption: "Table 4.4: Location-wise susceptible percentage of Pseudomonas aeruginosa",
    csv_organism: "Pseudomonas aeruginosa",
    csv_antimicrobial: "Colistin",
    csv_specimen: "",
    csv_n_tested: "1407",
    csv_n_resistant: "1351",
    csv_pct_resistant: "96.0",
    csv_notes: "stratified by Ward; derived from ratio",
    pdf_actual_organism: "Pseudomonas aeruginosa",
    pdf_actual_antimicrobial: "Colistin",
    pdf_actual_specimen: "all samples",
    pdf_actual_stratum: "Ward",
    pdf_actual_measure_type: "intermediate",
    pdf_actual_counts: "1351 / 1407",
    pdf_actual_pct: "96.0",
    defect_codes: "MEASURE_INVERSION_I_AS_R",
  },
  {
    finding_id: "PDF2023-007",
    raw_row_number: "6790",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "132",
    printed_page: "131",
    table_caption: "Table 5.1: Susceptibility pattern of Salmonella species from blood",
    csv_organism: "Salmonella spp.",
    csv_antimicrobial: "Ceftriaxone",
    csv_specimen: "",
    csv_n_tested: "",
    csv_n_resistant: "",
    csv_pct_resistant: "96.8",
    csv_notes: "stratified by Salmonella Typhi",
    pdf_actual_organism: "Salmonella Typhi",
    pdf_actual_antimicrobial: "Ceftriaxone",
    pdf_actual_specimen: "blood",
    pdf_actual_stratum: "Blood (n=1098)",
    pdf_actual_measure_type: "susceptible",
    pdf_actual_counts: "640 / 661",
    pdf_actual_pct: "96.8",
    defect_codes: "MEASURE_INVERSION_S_AS_R;DROPPED_COUNTS;DROPPED_SPECIMEN;ORGANISM_GENERALIZED",
  },
  {
    finding_id: "PDF2023-008",
    raw_row_number: "6794",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "132",
    printed_page: "131",
    table_caption: "Table 5.1: Susceptibility pattern of Salmonella species from blood",
    csv_organism: "Salmonella spp.",
    csv_antimicrobial: "Ciprofloxacin",
    csv_specimen: "",
    csv_n_tested: "",
    csv_n_resistant: "",
    csv_pct_resistant: "2.1",
    csv_notes: "stratified by Salmonella Typhi",
    pdf_actual_organism: "Salmonella Typhi",
    pdf_actual_antimicrobial: "Ciprofloxacin",
    pdf_actual_specimen: "blood",
    pdf_actual_stratum: "Blood (n=1098)",
    pdf_actual_measure_type: "susceptible",
    pdf_actual_counts: "14 / 674",
    pdf_actual_pct: "2.1",
    defect_codes: "MEASURE_INVERSION_S_AS_R;DROPPED_COUNTS;DROPPED_SPECIMEN;ORGANISM_GENERALIZED",
  },
  {
    finding_id: "PDF2023-009",
    raw_row_number: "6797",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "132",
    printed_page: "131",
    table_caption: "Table 5.1: Susceptibility pattern of Salmonella species from blood",
    csv_organism: "Salmonella spp.",
    csv_antimicrobial: "Levofloxacin",
    csv_specimen: "",
    csv_n_tested: "",
    csv_n_resistant: "",
    csv_pct_resistant: "6.9",
    csv_notes: "",
    pdf_actual_organism: "Salmonella Paratyphi A",
    pdf_actual_antimicrobial: "Ciprofloxacin (pct shifted onto Levofloxacin)",
    pdf_actual_specimen: "blood",
    pdf_actual_stratum: "Blood (n=240)",
    pdf_actual_measure_type: "susceptible",
    pdf_actual_counts: "4 / 19 (Levofloxacin; pct suppressed)",
    pdf_actual_pct: "- (6.9% is Ciprofloxacin)",
    defect_codes: "MEASURE_INVERSION_S_AS_R;PCT_ROW_SHIFT;DROPPED_COUNTS;DROPPED_SPECIMEN;ORGANISM_GENERALIZED",
  },
  {
    finding_id: "PDF2023-010",
    raw_row_number: "6814",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "133",
    printed_page: "132",
    table_caption: "Table 5.2: Susceptibility pattern of S. Typhi from blood across different regions of India",
    csv_organism: "Salmonella Typhi",
    csv_antimicrobial: "Ampicillin",
    csv_specimen: "",
    csv_n_tested: "233",
    csv_n_resistant: "222",
    csv_pct_resistant: "95.98",
    csv_notes: "stratified by National; derived from ratio",
    pdf_actual_organism: "Salmonella Typhi",
    pdf_actual_antimicrobial: "Cefixime (222/233 = 95.3%)",
    pdf_actual_specimen: "blood",
    pdf_actual_stratum: "North (n=498)",
    pdf_actual_measure_type: "susceptible",
    pdf_actual_counts: "222 / 233",
    pdf_actual_pct: "95.3",
    defect_codes: "MEASURE_INVERSION_S_AS_R;DRUG_ROW_SHIFT;REGION_COLUMN_SHIFT;DROPPED_SPECIMEN",
  },
  {
    finding_id: "PDF2023-011",
    raw_row_number: "6833",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "133",
    printed_page: "132",
    table_caption: "Table 5.2: Susceptibility pattern of S. Typhi from blood across different regions of India",
    csv_organism: "Salmonella Typhi",
    csv_antimicrobial: "Ciprofloxacin",
    csv_specimen: "",
    csv_n_tested: "47",
    csv_n_resistant: "10",
    csv_pct_resistant: "21.28",
    csv_notes: "stratified by National; derived from ratio",
    pdf_actual_organism: "Salmonella Typhi",
    pdf_actual_antimicrobial: "Levofloxacin (10/47 = 21.3%)",
    pdf_actual_specimen: "blood",
    pdf_actual_stratum: "North (n=498)",
    pdf_actual_measure_type: "susceptible",
    pdf_actual_counts: "10 / 47",
    pdf_actual_pct: "21.3",
    defect_codes: "MEASURE_INVERSION_S_AS_R;DRUG_ROW_SHIFT;REGION_COLUMN_SHIFT;DROPPED_SPECIMEN",
  },
  {
    finding_id: "PDF2023-012",
    raw_row_number: "6836",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "133",
    printed_page: "132",
    table_caption: "Table 5.2: Susceptibility pattern of S. Typhi from blood across different regions of India",
    csv_organism: "Salmonella Typhi",
    csv_antimicrobial: "Ciprofloxacin",
    csv_specimen: "",
    csv_n_tested: "7",
    csv_n_resistant: "0",
    csv_pct_resistant: "0.0",
    csv_notes: "stratified by North; derived from ratio",
    pdf_actual_organism: "Salmonella Typhi",
    pdf_actual_antimicrobial: "Levofloxacin (0/7)",
    pdf_actual_specimen: "blood",
    pdf_actual_stratum: "Central (n=23)",
    pdf_actual_measure_type: "susceptible",
    pdf_actual_counts: "0 / 7",
    pdf_actual_pct: "- (small denominator)",
    defect_codes: "MEASURE_INVERSION_S_AS_R;DRUG_ROW_SHIFT;REGION_COLUMN_SHIFT;DROPPED_SPECIMEN",
  },
  {
    finding_id: "PDF2023-013",
    raw_row_number: "YEAR_CONFLICT_EXAMPLE",
    source_pdf: "1725536060_annual_report_2023.pdf",
    pdf_page: "81",
    printed_page: "80",
    table_caption: "Table 3.6: Yearly susceptibility trend of E. coli isolated from all samples (except faeces and urine)",
    csv_organism: "Escherichia coli",
    csv_antimicrobial: "Multiple (Year-2017..Year-2022 columns)",
    csv_specimen: "",
    csv_n_tested: "varies",
    csv_n_resistant: "varies",
    csv_pct_resistant: "varies",
    csv_notes: "stratified by Year-2017 .. Year-2022 stamped with year=2023",
    pdf_actual_organism: "Escherichia coli",
    pdf_actual_antimicrobial: "Multiple",
    pdf_actual_specimen: "all except faeces and urine",
    pdf_actual_stratum: "Multi-year retrospective columns 2017–2023",
    pdf_actual_measure_type: "susceptible",
    pdf_actual_counts: "varies",
    pdf_actual_pct: "varies",
    defect_codes: "MEASURE_INVERSION_S_AS_R;REPORT_YEAR_OVERWRITES_DATA_YEAR;DROPPED_SPECIMEN_EXCLUSION",
  },
];

const VERIFIED_PAGES_2023 = new Map([
  ["63", "confirmed_susceptible_in_pdf"],
  ["67", "confirmed_susceptible_in_pdf"],
  ["73", "confirmed_susceptible_or_intermediate_in_pdf"],
  ["79", "confirmed_susceptible_or_intermediate_in_pdf"],
  ["81", "confirmed_susceptible_in_pdf"],
  ["114", "confirmed_susceptible_or_intermediate_in_pdf"],
  ["117", "confirmed_susceptible_or_intermediate_in_pdf"],
  ["132", "confirmed_susceptible_in_pdf"],
  ["133", "confirmed_susceptible_in_pdf"],
]);

function readCsvObjects(filePath) {
  const rows = parseCsv(fs.readFileSync(filePath, "utf8"));
  const headers = rows[0];
  return rows.slice(1).map((cols) => {
    const o = {};
    headers.forEach((h, i) => {
      o[h] = cols[i] ?? "";
    });
    return o;
  });
}

function classifyPrimaryRootCause(row) {
  if (row.record_disposition === "clean_candidate") {
    return "measure_polarity_unverified_or_inverted";
  }
  const f = new Set(
    (row.blocking_flags || "").split(";").filter(Boolean)
  );
  if (f.has("EXACT_DUPLICATE_ROW")) return "exact_duplicate_row";
  if (f.has("MISSING_ORGANISM")) return "missing_organism";
  if (
    f.has("PCT_OUT_OF_RANGE") ||
    f.has("NEGATIVE_VALUE") ||
    f.has("INVALID_NUMERIC_VALUE")
  ) {
    return "invalid_numeric_or_pct_range";
  }
  if (f.has("NON_INTEGER_COUNT")) return "non_integer_count_extraction_error";
  if (f.has("RESISTANT_EXCEEDS_TESTED")) return "resistant_exceeds_tested";
  if (f.has("SUSCEPTIBLE_KEYWORD_IN_NOTES")) return "susceptibility_terminology_risk";
  if (
    f.has("UNNAMED_ARTIFACT_IN_NOTES") ||
    f.has("INCOMPLETE_YEAR_LABEL_IN_NOTES")
  ) {
    return "table_header_extraction_artifact";
  }
  if (f.has("COUNTS_INFERRED_IN_NOTES")) return "inferred_counts_not_observed";
  if (f.has("ZERO_TESTED_WITH_PCT") || f.has("ZERO_TESTED_NO_DATA")) {
    return "zero_denominator_unusable";
  }
  if (
    f.has("RESISTANT_WITHOUT_TESTED") ||
    f.has("TESTED_WITHOUT_RESISTANT") ||
    f.has("ALL_METRICS_MISSING")
  ) {
    return "incomplete_count_pair";
  }
  if (f.has("PCT_DISCREPANCY_GT_1PP")) return "percentage_discrepancy_gt_1pp";
  if (f.has("MULTI_YEAR_PERIOD")) return "multi_year_period_2017_18";
  if (f.has("YEAR_NOTES_CONFLICT")) return "year_conflict_multiyear_table";
  if (f.has("DUPLICATE_KEY_CONFLICT")) return "duplicate_key_conflicting_values";
  if (f.has("DB_NATURAL_KEY_COLLISION")) return "db_natural_key_collision_only";
  return "other_flagged";
}

function classifyPolarity(row) {
  const is2023 = row.source_pdf === "1725536060_annual_report_2023.pdf";
  if (is2023 && VERIFIED_PAGES_2023.has(row.source_page)) {
    const pageTag = VERIFIED_PAGES_2023.get(row.source_page);
    if (
      pageTag === "confirmed_susceptible_or_intermediate_in_pdf" &&
      row.original_antimicrobial === "Colistin"
    ) {
      return "confirmed_intermediate_in_pdf";
    }
    return "confirmed_susceptible_in_pdf";
  }
  if (row.original_year === "2017-18") {
    return "mixed_or_unclear_2017_18";
  }
  if (row.original_antimicrobial === "Colistin") {
    return "suspected_intermediate_clsi";
  }
  return "suspected_susceptible_inversion";
}

function bump(map, key) {
  map.set(key, (map.get(key) || 0) + 1);
}

export function runPhase043Validation(outputDir = OUTPUT_DIR) {
  const rawBuffer = fs.readFileSync(RAW_PATH);
  const rawSha256 = crypto.createHash("sha256").update(rawBuffer).digest("hex");

  const clean042 = readCsvObjects(CLEAN_042_PATH);
  const review042 = readCsvObjects(REVIEW_042_PATH);
  const allRows = [...clean042, ...review042].sort(
    (a, b) => Number(a.raw_row_number) - Number(b.raw_row_number)
  );

  // Zero rows from the upstream extracted CSV pass scientific resistance-polarity
  // verification without clean re-extraction from the original source PDFs.
  const validatedReady = [];
  const quarantine = [];

  const rootCauseCounts = new Map();
  const polarityCounts = new Map();
  const tierCounts = new Map();
  const statusCounts = new Map();

  for (const r of allRows) {
    const pdfAvailable = LOCAL_AVAILABLE_PDFS.has(r.source_pdf);
    const primaryCause = classifyPrimaryRootCause(r);
    const polarity = classifyPolarity(r);
    const isPdfConfirmedDefect =
      r.source_pdf === "1725536060_annual_report_2023.pdf" &&
      VERIFIED_PAGES_2023.has(r.source_page);

    let phase043Status;
    let dbQualityStatus;
    let recoverabilityTier;

    if (primaryCause === "exact_duplicate_row") {
      phase043Status = "quarantined_exact_duplicate";
      dbQualityStatus = "excluded";
      recoverabilityTier = "exclude_duplicate";
    } else if (isPdfConfirmedDefect) {
      phase043Status = "quarantined_pdf_verified_defect";
      dbQualityStatus = "flagged";
      recoverabilityTier = "requires_reextraction_from_local_pdf";
    } else if (r.record_disposition === "clean_candidate") {
      phase043Status = "quarantined_susceptibility_polarity_risk";
      dbQualityStatus = "flagged";
      recoverabilityTier = pdfAvailable
        ? "requires_reextraction_from_local_pdf"
        : "requires_missing_source_pdf";
    } else {
      phase043Status = "quarantined_structural_and_polarity_risk";
      dbQualityStatus = "flagged";
      recoverabilityTier = pdfAvailable
        ? "requires_reextraction_from_local_pdf"
        : "requires_missing_source_pdf";
    }

    bump(rootCauseCounts, primaryCause);
    bump(polarityCounts, polarity);
    bump(tierCounts, recoverabilityTier);
    bump(statusCounts, phase043Status);

    quarantine.push({
      raw_row_number: r.raw_row_number,
      phase_04_02_disposition: r.record_disposition,
      phase_04_03_status: phase043Status,
      primary_root_cause: primaryCause,
      suspected_measure_polarity: polarity,
      source_pdf_available_locally: String(pdfAvailable),
      recoverability_tier: recoverabilityTier,
      publication_eligible: "false",
      data_quality_status: dbQualityStatus,
      is_published: "false",
      dataset_slug: r.dataset_slug,
      country_iso3: r.country_iso3,
      organism_code: r.organism_code,
      antibiotic_code: r.antibiotic_code,
      surveillance_year: r.surveillance_year,
      original_year: r.original_year,
      original_organism: r.original_organism,
      original_antimicrobial: r.original_antimicrobial,
      original_specimen_type: r.original_specimen_type,
      care_setting: r.care_setting,
      original_n_tested: r.original_n_tested,
      original_n_resistant: r.original_n_resistant,
      reported_resistance_pct: r.reported_resistance_pct,
      blocking_flags: r.blocking_flags,
      warning_flags: r.warning_flags,
      source_pdf: r.source_pdf,
      source_page: r.source_page,
      source_row_ref: r.source_row_ref,
      original_notes: r.original_notes,
    });
  }

  const validatedHeaders = [
    "raw_row_number",
    "dataset_slug",
    "country_iso3",
    "organism_code",
    "antibiotic_code",
    "surveillance_year",
    "specimen_category",
    "care_setting",
    "age_group",
    "number_tested",
    "number_resistant",
    "reported_resistance_pct",
    "reported_measure_type",
    "breakpoint_standard",
    "breakpoint_version",
    "data_quality_status",
    "quality_flags",
    "source_pdf",
    "source_page",
    "source_row_ref",
    "provenance_notes",
    "is_published",
  ];

  const quarantineHeaders = [
    "raw_row_number",
    "phase_04_02_disposition",
    "phase_04_03_status",
    "primary_root_cause",
    "suspected_measure_polarity",
    "source_pdf_available_locally",
    "recoverability_tier",
    "publication_eligible",
    "data_quality_status",
    "is_published",
    "dataset_slug",
    "country_iso3",
    "organism_code",
    "antibiotic_code",
    "surveillance_year",
    "original_year",
    "original_organism",
    "original_antimicrobial",
    "original_specimen_type",
    "care_setting",
    "original_n_tested",
    "original_n_resistant",
    "reported_resistance_pct",
    "blocking_flags",
    "warning_flags",
    "source_pdf",
    "source_page",
    "source_row_ref",
    "original_notes",
  ];

  const findingsHeaders = [
    "finding_id",
    "raw_row_number",
    "source_pdf",
    "pdf_page",
    "printed_page",
    "table_caption",
    "csv_organism",
    "csv_antimicrobial",
    "csv_specimen",
    "csv_n_tested",
    "csv_n_resistant",
    "csv_pct_resistant",
    "csv_notes",
    "pdf_actual_organism",
    "pdf_actual_antimicrobial",
    "pdf_actual_specimen",
    "pdf_actual_stratum",
    "pdf_actual_measure_type",
    "pdf_actual_counts",
    "pdf_actual_pct",
    "defect_codes",
  ];

  fs.mkdirSync(outputDir, { recursive: true });
  fs.writeFileSync(
    path.join(outputDir, "amr_india_validated_ready.csv"),
    serializeCsv(validatedHeaders, validatedReady),
    "utf8"
  );
  fs.writeFileSync(
    path.join(outputDir, "amr_india_quarantine.csv"),
    serializeCsv(quarantineHeaders, quarantine),
    "utf8"
  );
  fs.writeFileSync(
    path.join(outputDir, "pdf_audit_2023_findings.csv"),
    serializeCsv(findingsHeaders, PDF_AUDIT_2023_FINDINGS),
    "utf8"
  );

  const sortMap = (m) =>
    Object.fromEntries(
      [...m.entries()].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]))
    );

  return {
    rawSha256,
    totalRows: allRows.length,
    phase042CleanCount: clean042.length,
    phase042ReviewCount: review042.length,
    validatedReadyCount: validatedReady.length,
    quarantineCount: quarantine.length,
    pdfFindingsCount: PDF_AUDIT_2023_FINDINGS.length,
    phase043StatusCounts: sortMap(statusCounts),
    primaryRootCauseCounts: sortMap(rootCauseCounts),
    polarityCounts: sortMap(polarityCounts),
    recoverabilityTierCounts: sortMap(tierCounts),
  };
}

const isDirectRun =
  process.argv[1] && path.resolve(process.argv[1]) === __filename;

if (isDirectRun) {
  const summary = runPhase043Validation();
  console.log("=== AMR Sentinel Phase 04.3 Scientific Validation Summary ===");
  console.log(JSON.stringify(summary, null, 2));
}
