/**
 * AMR Sentinel — Phase 04.5: Idempotent Staged Pilot Import Script
 *
 * Reads (strictly read-only):
 *   - data/processed/pilot_2023_validated.csv          (164 records)
 *   - data/processed/pilot_2023_organisms_reference.csv (4 verified organisms)
 *   - data/processed/pilot_2023_antibiotics_reference.csv (21 antibiotics)
 *
 * Defaults strictly to DRY-RUN mode (zero live DB calls, zero credentials needed).
 * Generates an atomic, idempotent, rollback-safe PostgreSQL staging SQL file:
 *   - data/processed/pilot_2023_staged_import.sql
 *
 * Safety Guarantees:
 *   - NEVER writes to live Supabase without explicit manual execution
 *   - NEVER converts susceptibility/intermediate into resistance
 *   - Enforces is_published = false, publication_eligible = false,
 *     data_quality_status = 'pending' on EVERY staged row
 *   - Validates all FKs, duplicates, counts, polarity isolation, and provenance
 *   - Uses BEGIN ... COMMIT with ON CONFLICT DO NOTHING and exact row assertions
 */

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { parseCsv } from "./clean_amr_india.mjs";
import { buildV2NaturalKey } from "./extract_pilot_2023.mjs";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const REPO_ROOT = path.resolve(__dirname, "..", "..");

const PILOT_CSV = path.join(
  REPO_ROOT,
  "data",
  "processed",
  "pilot_2023_validated.csv"
);
const ORG_REF_CSV = path.join(
  REPO_ROOT,
  "data",
  "processed",
  "pilot_2023_organisms_reference.csv"
);
const ABX_REF_CSV = path.join(
  REPO_ROOT,
  "data",
  "processed",
  "pilot_2023_antibiotics_reference.csv"
);
const DEFAULT_SQL_OUT = path.join(
  REPO_ROOT,
  "data",
  "processed",
  "pilot_2023_staged_import.sql"
);

const DATA_SOURCE = {
  code: "icmr-amrsn",
  name: "Indian Council of Medical Research — Antimicrobial Resistance Surveillance & Research Network",
  acronym: "ICMR-AMRSN",
  source_type: "national_surveillance",
};

const DATASET = {
  slug: "icmr-amrsn-annual-report-2023",
  title: "ICMR-AMRSN Annual Report 2023 (Pilot Subset — Tables 3.7, 4.1, 5.1, 5.2)",
  version: "2023-pilot-v1",
  status: "draft",
  validation_status: "pending",
  coverage_start_year: 2017,
  coverage_end_year: 2023,
};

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

function sqlTextArray(semiColonList) {
  const items = String(semiColonList || "")
    .split(";")
    .map((s) => s.trim())
    .filter(Boolean);
  if (items.length === 0) return "'{}'::text[]";
  return `ARRAY[${items.map(sqlLit).join(", ")}]::text[]`;
}

export function validateAndPreparePilotImport({
  pilotCsvPath = PILOT_CSV,
  orgRefCsvPath = ORG_REF_CSV,
  abxRefCsvPath = ABX_REF_CSV,
  rowsOverride = null,
} = {}) {
  const pilotRows = rowsOverride ?? readCsvObjects(pilotCsvPath);
  const orgRefs = readCsvObjects(orgRefCsvPath);
  const abxRefs = readCsvObjects(abxRefCsvPath);

  const validOrgCodes = new Set(orgRefs.map((r) => r.code));
  const validAbxCodes = new Set(abxRefs.map((r) => r.code));

  const seenNaturalKeys = new Set();
  const ready = [];
  const duplicates = [];
  const errors = [];

  for (const r of pilotRows) {
    const rowErrors = [];

    // Foreign key validation
    if (r.country_iso3 !== "IND") {
      rowErrors.push(`Unsupported country_iso3: ${r.country_iso3}`);
    }
    if (r.dataset_slug !== DATASET.slug) {
      rowErrors.push(`Unexpected dataset_slug: ${r.dataset_slug}`);
    }
    if (!validOrgCodes.has(r.organism_code)) {
      rowErrors.push(`Missing organism FK reference: ${r.organism_code}`);
    }
    if (!validAbxCodes.has(r.antibiotic_code)) {
      rowErrors.push(`Missing antibiotic FK reference: ${r.antibiotic_code}`);
    }

    // Polarity & safety enforcement
    if (
      !["susceptible", "intermediate", "resistant", "non_susceptible"].includes(
        r.reported_measure_type
      )
    ) {
      rowErrors.push(
        `Invalid reported_measure_type: ${r.reported_measure_type}`
      );
    }
    if (
      r.reported_measure_type !== "resistant" &&
      (r.number_resistant !== "" || r.reported_resistance_pct !== "")
    ) {
      rowErrors.push(
        `Polarity isolation violated on ${r.pilot_record_id}`
      );
    }
    if (r.is_published !== "false") {
      rowErrors.push(`is_published must be false on ${r.pilot_record_id}`);
    }
    if (r.publication_eligible !== "false") {
      rowErrors.push(
        `publication_eligible must be false on ${r.pilot_record_id}`
      );
    }
    if (r.data_quality_status !== "pending") {
      rowErrors.push(
        `data_quality_status must be 'pending' on ${r.pilot_record_id}`
      );
    }

    // Provenance check
    if (
      !r.source_report_name ||
      !r.source_table_ref ||
      !r.pdf_page ||
      !r.printed_page ||
      !r.source_row_ref
    ) {
      rowErrors.push(`Incomplete provenance on ${r.pilot_record_id}`);
    }

    if (rowErrors.length > 0) {
      errors.push({ pilot_record_id: r.pilot_record_id, errors: rowErrors });
      continue;
    }

    const key = buildV2NaturalKey(r);
    if (seenNaturalKeys.has(key)) {
      duplicates.push({
        pilot_record_id: r.pilot_record_id,
        natural_key_v2: key,
      });
      continue;
    }
    seenNaturalKeys.add(key);
    ready.push(r);
  }

  return {
    totalInput: pilotRows.length,
    readyCount: ready.length,
    duplicateCount: duplicates.length,
    errorCount: errors.length,
    orgRefCount: orgRefs.length,
    abxRefCount: abxRefs.length,
    ready,
    duplicates,
    errors,
    orgRefs,
    abxRefs,
  };
}

