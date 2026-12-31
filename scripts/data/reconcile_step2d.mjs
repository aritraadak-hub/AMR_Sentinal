/**
 * AMR Sentinel — Real-Data Step 2D: Reconciliation Audit & Hardened Offline SQL Draft
 *
 * Strictly offline & read-only on raw files and live Supabase:
 *   - Reconciles the 551 validated Step 2C susceptible (% S) records + 61 quarantined
 *     records = 612 exact source records (598 amr_rc_trends 2023 + 14 amr_trends MRSA).
 *   - Verifies zero natural-key duplicates within Step 2C and zero collisions against:
 *       * pilot_2023_validated.csv       (164 rows — 160 S + 4 I)
 *       * narsnet_step2a_validated.csv   (90 rows  — 90 R)
 *     yielding a combined conflict-free verified unpublished pool of 805 observations.
 *   - Verifies verbatim reported_percentage preservation, zero missing source refs,
 *     strict susceptible polarity (zero S -> R conversions), and unpublished pending flags.
 *   - Generates deterministic outputs:
 *       * data/processed/step2d_reconciliation_summary.json
 *       * data/processed/step2d_icmr_2023_import_draft.sql
 *   - Refuses --apply and --live flags.
 */

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { parseCsv } from "./audit_raw_csvs_step1.mjs";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const REPO_ROOT = path.resolve(__dirname, "..", "..");

const STEP2C_VALIDATED = path.join(REPO_ROOT, "data/processed/step2c_validated.csv");
const STEP2C_QUARANTINE = path.join(REPO_ROOT, "data/processed/step2c_quarantine.csv");
const STEP2C_ORGS = path.join(REPO_ROOT, "data/processed/step2c_organisms_reference.csv");
const STEP2C_ABX = path.join(REPO_ROOT, "data/processed/step2c_antibiotics_reference.csv");
const PILOT_VALIDATED = path.join(REPO_ROOT, "data/processed/pilot_2023_validated.csv");
const NARSNET_VALIDATED = path.join(REPO_ROOT, "data/processed/narsnet_step2a_validated.csv");

export const DEFAULT_SUMMARY_OUT = path.join(
  REPO_ROOT,
  "data/processed/step2d_reconciliation_summary.json"
);
export const DEFAULT_SQL_OUT = path.join(
  REPO_ROOT,
  "data/processed/step2d_icmr_2023_import_draft.sql"
);

const DATASET_SLUG = "icmr-amrsn-annual-report-2023";
const REQUIRED_OBS_FIELDS = [
  "step2c_record_id",
  "source_csv",
  "dataset_slug",
  "data_source_code",
  "country_iso3",
  "organism_code",
  "antibiotic_code",
  "surveillance_year",
  "period_start_year",
  "period_end_year",
  "period_label",
  "reported_measure_type",
  "specimen_scope",
  "care_setting",
  "subnational_region",
  "number_tested",
  "reported_numerator",
  "reported_percentage",
  "source_report_name",
  "source_table_ref",
  "pdf_page",
  "printed_page",
  "extraction_method",
  "source_row_ref",
  "natural_key_v2",
];

function readCsvObjects(filePath) {
  return parseCsv(fs.readFileSync(filePath, "utf8")).records;
}

function sqlLit(value) {
  if (value === null || value === undefined || value === "") return "NULL";
  return `'${String(value).replace(/'/g, "''")}'`;
}

