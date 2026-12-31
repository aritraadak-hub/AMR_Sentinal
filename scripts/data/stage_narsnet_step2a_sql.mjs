/**
 * AMR Sentinel — Real-Data Step 2A-SQL: Offline Staged SQL Generator
 *
 * Reads (strictly read-only):
 *   - data/processed/narsnet_step2a_validated.csv            (90 validated % R rows)
 *   - data/processed/narsnet_step2a_quarantine.csv           (2 quarantined rows — strictly excluded)
 *   - data/processed/narsnet_step2a_organisms_reference.csv  (2 NCBI-verified organisms)
 *   - data/processed/narsnet_step2a_antibiotics_reference.csv (20 antibiotics: 10 WHO-verified + 10 reused pilot)
 *
 * Generates (offline only, NEVER executed against live Supabase):
 *   - data/processed/narsnet_step2a_staged_import.sql
 *
 * Safety Guarantees:
 *   - Defaults strictly to DRY-RUN mode; --apply / --live are refused.
 *   - Preserves resistance polarity ONLY (reported_measure_type = 'resistant').
 *   - Populates BOTH generic (reported_numerator, reported_percentage) AND
 *     resistance columns (number_resistant, reported_resistance_pct).
 *   - Enforces is_published = false, publication_eligible = false,
 *     data_quality_status = 'pending' on EVERY staged row.
 *   - Excludes both quarantined 2019 Table 6 Nitrofurantoin rows.
 *   - Uses BEGIN ... COMMIT, ON CONFLICT DO NOTHING, and fully qualified `ro.`
 *     aliases inside the Section 7 safety assertion block (Phase 04.9 lesson).
 */

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { parseCsv } from "./clean_amr_india.mjs";
import { buildNaturalKeyV2 } from "./verify_narsnet_step2a.mjs";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const REPO_ROOT = path.resolve(__dirname, "..", "..");

const VALIDATED_CSV = path.join(REPO_ROOT, "data", "processed", "narsnet_step2a_validated.csv");
const QUARANTINE_CSV = path.join(REPO_ROOT, "data", "processed", "narsnet_step2a_quarantine.csv");
const ORG_REF_CSV = path.join(REPO_ROOT, "data", "processed", "narsnet_step2a_organisms_reference.csv");
const ABX_REF_CSV = path.join(REPO_ROOT, "data", "processed", "narsnet_step2a_antibiotics_reference.csv");
export const DEFAULT_SQL_OUT = path.join(REPO_ROOT, "data", "processed", "narsnet_step2a_staged_import.sql");

export const NARSNET_DATA_SOURCE = {
  code: "narsnet",
  name: "National Antimicrobial Resistance Surveillance Network (NARS-Net India)",
  acronym: "NARS-Net",
  source_type: "national_surveillance",
  official_url: "https://ncdc.mohfw.gov.in/",
};

export const NARSNET_DATASETS = [
  {
    slug: "narsnet-india-annual-report-2019",
    title: "NARS-Net India Annual Report 2019 (Step 2A Verified % R Subset — Tables 4 & 6)",
    version: "2019-step2a-v1",
    coverage_start_year: 2019,
    coverage_end_year: 2019,
    source_url: "https://ncdc.mohfw.gov.in/uploads/pdf/amr37.pdf",
    expected_count: 36,
  },
  {
    slug: "narsnet-india-annual-report-2020",
    title: "NARS-Net India Annual Report 2020 (Step 2A Verified % R Subset — Tables 5 & 8)",
    version: "2020-step2a-v1",
    coverage_start_year: 2020,
    coverage_end_year: 2020,
    source_url: "https://ncdc.mohfw.gov.in/uploads/pdf/amr36.pdf",
    expected_count: 24,
  },
  {
    slug: "narsnet-india-annual-report-2021",
    title: "NARS-Net India Annual Report 2021 (Step 2A Verified % R Subset — Tables 4 & 6)",
    version: "2021-step2a-v1",
    coverage_start_year: 2021,
    coverage_end_year: 2021,
    source_url: "https://ncdc.mohfw.gov.in/uploads/pdf/amr35.pdf",
    expected_count: 30,
  },
];