export function generateStagedSqlBundle(prepared) {
  if (prepared.errorCount > 0) {
    throw new Error(
      `Cannot generate SQL bundle with ${prepared.errorCount} validation error(s).`
    );
  }

  const lines = [
    "-- =============================================================================",
    "-- AMR Sentinel — Phase 04.5 Staged Pilot Import (UNPUBLISHED DRAFT ONLY)",
    "-- =============================================================================",
    "-- Prerequisites:",
    "--   - Migrations 0001–0005 MUST be applied before running this file.",
    "-- Guarantees:",
    "--   - Transactional (BEGIN ... COMMIT) with automatic rollback on any error.",
    "--   - Idempotent: ON CONFLICT DO NOTHING prevents duplicate rows on rerun.",
    "--   - Every record inserted with:",
    "--       is_published = false",
    "--       publication_eligible = false",
    "--       data_quality_status = 'pending'",
    "--   - Zero S/I -> R conversions; derived_reported_percentage generated by DB.",
    `-- Expected observation rows staged: ${prepared.readyCount}`,
    "--",
    "-- DO NOT EXECUTE AUTOMATICALLY. Run manually in Supabase SQL Editor only",
    "-- after reviewing and verifying Migration 0005.",
    "-- =============================================================================",
    "",
    "BEGIN;",
    "",
    "-- 1. Ensure India country reference exists (unpublished draft)",
    "INSERT INTO public.countries (iso3_code, iso2_code, numeric_code, name, official_name, is_published)",
    "VALUES ('IND', 'IN', '356', 'India', 'Republic of India', false)",
    "ON CONFLICT (iso3_code) DO NOTHING;",
    "",
    "-- 2. Ensure ICMR-AMRSN data source exists (unpublished draft)",
    "INSERT INTO public.data_sources (code, name, acronym, source_type, is_published)",
    `VALUES (${sqlLit(DATA_SOURCE.code)}, ${sqlLit(DATA_SOURCE.name)}, ${sqlLit(DATA_SOURCE.acronym)}, ${sqlLit(DATA_SOURCE.source_type)}, false)`,
    "ON CONFLICT (code) DO NOTHING;",
    "",
    "-- 3. Ensure pilot dataset record exists (draft, unpublished)",
    "INSERT INTO public.datasets (",
    "  data_source_id, slug, title, version, coverage_start_year, coverage_end_year,",
    "  status, validation_status, record_count, is_published",
    ")",
    "SELECT",
    "  ds.id,",
    `  ${sqlLit(DATASET.slug)},`,
    `  ${sqlLit(DATASET.title)},`,
    `  ${sqlLit(DATASET.version)},`,
    `  ${DATASET.coverage_start_year},`,
    `  ${DATASET.coverage_end_year},`,
    `  ${sqlLit(DATASET.status)},`,
    `  ${sqlLit(DATASET.validation_status)},`,
    `  ${prepared.readyCount},`,
    "  false",
    "FROM public.data_sources ds",
    `WHERE ds.code = ${sqlLit(DATA_SOURCE.code)}`,
    "ON CONFLICT (slug) DO NOTHING;",
    "",
    "-- 4. Ensure verified pilot organisms exist (unpublished)",
  ];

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
  lines.push("-- 5. Ensure pilot antibiotics exist (unpublished; only verified WHO codes populated)");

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
    `-- 6. Stage ${prepared.readyCount} verified pilot observations (strictly unpublished, pending)`
  );

  for (const r of prepared.ready) {
    const qualityFlags = r.warning_flags || "";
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
      "  NULL, NULL,",
      "  'pending', false, false,",
      `  ${sqlTextArray(qualityFlags)}, ${sqlLit(r.source_report_name)}, ${sqlLit(r.source_table_ref)},`,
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
  lines.push("  v_published integer;");
  lines.push("  v_eligible integer;");
  lines.push("  v_non_pending integer;");
  lines.push("  v_bad_polarity integer;");
  lines.push("BEGIN");
  lines.push("  SELECT count(*),");
  lines.push("         count(*) FILTER (WHERE ro.is_published = true),");
  lines.push("         count(*) FILTER (WHERE ro.publication_eligible = true),");
  lines.push("         count(*) FILTER (WHERE ro.data_quality_status <> 'pending'),");
  lines.push("         count(*) FILTER (WHERE ro.reported_measure_type <> 'resistant' AND (ro.number_resistant IS NOT NULL OR ro.reported_resistance_pct IS NOT NULL))");
  lines.push("  INTO v_total, v_published, v_eligible, v_non_pending, v_bad_polarity");
  lines.push("  FROM public.resistance_observations ro");
  lines.push("  JOIN public.datasets d ON d.id = ro.dataset_id");
  lines.push(`  WHERE d.slug = ${sqlLit(DATASET.slug)};`);
  lines.push("");
  lines.push(`  IF v_total <> ${prepared.readyCount} THEN`);
  lines.push(`    RAISE EXCEPTION 'Expected exactly ${prepared.readyCount} staged rows for pilot dataset, found %', v_total;`);
  lines.push("  END IF;");
  lines.push("  IF v_published > 0 OR v_eligible > 0 OR v_non_pending > 0 THEN");
  lines.push("    RAISE EXCEPTION 'Safety check failed: pilot rows must remain unpublished, ineligible, and pending';");
  lines.push("  END IF;");
  lines.push("  IF v_bad_polarity > 0 THEN");
  lines.push("    RAISE EXCEPTION 'Safety check failed: S/I/NS rows contain resistance-only values';");
  lines.push("  END IF;");
  lines.push(`  RAISE NOTICE 'OK: % pilot rows staged safely (unpublished, ineligible, pending).', v_total;`);
  lines.push("END;");
  lines.push("$$;");
  lines.push("");
  lines.push("COMMIT;");
  lines.push("");

  return lines.join("\n");
}