function sqlInt(value) {
  if (value === null || value === undefined || value === "") return "NULL";
  const n = Number(value);
  if (!Number.isInteger(n)) throw new Error(`Expected integer SQL value, got: ${value}`);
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

export function reconcileStep2D({
  validatedRowsOverride = null,
  quarantineRowsOverride = null,
} = {}) {
  const validated = validatedRowsOverride ?? readCsvObjects(STEP2C_VALIDATED);
  const quarantined = quarantineRowsOverride ?? readCsvObjects(STEP2C_QUARANTINE);
  const orgRefs = readCsvObjects(STEP2C_ORGS);
  const abxRefs = readCsvObjects(STEP2C_ABX);
  const pilot = readCsvObjects(PILOT_VALIDATED);
  const narsnet = readCsvObjects(NARSNET_VALIDATED);

  const validOrgCodes = new Set(orgRefs.map((r) => r.code));
  const validAbxCodes = new Set(abxRefs.map((r) => r.code));
  const pilotKeys = new Set(pilot.map((r) => r.natural_key_v2));
  const narsnetKeys = new Set(narsnet.map((r) => r.natural_key_v2));
  const quarantineIds = new Set(quarantined.map((q) => q.step2c_record_id));
  const quarantineKeys = new Set(quarantined.map((q) => q.natural_key_v2));

  const errors = [];
  const seenKeys = new Set();
  const seenIds = new Set();
  const tableCounts = {};
  const organismCounts = {};
  const sourceCsvCounts = {};
  const regionSet = new Set();

  let duplicateKeyCount = 0;
  let duplicateIdCount = 0;
  let pilotCollisionCount = 0;
  let narsnetCollisionCount = 0;
  let quarantineLeakCount = 0;
  let missingFieldCount = 0;
  let missingSourceRefCount = 0;
  let polarityViolationCount = 0;
  let publishFlagViolationCount = 0;
  let invalidCountOrPctCount = 0;
  let smallSampleCount = 0;

  for (const r of validated) {
    // 1. Required fields & source reference completeness
    for (const field of REQUIRED_OBS_FIELDS) {
      if (r[field] === undefined || r[field] === null || String(r[field]).trim() === "") {
        missingFieldCount += 1;
        errors.push(`Missing required field '${field}' on ${r.step2c_record_id}`);
      }
    }
    if (
      !r.source_report_name ||
      !r.source_table_ref ||
      !r.pdf_page ||
      !r.printed_page ||
      !r.source_row_ref ||
      !r.source_row_ref.includes("#p")
    ) {
      missingSourceRefCount += 1;
      errors.push(`Incomplete source reference on ${r.step2c_record_id}`);
    }

    // 2. FK existence check
    if (!validOrgCodes.has(r.organism_code)) {
      errors.push(`Unknown organism FK '${r.organism_code}' on ${r.step2c_record_id}`);
    }
    if (!validAbxCodes.has(r.antibiotic_code)) {
      errors.push(`Unknown antibiotic FK '${r.antibiotic_code}' on ${r.step2c_record_id}`);
    }

    // 3. Duplicate ID / key & cross-batch collision checks
    if (seenIds.has(r.step2c_record_id)) {
      duplicateIdCount += 1;
      errors.push(`Duplicate record ID: ${r.step2c_record_id}`);
    }
    seenIds.add(r.step2c_record_id);

    if (seenKeys.has(r.natural_key_v2)) {
      duplicateKeyCount += 1;
      errors.push(`Duplicate natural key: ${r.natural_key_v2}`);
    }
    seenKeys.add(r.natural_key_v2);

    if (pilotKeys.has(r.natural_key_v2)) {
      pilotCollisionCount += 1;
      errors.push(`Collision with pilot_2023: ${r.natural_key_v2}`);
    }
    if (narsnetKeys.has(r.natural_key_v2)) {
      narsnetCollisionCount += 1;
      errors.push(`Collision with narsnet_step2a: ${r.natural_key_v2}`);
    }
    if (quarantineIds.has(r.step2c_record_id) || quarantineKeys.has(r.natural_key_v2)) {
      quarantineLeakCount += 1;
      errors.push(`Quarantined row leaked into validated: ${r.step2c_record_id}`);
    }

    // 4. Polarity & safety flags
    if (
      r.reported_measure_type !== "susceptible" ||
      r.number_resistant !== "" ||
      r.reported_resistance_pct !== ""
    ) {
      polarityViolationCount += 1;
      errors.push(`Polarity isolation violated on ${r.step2c_record_id}`);
    }
    if (
      r.is_published !== "false" ||
      r.publication_eligible !== "false" ||
      r.data_quality_status !== "pending"
    ) {
      publishFlagViolationCount += 1;
      errors.push(`Publication/pending safety flag violated on ${r.step2c_record_id}`);
    }

    // 5. Denominator, numerator, and verbatim percentage validation
    const tested = Number(r.number_tested);
    const num = Number(r.reported_numerator);
    const repPct = Number(r.reported_percentage);
    if (
      !Number.isInteger(tested) ||
      tested <= 0 ||
      !Number.isInteger(num) ||
      num < 0 ||
      num > tested ||
      !Number.isFinite(repPct) ||
      repPct < 0 ||
      repPct > 100 ||
      Math.abs(repPct - (num / tested) * 100) > 0.25
    ) {
      invalidCountOrPctCount += 1;
      errors.push(`Invalid count or percentage on ${r.step2c_record_id}`);
    }

    if (tested > 0 && tested < 30) smallSampleCount += 1;

    tableCounts[r.source_table_ref] = (tableCounts[r.source_table_ref] ?? 0) + 1;
    organismCounts[r.organism_name] = (organismCounts[r.organism_name] ?? 0) + 1;
    sourceCsvCounts[r.source_csv] = (sourceCsvCounts[r.source_csv] ?? 0) + 1;
    regionSet.add(r.subnational_region);
  }

  // Quarantine reason overlap (Venn) breakdown
  const quarantineVenn = {};
  const quarantineByTable = {};
  for (const q of quarantined) {
    const combo = q.blocking_reasons
      .split(";")
      .filter(Boolean)
      .map((s) => s.replace(/\(.*\)$/, ""))
      .sort()
      .join(" + ");
    quarantineVenn[combo] = (quarantineVenn[combo] ?? 0) + 1;
    quarantineByTable[q.source_table_ref] = (quarantineByTable[q.source_table_ref] ?? 0) + 1;
  }

  const pdfErrorRows = quarantined
    .filter((q) => q.blocking_reasons.includes("pct_diff_gt_1pp"))
    .map((q) => ({
      step2c_record_id: q.step2c_record_id,
      table: q.source_table_ref,
      organism_code: q.organism_code,
      antibiotic_code: q.antibiotic_code,
      subnational_region: q.subnational_region,
      printed: `${q.reported_numerator}/${q.number_tested} (${q.reported_percentage}%)`,
      blocking_reasons: q.blocking_reasons,
    }));

  const summary = {
    step: "Real-Data Step 2D — Reconciliation Audit & Offline Import SQL Draft",
    mode: "offline_dry_run_only",
    rawFilesModified: false,
    liveDatabaseTouched: false,
    susceptibilityConvertedToResistance: false,
    validationPassed: errors.length === 0,
    errorCount: errors.length,
    errors,
    reconciliation: {
      step2cValidated: validated.length,
      step2cQuarantined: quarantined.length,
      step2cAccountedTotal: validated.length + quarantined.length,
      expectedStep2cTotal: 612,
      bySourceCsv: sourceCsvCounts,
      byTable: Object.fromEntries(Object.entries(tableCounts).sort()),
      byOrganism: Object.fromEntries(Object.entries(organismCounts).sort()),
      distinctSubnationalRegions: regionSet.size,
      smallSampleLt30Rows: smallSampleCount,
    },
    quarantineReconciliation: {
      totalQuarantined: quarantined.length,
      byTable: Object.fromEntries(Object.entries(quarantineByTable).sort()),
      exactVennBreakdown: Object.fromEntries(Object.entries(quarantineVenn).sort()),
      pdfPrintingErrors: pdfErrorRows,
    },
    integrityChecks: {
      duplicateIdCount,
      duplicateKeyCount,
      pilotCollisionCount,
      narsnetCollisionCount,
      quarantineLeakCount,
      missingFieldCount,
      missingSourceRefCount,
      polarityViolationCount,
      publishFlagViolationCount,
      invalidCountOrPctCount,
    },
    combinedVerifiedUnpublishedPool: {
      pilot2023LiveStaged: pilot.length,
      narsnetStep2aDraftSql: narsnet.length,
      step2dIcmr2023DraftSql: validated.length,
      totalUniqueVerifiedObservations: pilot.length + narsnet.length + validated.length,
      byMeasureType: {
        resistant: narsnet.length,
        susceptible: pilot.filter((p) => p.reported_measure_type === "susceptible").length + validated.length,
        intermediate: pilot.filter((p) => p.reported_measure_type === "intermediate").length,
        non_susceptible: 0,
      },
    },
  };

  return { validated, quarantined, orgRefs, abxRefs, summary };
}

export function generateStep2DSql(reconciled) {
  const { validated, orgRefs, abxRefs, summary } = reconciled;
  if (!summary.validationPassed) {
    throw new Error(
      `Cannot generate Step 2D SQL draft with ${summary.errorCount} validation error(s): ${summary.errors[0]}`
    );
  }
  const t310 = summary.reconciliation.byTable["Table 3.10"] ?? 0;
  const t311 = summary.reconciliation.byTable["Table 3.11"] ?? 0;
  const t73 = summary.reconciliation.byTable["Table 7.3"] ?? 0;
  const t79 = summary.reconciliation.byTable["Table 7.9"] ?? 0;

  const lines = [
    "-- =============================================================================",
    "-- AMR Sentinel — Real-Data Step 2D: Hardened Offline Import SQL Draft",
    "-- =============================================================================",
    "-- Dataset: ICMR-AMRSN Annual Report 2023 (Tables 3.10, 3.11, 7.3, 7.9)",
    `-- Eligible records included: ${validated.length} susceptible (% S) observations`,
    `--   - Table 3.10 (E. coli RC-wise):        ${t310}`,
    `--   - Table 3.11 (K. pneumoniae RC-wise):  ${t311}`,
    `--   - Table 7.3  (S. aureus RC-wise):      ${t73}`,
    `--   - Table 7.9  (MRSA 2017–2023 trend):    ${t79}`,
    `-- Quarantined & EXCLUDED: ${summary.quarantineReconciliation.totalQuarantined} rows`,
    "--   (32 suppressed % only, 14 zero-denom only, 12 both, 3 PDF printing errors)",
    "--",
    "-- Prerequisites:",
    "--   - Migrations 0001–0005 MUST already be applied on target Supabase DB.",
    "--   - Safe to run before or after pilot 2023 (164 rows) and Step 2A (90 rows).",
    "--",
    "-- Safety Guarantees:",
    "--   - Atomic single transaction (BEGIN ... COMMIT); any failed assertion rolls back.",
    "--   - Fully idempotent (ON CONFLICT DO NOTHING); never overwrites live pilot data.",
    "--   - Strict polarity preservation: reported_measure_type = 'susceptible',",
    "--     number_resistant = NULL, reported_resistance_pct = NULL.",
    "--   - Exact verbatim reported_percentage preserved as printed in the 2023 PDF.",
    "--   - Every new row inserted with:",
    "--       data_quality_status  = 'pending'",
    "--       publication_eligible = false",
    "--       is_published         = false",
    "--",
    "-- DO NOT EXECUTE AUTOMATICALLY. Gate G2 remains pending.",
    "-- =============================================================================",
    "",
    "BEGIN;",
    "",
    "-- 1. Ensure country, data source, and 2023 dataset exist (unpublished draft)",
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
    "-- 2. Ensure parent species exist before MRSA phenotype subset (unpublished)",
  ];

  for (const o of orgRefs.filter((x) => x.is_phenotype_subset !== "true")) {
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
  for (const o of orgRefs.filter((x) => x.is_phenotype_subset === "true")) {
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
  lines.push(`-- 4. Insert ${validated.length} eligible susceptible (% S) observations (unpublished, pending)`);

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
  lines.push("-- 5. Hardened per-table, polarity, provenance & quarantine assertions");
  lines.push("DO $$");
  lines.push("DECLARE");
  lines.push("  v_total integer;");
  lines.push("  v_t310 integer;");
  lines.push("  v_t311 integer;");
  lines.push("  v_t73 integer;");
  lines.push("  v_t79 integer;");
  lines.push("  v_published integer;");
  lines.push("  v_eligible integer;");
  lines.push("  v_non_pending integer;");
  lines.push("  v_bad_polarity integer;");
  lines.push("  v_missing_pct integer;");
  lines.push("  v_zero_denom integer;");
  lines.push("  v_pdf_err_leaks integer;");
  lines.push("BEGIN");
  lines.push("  SELECT count(*),");
  lines.push("         count(*) FILTER (WHERE ro.source_table_ref = 'Table 3.10'),");
  lines.push("         count(*) FILTER (WHERE ro.source_table_ref = 'Table 3.11'),");
  lines.push("         count(*) FILTER (WHERE ro.source_table_ref = 'Table 7.3'),");
  lines.push("         count(*) FILTER (WHERE ro.source_table_ref = 'Table 7.9'),");
  lines.push("         count(*) FILTER (WHERE ro.is_published = true),");
  lines.push("         count(*) FILTER (WHERE ro.publication_eligible = true),");
  lines.push("         count(*) FILTER (WHERE ro.data_quality_status <> 'pending'),");
  lines.push("         count(*) FILTER (WHERE ro.reported_measure_type IS DISTINCT FROM 'susceptible' OR ro.number_resistant IS NOT NULL OR ro.reported_resistance_pct IS NOT NULL),");
  lines.push("         count(*) FILTER (WHERE ro.reported_percentage IS NULL),");
  lines.push("         count(*) FILTER (WHERE ro.number_tested IS NULL OR ro.number_tested <= 0),");
  lines.push("         count(*) FILTER (");
  lines.push("           WHERE (ro.source_table_ref = 'Table 3.11' AND ro.subnational_region = 'RC7' AND a.code = 'levofloxacin')");
  lines.push("              OR (ro.source_table_ref = 'Table 7.3' AND ro.subnational_region = 'RC2' AND a.code = 'tigecycline')");
  lines.push("              OR (ro.source_table_ref = 'Table 7.3' AND ro.subnational_region = 'RC3' AND a.code = 'teicoplanin')");
  lines.push("         )");
  lines.push("  INTO v_total, v_t310, v_t311, v_t73, v_t79, v_published, v_eligible, v_non_pending, v_bad_polarity, v_missing_pct, v_zero_denom, v_pdf_err_leaks");
  lines.push("  FROM public.resistance_observations ro");
  lines.push("  JOIN public.datasets d ON d.id = ro.dataset_id");
  lines.push("  JOIN public.antibiotics a ON a.id = ro.antibiotic_id");
  lines.push(`  WHERE d.slug = '${DATASET_SLUG}'`);
  lines.push("    AND ro.source_table_ref IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9');");
  lines.push("");
  lines.push(`  IF v_total <> ${validated.length} OR v_t310 <> ${t310} OR v_t311 <> ${t311} OR v_t73 <> ${t73} OR v_t79 <> ${t79} THEN`);
  lines.push(`    RAISE EXCEPTION 'Step 2D count mismatch: total=% (exp ${validated.length}), T3.10=%, T3.11=%, T7.3=%, T7.9=%', v_total, v_t310, v_t311, v_t73, v_t79;`);
  lines.push("  END IF;");
  lines.push("  IF v_published > 0 OR v_eligible > 0 OR v_non_pending > 0 THEN");
  lines.push("    RAISE EXCEPTION 'Safety check failed: Step 2D rows must stay unpublished, ineligible, and pending';");
  lines.push("  END IF;");
  lines.push("  IF v_bad_polarity > 0 THEN");
  lines.push("    RAISE EXCEPTION 'Polarity leak: % row(s) are not strictly susceptible with NULL resistance cols', v_bad_polarity;");
  lines.push("  END IF;");
  lines.push("  IF v_missing_pct > 0 OR v_zero_denom > 0 THEN");
  lines.push("    RAISE EXCEPTION 'Completeness failed: missing_pct=%, zero_denom=%', v_missing_pct, v_zero_denom;");
  lines.push("  END IF;");
  lines.push("  IF v_pdf_err_leaks > 0 THEN");
  lines.push("    RAISE EXCEPTION 'Quarantine breach: % known PDF-error row(s) leaked', v_pdf_err_leaks;");
  lines.push("  END IF;");
  lines.push(`  RAISE NOTICE 'OK: % Step 2D susceptible rows staged safely (T3.10=%, T3.11=%, T7.3=%, T7.9=%; unpublished, pending, zero leaks).', v_total, v_t310, v_t311, v_t73, v_t79;`);
  lines.push("END;");
  lines.push("$$;");
  lines.push("");
  lines.push("COMMIT;");
  lines.push("");

  return lines.join("\n");
}

function main() {
  const args = process.argv.slice(2);
  if (args.includes("--apply") || args.includes("--live")) {
    console.error(
      "REFUSED: Step 2D is strictly offline only. Execute data/processed/step2d_icmr_2023_import_draft.sql manually only after explicit human approval."
    );
    process.exit(1);
  }

  const writeFiles = args.includes("--write");
  const reconciled = reconcileStep2D();
  const sql = generateStep2DSql(reconciled);

  if (writeFiles) {
    fs.writeFileSync(
      DEFAULT_SUMMARY_OUT,
      `${JSON.stringify(reconciled.summary, null, 2)}\n`,
      "utf8"
    );
    fs.writeFileSync(DEFAULT_SQL_OUT, sql, "utf8");
  }

  console.log(
    JSON.stringify(
      {
        mode: writeFiles ? "offline_draft_written" : "dry_run_only",
        liveWritePerformed: false,
        validationPassed: reconciled.summary.validationPassed,
        reconciliation: reconciled.summary.reconciliation,
        quarantineVenn: reconciled.summary.quarantineReconciliation.exactVennBreakdown,
        combinedPool: reconciled.summary.combinedVerifiedUnpublishedPool,
      },
      null,
      2
    )
  );
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  main();
}