const DATASET_SLUGS = new Set(NARSNET_DATASETS.map((d) => d.slug));
const ATC_REGEX = /^[A-Z][0-9]{2}([A-Z]([A-Z]([0-9]{2})?)?)?$/;
const VALID_AWARE = new Set(["access", "watch", "reserve", "not_classified"]);

function readCsvObjects(filePath) {
  const rows = parseCsv(fs.readFileSync(filePath, "utf8"));
  const headers = rows[0];
  return rows
    .slice(1)
    .filter((cols) => cols.length > 1 || (cols[0] ?? "").trim() !== "")
    .map((cols) => {
      const obj = {};
      headers.forEach((h, i) => {
        obj[h] = cols[i] ?? "";
      });
      return obj;
    });
}

function sqlLit(value) {
  if (value === null || value === undefined || value === "") return "NULL";
  return `'${String(value).replace(/'/g, "''")}'`;
}

function sqlInt(value) {
  if (value === null || value === undefined || value === "") return "NULL";
  const n = Number(value);
  if (!Number.isInteger(n)) {
    throw new Error(`Expected integer SQL value, got: ${value}`);
  }
  return String(n);
}

function sqlNum(value) {
  if (value === null || value === undefined || value === "") return "NULL";
  const n = Number(value);
  if (!Number.isFinite(n)) {
    throw new Error(`Expected numeric SQL value, got: ${value}`);
  }
  return String(n);
}

function sqlBool(value) {
  if (value === null || value === undefined || value === "") return "NULL";
  if (value === true || value === "true") return "true";
  if (value === false || value === "false") return "false";
  throw new Error(`Expected boolean SQL value, got: ${value}`);
}

function sqlTextArray(commaOrSemicolonList) {
  const items = String(commaOrSemicolonList || "")
    .split(/;|\s*,(?![^()]*\))/)
    .map((s) => s.trim())
    .filter(Boolean);
  if (items.length === 0) return "'{}'::text[]";
  return `ARRAY[${items.map(sqlLit).join(", ")}]::text[]`;
}