export function runPilotImportCli(args = process.argv.slice(2)) {
  const applyRequested = args.includes("--apply");
  if (applyRequested) {
    throw new Error(
      "Direct live --apply execution is disabled in Phase 04.5. Review and run data/processed/pilot_2023_staged_import.sql manually in Supabase SQL Editor after Migration 0005 is approved and verified."
    );
  }

  const writeSql = args.includes("--write-sql");
  const prepared = validateAndPreparePilotImport();

  if (writeSql) {
    const sql = generateStagedSqlBundle(prepared);
    fs.writeFileSync(DEFAULT_SQL_OUT, sql, "utf8");
  }

  return {
    mode: "dry_run",
    liveWritePerformed: false,
    sqlBundleWritten: writeSql ? DEFAULT_SQL_OUT : null,
    totalInput: prepared.totalInput,
    readyCount: prepared.readyCount,
    duplicateCount: prepared.duplicateCount,
    errorCount: prepared.errorCount,
    orgRefCount: prepared.orgRefCount,
    abxRefCount: prepared.abxRefCount,
    allUnpublished: prepared.ready.every((r) => r.is_published === "false"),
    allIneligible: prepared.ready.every(
      (r) => r.publication_eligible === "false"
    ),
    allPending: prepared.ready.every(
      (r) => r.data_quality_status === "pending"
    ),
  };
}

const isDirectRun =
  process.argv[1] && path.resolve(process.argv[1]) === __filename;

if (isDirectRun) {
  const summary = runPilotImportCli();
  console.log("=== AMR Sentinel Phase 04.5 Pilot Import Summary ===");
  console.log(JSON.stringify(summary, null, 2));
}