export function validateAndPrepareStep2ASql({
  validatedCsvPath = VALIDATED_CSV,
  quarantineCsvPath = QUARANTINE_CSV,
  orgRefCsvPath = ORG_REF_CSV,
  abxRefCsvPath = ABX_REF_CSV,
  rowsOverride = null,
} = {}) {
  const rows = rowsOverride ?? readCsvObjects(validatedCsvPath);
  const quarantined = readCsvObjects(quarantineCsvPath);
  const orgRefs = readCsvObjects(orgRefCsvPath);
  const abxRefs = readCsvObjects(abxRefCsvPath);

  const validOrgCodes = new Set(orgRefs.map((r) => r.code));
  const validAbxCodes = new Set(abxRefs.map((r) => r.code));
  const quarantinedIds = new Set(quarantined.map((q) => q.step2a_record_id));
  const quarantinedKeys = new Set(quarantined.map((q) => q.natural_key_v2));

  const errors = [];
  const duplicates = [];
  const ready = [];
  const seenKeys = new Set();
  const perDataset = Object.fromEntries(NARSNET_DATASETS.map((d) => [d.slug, 0]));

  // Validate reference tables first
  const seenTaxIds = new Set();
  for (const o of orgRefs) {
    if (o.is_published !== "false") {
      errors.push({ ref: o.code, errors: ["organism is_published must be false"] });
    }
    if (o.ncbi_taxon_id !== "") {
      const tid = Number(o.ncbi_taxon_id);
      if (!Number.isInteger(tid) || tid <= 0) {
        errors.push({ ref: o.code, errors: [`invalid ncbi_taxon_id: ${o.ncbi_taxon_id}`] });
      }
      if (seenTaxIds.has(tid)) {
        errors.push({ ref: o.code, errors: [`duplicate ncbi_taxon_id: ${tid}`] });
      }
      seenTaxIds.add(tid);
    }
  }

  for (const a of abxRefs) {
    if (a.is_published !== "false") {
      errors.push({ ref: a.code, errors: ["antibiotic is_published must be false"] });
    }
    if (a.atc_code !== "" && !ATC_REGEX.test(a.atc_code)) {
      errors.push({ ref: a.code, errors: [`invalid ATC code format: ${a.atc_code}`] });
    }
    if (a.aware_category !== "" && !VALID_AWARE.has(a.aware_category)) {
      errors.push({ ref: a.code, errors: [`invalid aware_category: ${a.aware_category}`] });
    }
  }

  for (const r of rows) {
    const rowErrors = [];

    if (quarantinedIds.has(r.step2a_record_id) || quarantinedKeys.has(r.natural_key_v2)) {
      rowErrors.push(`Quarantined record leaked into staged input: ${r.step2a_record_id}`);
    }
    if (r.country_iso3 !== "IND") {
      rowErrors.push(`Unsupported country_iso3: ${r.country_iso3}`);
    }
    if (!DATASET_SLUGS.has(r.dataset_slug)) {
      rowErrors.push(`Unexpected dataset_slug: ${r.dataset_slug}`);
    }
    if (r.data_source_code !== NARSNET_DATA_SOURCE.code) {
      rowErrors.push(`Unexpected data_source_code: ${r.data_source_code}`);
    }
    if (!validOrgCodes.has(r.organism_code)) {
      rowErrors.push(`Missing organism FK reference: ${r.organism_code}`);
    }
    if (!validAbxCodes.has(r.antibiotic_code)) {
      rowErrors.push(`Missing antibiotic FK reference: ${r.antibiotic_code}`);
    }

    // Strict polarity enforcement — NARS-Net Step 2A is strictly resistant (% R)
    if (r.reported_measure_type !== "resistant") {
      rowErrors.push(`Non-resistant polarity blocked: ${r.reported_measure_type}`);
    }
    const tested = Number(r.number_tested);
    const num = Number(r.reported_numerator);
    const resNum = Number(r.number_resistant);
    const repPct = Number(r.reported_percentage);
    const resPct = Number(r.reported_resistance_pct);

    if (!Number.isInteger(tested) || tested <= 0) {
      rowErrors.push(`Invalid denominator number_tested: ${r.number_tested}`);
    }
    if (!Number.isInteger(num) || num < 0 || num > tested) {
      rowErrors.push(`Invalid numerator: ${r.reported_numerator}/${r.number_tested}`);
    }
    if (resNum !== num) {
      rowErrors.push(`number_resistant (${resNum}) !== reported_numerator (${num})`);
    }
    if (!Number.isFinite(repPct) || repPct < 0 || repPct > 100) {
      rowErrors.push(`Invalid reported_percentage: ${r.reported_percentage}`);
    }
    if (resPct !== repPct) {
      rowErrors.push(`reported_resistance_pct (${resPct}) !== reported_percentage (${repPct})`);
    }
    if (tested > 0 && Number.isFinite(repPct)) {
      const calcPct = (num / tested) * 100;
      if (Math.abs(calcPct - repPct) > 0.25) {
        rowErrors.push(`Percentage discrepancy > 0.25 pp: rep=${repPct}, calc=${calcPct.toFixed(3)}`);
      }
    }

    // Safety flags
    if (r.is_published !== "false") {
      rowErrors.push(`is_published must be false on ${r.step2a_record_id}`);
    }
    if (r.publication_eligible !== "false") {
      rowErrors.push(`publication_eligible must be false on ${r.step2a_record_id}`);
    }
    if (r.data_quality_status !== "pending") {
      rowErrors.push(`data_quality_status must be 'pending' on ${r.step2a_record_id}`);
    }
    if (r.pdf_visual_check !== "exact_pdf_match") {
      rowErrors.push(`Missing exact_pdf_match on ${r.step2a_record_id}`);
    }

    // Provenance completeness
    if (
      !r.source_report_name ||
      !r.source_table_ref ||
      !r.pdf_page ||
      !r.printed_page ||
      !r.source_row_ref
    ) {
      rowErrors.push(`Incomplete provenance on ${r.step2a_record_id}`);
    }

    if (rowErrors.length > 0) {
      errors.push({ step2a_record_id: r.step2a_record_id, errors: rowErrors });
      continue;
    }

    const key = buildNaturalKeyV2(r);
    if (seenKeys.has(key)) {
      duplicates.push({ step2a_record_id: r.step2a_record_id, natural_key_v2: key });
      continue;
    }
    seenKeys.add(key);
    perDataset[r.dataset_slug] += 1;
    ready.push(r);
  }

  return {
    totalInput: rows.length,
    quarantineCount: quarantined.length,
    readyCount: ready.length,
    duplicateCount: duplicates.length,
    errorCount: errors.length,
    orgRefCount: orgRefs.length,
    abxRefCount: abxRefs.length,
    perDataset,
    ready,
    quarantined,
    duplicates,
    errors,
    orgRefs,
    abxRefs,
  };
}

export function generateStep2AStagedSql(prepared) {
  if (prepared.errorCount > 0) {
    throw new Error(`Cannot generate SQL with ${prepared.errorCount} validation error(s).`);
  }
  if (prepared.duplicateCount > 0) {
    throw new Error(`Cannot generate SQL with ${prepared.duplicateCount} duplicate natural key(s).`);
  }
  if (prepared.readyCount !== 90) {
    throw new Error(`Expected exactly 90 validated rows, got ${prepared.readyCount}.`);
  }
  for (const ds of NARSNET_DATASETS) {
    if (prepared.perDataset[ds.slug] !== ds.expected_count) {
      throw new Error(
        `Dataset ${ds.slug} expected ${ds.expected_count} rows, got ${prepared.perDataset[ds.slug]}`
      );
    }
  }

  const lines = [
    "-- =============================================================================",
    "-- AMR Sentinel — Real-Data Step 2A-SQL: NARS-Net Staged Import (DRAFT ONLY)",
    "-- =============================================================================",
    "-- Source:",
    "--   - data/processed/narsnet_step2a_validated.csv (90 PDF-verified % R rows)",
    "--   - Quarantined & EXCLUDED: 2 rows (2019 amr37.pdf Table 6 Nitrofurantoin)",
    "-- Prerequisites:",
    "--   - Migrations 0001–0005 MUST be applied before running this file.",
    "-- Guarantees:",
    "--   - Transactional (BEGIN ... COMMIT) with automatic rollback on any error.",
    "--   - Idempotent: ON CONFLICT DO NOTHING prevents duplicate rows on rerun",
    "--     and NEVER overwrites existing pilot 2023 reference rows.",
    "--   - Every observation inserted with:",
    "--       reported_measure_type = 'resistant' (ZERO S/I -> R conversions)",
    "--       is_published = false",
    "--       publication_eligible = false",
    "--       data_quality_status = 'pending'",
    "--   - derived_reported_percentage generated automatically by PostgreSQL.",
    "-- Expected observation rows staged: 90 (2019: 36, 2020: 24, 2021: 30)",
    "--",
    "-- DO NOT EXECUTE AUTOMATICALLY. Gate G2 remains pending.",
    "-- Run manually in Supabase SQL Editor ONLY after explicit human approval.",
    "-- =============================================================================",
    "",
    "BEGIN;",
    "",
    "-- 1. Ensure India country reference exists (unpublished draft)",
    "INSERT INTO public.countries (iso3_code, iso2_code, numeric_code, name, official_name, is_published)",
    "VALUES ('IND', 'IN', '356', 'India', 'Republic of India', false)",
    "ON CONFLICT (iso3_code) DO NOTHING;",
    "",
    "-- 2. Ensure NARS-Net data source exists (unpublished draft)",
    "INSERT INTO public.data_sources (code, name, acronym, source_type, official_url, is_published)",
    `VALUES (${sqlLit(NARSNET_DATA_SOURCE.code)}, ${sqlLit(NARSNET_DATA_SOURCE.name)}, ${sqlLit(NARSNET_DATA_SOURCE.acronym)}, ${sqlLit(NARSNET_DATA_SOURCE.source_type)}, ${sqlLit(NARSNET_DATA_SOURCE.official_url)}, false)`,
    "ON CONFLICT (code) DO NOTHING;",
    "",
    "-- 3. Ensure 3 NARS-Net annual report datasets exist (draft, unpublished)",
  ];

  for (const ds of NARSNET_DATASETS) {
    lines.push(
      "INSERT INTO public.datasets (",
      "  data_source_id, slug, title, version, coverage_start_year, coverage_end_year,",
      "  source_url, status, validation_status, record_count, is_published",
      ")",
      "SELECT",
      "  ds.id,",
      `  ${sqlLit(ds.slug)},`,
      `  ${sqlLit(ds.title)},`,
      `  ${sqlLit(ds.version)},`,
      `  ${ds.coverage_start_year},`,
      `  ${ds.coverage_end_year},`,
      `  ${sqlLit(ds.source_url)},`,
      "  'draft',",
      "  'pending',",
      `  ${ds.expected_count},`,
      "  false",
      "FROM public.data_sources ds",
      `WHERE ds.code = ${sqlLit(NARSNET_DATA_SOURCE.code)}`,
      "ON CONFLICT (slug) DO NOTHING;"
    );
  }

  lines.push("");
  lines.push("-- 4. Ensure 2 NCBI-verified NARS-Net organisms exist (unpublished)");

  for (const o of prepared.orgRefs) {
    lines.push(
      "INSERT INTO public.organisms (",
      "  code, scientific_name, common_name, taxonomic_rank, gram_status,",
      "  ncbi_taxon_id, who_priority_tier, is_phenotype_subset, description, is_published",
      ") VALUES (",
      `  ${sqlLit(o.code)}, ${sqlLit(o.scientific_name)}, ${sqlLit(o.common_name)},`,
      `  ${sqlLit(o.taxonomic_rank)}, ${sqlLit(o.gram_status)},`,
      `  ${sqlInt(o.ncbi_taxon_id)}, ${sqlLit(o.who_priority_tier)},`,
      `  ${sqlBool(o.is_phenotype_subset)}, ${sqlLit(o.notes)}, false`,
      ") ON CONFLICT (code) DO NOTHING;"
    );
  }

  lines.push("");
  lines.push(
    "-- 5. Ensure 20 antibiotics exist (unpublished; 10 WHO-verified new + 10 reused pilot refs left NULL)"
  );

  for (const a of prepared.abxRefs) {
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
  lines.push(
    "-- 6. Stage 90 verified NARS-Net % R observations (strictly unpublished, pending)"
  );

  for (const r of prepared.ready) {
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
      `  ${sqlLit(r.reported_measure_type)}, ${sqlLit(r.specimen_category)}, ${sqlLit(r.specimen_scope)},`,
      `  ${sqlLit(r.care_setting)}, ${sqlLit(r.subnational_region)}, ${sqlLit(r.age_group)}, ${sqlLit(r.stratification_label)},`,
      `  ${sqlInt(r.number_tested)}, ${sqlInt(r.reported_numerator)}, ${sqlNum(r.reported_percentage)},`,
      `  ${sqlInt(r.number_resistant)}, ${sqlNum(r.reported_resistance_pct)},`,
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
  lines.push("-- 7. Exact accounting & safety assertion (rolls back entire txn if violated)");
  lines.push("DO $$");
  lines.push("DECLARE");
  lines.push("  v_total integer;");
  lines.push("  v_2019 integer;");
  lines.push("  v_2020 integer;");
  lines.push("  v_2021 integer;");
  lines.push("  v_published integer;");
  lines.push("  v_eligible integer;");
  lines.push("  v_non_pending integer;");
  lines.push("  v_non_resistant integer;");
  lines.push("  v_mismatch_counts integer;");
  lines.push("  v_quarantined_leaks integer;");
  lines.push("BEGIN");
  lines.push("  SELECT count(*),");
  lines.push("         count(*) FILTER (WHERE d.slug = 'narsnet-india-annual-report-2019'),");
  lines.push("         count(*) FILTER (WHERE d.slug = 'narsnet-india-annual-report-2020'),");
  lines.push("         count(*) FILTER (WHERE d.slug = 'narsnet-india-annual-report-2021'),");
  lines.push("         count(*) FILTER (WHERE ro.is_published = true),");
  lines.push("         count(*) FILTER (WHERE ro.publication_eligible = true),");
  lines.push("         count(*) FILTER (WHERE ro.data_quality_status <> 'pending'),");
  lines.push("         count(*) FILTER (WHERE ro.reported_measure_type IS DISTINCT FROM 'resistant'),");
  lines.push("         count(*) FILTER (WHERE ro.number_resistant IS DISTINCT FROM ro.reported_numerator OR ro.reported_resistance_pct IS DISTINCT FROM ro.reported_percentage),");
  lines.push("         count(*) FILTER (WHERE d.slug = 'narsnet-india-annual-report-2019' AND a.code = 'nitrofurantoin')");
  lines.push("  INTO v_total, v_2019, v_2020, v_2021, v_published, v_eligible, v_non_pending, v_non_resistant, v_mismatch_counts, v_quarantined_leaks");
  lines.push("  FROM public.resistance_observations ro");
  lines.push("  JOIN public.datasets d ON d.id = ro.dataset_id");
  lines.push("  JOIN public.antibiotics a ON a.id = ro.antibiotic_id");
  lines.push("  WHERE d.slug IN (");
  lines.push("    'narsnet-india-annual-report-2019',");
  lines.push("    'narsnet-india-annual-report-2020',");
  lines.push("    'narsnet-india-annual-report-2021'");
  lines.push("  );");
  lines.push("");
  lines.push("  IF v_total <> 90 OR v_2019 <> 36 OR v_2020 <> 24 OR v_2021 <> 30 THEN");
  lines.push("    RAISE EXCEPTION 'Expected 90 staged NARS-Net rows (36/24/30), found total=%, 2019=%, 2020=%, 2021=%', v_total, v_2019, v_2020, v_2021;");
  lines.push("  END IF;");
  lines.push("  IF v_published > 0 OR v_eligible > 0 OR v_non_pending > 0 THEN");
  lines.push("    RAISE EXCEPTION 'Safety check failed: NARS-Net rows must remain unpublished, ineligible, and pending';");
  lines.push("  END IF;");
  lines.push("  IF v_non_resistant > 0 THEN");
  lines.push("    RAISE EXCEPTION 'Polarity check failed: found % non-resistant row(s) in NARS-Net Step 2A', v_non_resistant;");
  lines.push("  END IF;");
  lines.push("  IF v_mismatch_counts > 0 THEN");
  lines.push("    RAISE EXCEPTION 'Count consistency failed: % row(s) differ between resistant and reported columns', v_mismatch_counts;");
  lines.push("  END IF;");
  lines.push("  IF v_quarantined_leaks > 0 THEN");
  lines.push("    RAISE EXCEPTION 'Quarantine breach: % 2019 Nitrofurantoin row(s) found', v_quarantined_leaks;");
  lines.push("  END IF;");
  lines.push("  RAISE NOTICE 'OK: % NARS-Net Step 2A rows staged safely (unpublished, ineligible, pending, resistant-only).', v_total;");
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
      "REFUSED: Step 2A-SQL is strictly offline only. Execute data/processed/narsnet_step2a_staged_import.sql manually in Supabase SQL Editor only after explicit approval."
    );
    process.exit(1);
  }

  const writeSql = args.includes("--write-sql");
  const prepared = validateAndPrepareStep2ASql();
  const sql = generateStep2AStagedSql(prepared);

  if (writeSql) {
    fs.writeFileSync(DEFAULT_SQL_OUT, sql, "utf8");
  }

  console.log(
    JSON.stringify(
      {
        mode: writeSql ? "offline_sql_written" : "dry_run_only",
        liveWritePerformed: false,
        sqlFile: writeSql ? "data/processed/narsnet_step2a_staged_import.sql" : null,
        totalInput: prepared.totalInput,
        quarantineExcluded: prepared.quarantineCount,
        readyCount: prepared.readyCount,
        duplicateCount: prepared.duplicateCount,
        errorCount: prepared.errorCount,
        perDataset: prepared.perDataset,
        orgRefCount: prepared.orgRefCount,
        abxRefCount: prepared.abxRefCount,
        allResistant: prepared.ready.every((r) => r.reported_measure_type === "resistant"),
        allUnpublished: prepared.ready.every((r) => r.is_published === "false"),
        allIneligible: prepared.ready.every((r) => r.publication_eligible === "false"),
        allPending: prepared.ready.every((r) => r.data_quality_status === "pending"),
      },
      null,
      2
    )
  );
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  main();
}
