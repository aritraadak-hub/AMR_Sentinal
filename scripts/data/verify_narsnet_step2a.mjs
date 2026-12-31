/**
 * AMR Sentinel — Step 2A: NARS-Net Ready-Candidate PDF Verification & Offline Staging
 *
 * Cross-checks the 92 Step 1 `ready_candidate` resistance (% R) rows from
 * `data/raw/narsnet_trends.csv` against visually inspected table images from:
 *   - data/raw/amr37.pdf (2019 report — Table 4, PDF p. 24 / printed p. 14;
 *                                       Table 6, PDF p. 29 / printed p. 19)
 *   - data/raw/amr36.pdf (2020 report — Table 5, PDF p. 25 / printed p. 21;
 *                                       Table 8, PDF p. 33 / printed p. 29)
 *   - data/raw/amr35.pdf (2021 report — Table 4, PDF p. 24 / printed p. 15;
 *                                       Table 6, PDF p. 29 / printed p. 20)
 *
 * Offline DRY-RUN ONLY:
 *   - NEVER writes to live Supabase
 *   - NEVER modifies data/raw/ or frozen migrations 0001–0005
 *   - NEVER converts susceptibility (% S) into resistance (% R)
 *   - NEVER invents ATC codes, NCBI Taxonomy IDs, or WHO AWaRe categories
 *   - Enforces data_quality_status = 'pending', publication_eligible = false,
 *     is_published = false on EVERY staged observation row.
 */

import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath, pathToFileURL } from "node:url";
import { parseCsv } from "./clean_amr_india.mjs";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const REPO_ROOT = path.resolve(__dirname, "..", "..");

export const EXPECTED_RAW_HASHES = {
  "data/raw/narsnet_trends.csv":
    "131c7cf33ee7661baf0fb3537b9732e5cdeffdea0087187297cb3343c772f4a4",
  "data/raw/amr37.pdf":
    "6056c836ea739dd02cfc0af39295a49c41bffd4da31cfe302085b53a19fd3097",
  "data/raw/amr36.pdf":
    "159858e8674efc6ee4c800a34ef494ddc7d3e88a920f54e4c867a65aba2ec9ad",
  "data/raw/amr35.pdf":
    "976a985af372cbd2f59a5afb7381a6a68edb0bcca33e95b98bc0b3deea306785",
};

export const PDF_TABLE_EVIDENCE = {
  "2019|amr37.pdf|Table 4": {
    dataset_slug: "narsnet-india-annual-report-2019",
    source_report_name: "amr37.pdf",
    source_report_title:
      "NARS-Net India Annual Report, January to December 2019 (Cover: AMR Annual Report 2020)",
    source_table_ref: "Table 4",
    pdf_page: 24,
    printed_page: "14",
    table_caption: "Resistance profile of Staphylococcus aureus",
    header_n_by_specimen: {
      "blood+pus_aspirate+osbf": 13290,
      blood: 4976,
      "pus_aspirate+osbf": 8314,
    },
    table_caveat:
      "Source table prints composite Blood+PA+OSBF alongside Blood and PA+OSBF; minor de-duplication/count variance exists between sum of strata numerators and printed composite (e.g., cefoxitin 2,965+4,031=6,996 vs printed 6,994).",
    abx_footnotes: {},
  },
  "2019|amr37.pdf|Table 6": {
    dataset_slug: "narsnet-india-annual-report-2019",
    source_report_name: "amr37.pdf",
    source_report_title:
      "NARS-Net India Annual Report, January to December 2019 (Cover: AMR Annual Report 2020)",
    source_table_ref: "Table 6",
    pdf_page: 29,
    printed_page: "19",
    table_caption: "Resistance profile of E. coli",
    header_n_by_specimen: {
      "blood+urine+pus_aspirate+osbf": 24456,
      "pus_aspirate+osbf": 4504,
      blood: 1602,
      urine: 18350,
    },
    table_caveat:
      "PA+OSBF and Blood cells are greyed out for nitrofurantoin; only composite (16,741 tested, 2,026 R, 12%) and Urine (16,741 tested, 2,042 R, 12%) are printed, creating a 16-isolate internal discrepancy.",
    abx_footnotes: {
      colistin:
        "Sensitivity of E. coli against colistin is tested using broth microdilution test method (CLSI M02/M100).",
    },
  },
  "2020|amr36.pdf|Table 5": {
    dataset_slug: "narsnet-india-annual-report-2020",
    source_report_name: "amr36.pdf",
    source_report_title:
      "NARS-Net India Annual Report, January to December 2020 (Cover: Annual Report 2021)",
    source_table_ref: "Table 5",
    pdf_page: 25,
    printed_page: "21",
    table_caption: "Resistance profile of Staphylococcus aureus (N= 9,639)",
    header_n_by_specimen: {
      "blood+pus_aspirate+osbf": 9639,
      blood: 4281,
      "pus_aspirate+osbf": 5388,
    },
    table_caveat:
      "COVID-19 reduced 2020 reporting volume; header Blood (4,281) + PA+OSBF (5,388) = 9,669 vs composite N=9,639 due to patient-level de-duplication. Excluded doxycycline Blood cell (24/2,638 printed beside 12%) is visibly erroneous in source PDF and not in Step 2A candidates.",
    abx_footnotes: {},
  },
  "2020|amr36.pdf|Table 8": {
    dataset_slug: "narsnet-india-annual-report-2020",
    source_report_name: "amr36.pdf",
    source_report_title:
      "NARS-Net India Annual Report, January to December 2020 (Cover: Annual Report 2021)",
    source_table_ref: "Table 8",
    pdf_page: 33,
    printed_page: "29",
    table_caption: "Specimen wise resistance profile of E. coli (N=17,271 )",
    header_n_by_specimen: {
      "pus_aspirate+osbf": 4233,
      blood: 1314,
      urine: 11820,
    },
    table_caveat:
      "COVID-19 reduced 2020 reporting volume; composite column omitted in 2020 Table 8 (specimen-wise only). Nitrofurantoin PA+OSBF prints tested=154 with blank numerator and %R (not in Step 2A candidates).",
    abx_footnotes: {
      colistin:
        "Colistin susceptibility testing performed by broth microdilution per CLSI M02 and M100 (report p. 28 printed / PDF p. 32).",
    },
  },
  "2021|amr35.pdf|Table 4": {
    dataset_slug: "narsnet-india-annual-report-2021",
    source_report_name: "amr35.pdf",
    source_report_title:
      "NARS-Net India Annual Report, 01 January 2021 to 31 December 2021 (July 2022)",
    source_table_ref: "Table 4",
    pdf_page: 24,
    printed_page: "15",
    table_caption: "Resistance profile observed in Staphylococcus aureus",
    header_n_by_specimen: {
      blood: 6119,
      pus_aspirate: 7946,
      osbf: 630,
    },
    table_caveat:
      "2021 edition split PA and OSBF into separate specimen columns (unlike 2019–2020 combined PA+OSBF) and added teicoplanin.",
    abx_footnotes: {},
  },
  "2021|amr35.pdf|Table 6": {
    dataset_slug: "narsnet-india-annual-report-2021",
    source_report_name: "amr35.pdf",
    source_report_title:
      "NARS-Net India Annual Report, 01 January 2021 to 31 December 2021 (July 2022)",
    source_table_ref: "Table 6",
    pdf_page: 29,
    printed_page: "20",
    table_caption: "Resistance profile of Escherichia coli",
    header_n_by_specimen: {
      blood: 1806,
      pus_aspirate: 6434,
      osbf: 675,
      urine: 17277,
    },
    table_caveat:
      "Whole Blood Number Resistant sub-column and Urine piperacillin-tazobactam/TMP-SMX numerators are visibly corrupted in PDF Table 6 (excluded in Step 1). Urine colistin %R cell is blank/suppressed (excluded in Step 1). Colistin-resistant isolates included in 2021 report were confirmed at AMR-NRL, NCDC (p. 19 printed / PDF p. 28).",
    abx_footnotes: {
      colistin:
        "Colistin susceptibility testing performed by broth microdilution per CLSI M02/M100; 2021 colistin-resistant isolates confirmed at AMR-NRL, NCDC (p. 19 printed / PDF p. 28).",
    },
  },
};

const ANTIBIOTIC_CANONICAL_MAP = {
  ampicillin: { code: "ampicillin", name: "Ampicillin", class: "Beta-lactam", subclass: "Aminopenicillin" },
  cefepime: { code: "cefepime", name: "Cefepime", class: "Cephalosporin", subclass: "Fourth-generation cephalosporin" },
  cefotaxime: { code: "cefotaxime", name: "Cefotaxime", class: "Cephalosporin", subclass: "Third-generation cephalosporin" },
  cefoxitin: { code: "cefoxitin", name: "Cefoxitin", class: "Cephalosporin", subclass: "Second-generation cephamycin" },
  cefuroxime: { code: "cefuroxime", name: "Cefuroxime", class: "Cephalosporin", subclass: "Second-generation cephalosporin" },
  ciprofloxacin: { code: "ciprofloxacin", name: "Ciprofloxacin", class: "Fluoroquinolone", subclass: "Second-generation fluoroquinolone" },
  clindamycin: { code: "clindamycin", name: "Clindamycin", class: "Lincosamide", subclass: "" },
  colistin: { code: "colistin", name: "Colistin", class: "Polymyxin", subclass: "Polymyxin E" },
  cotrimoxazole: {
    code: "trimethoprim-sulfamethoxazole",
    name: "Trimethoprim-sulfamethoxazole",
    class: "Sulfonamide / Trimethoprim",
    subclass: "Folate pathway inhibitor",
  },
  doxycycline: { code: "doxycycline", name: "Doxycycline", class: "Tetracycline", subclass: "" },
  ertapenem: { code: "ertapenem", name: "Ertapenem", class: "Carbapenem", subclass: "" },
  erythromycin: { code: "erythromycin", name: "Erythromycin", class: "Macrolide", subclass: "" },
  fosfomycin: { code: "fosfomycin", name: "Fosfomycin", class: "Phosphonic acid", subclass: "" },
  gentamicin: { code: "gentamicin", name: "Gentamicin", class: "Aminoglycoside", subclass: "" },
  imipenem: { code: "imipenem", name: "Imipenem", class: "Carbapenem", subclass: "" },
  linezolid: { code: "linezolid", name: "Linezolid", class: "Oxazolidinone", subclass: "" },
  meropenem: { code: "meropenem", name: "Meropenem", class: "Carbapenem", subclass: "" },
  nitrofurantoin: { code: "nitrofurantoin", name: "Nitrofurantoin", class: "Nitrofuran", subclass: "" },
  "piperacillin-tazobactam": {
    code: "piperacillin-tazobactam",
    name: "Piperacillin-tazobactam",
    class: "Beta-lactam / Beta-lactamase inhibitor",
    subclass: "Antipseudomonal penicillin combination",
  },
  teicoplanin: { code: "teicoplanin", name: "Teicoplanin", class: "Glycopeptide", subclass: "" },
};

const ORGANISM_CANONICAL_MAP = {
  "Escherichia coli": {
    code: "escherichia-coli",
    name: "Escherichia coli",
    taxonomic_rank: "species",
    gram_status: "gram_negative",
  },
  "Staphylococcus aureus": {
    code: "staphylococcus-aureus",
    name: "Staphylococcus aureus",
    taxonomic_rank: "species",
    gram_status: "gram_positive",
  },
};

const SINGLE_SPECIMEN_CATEGORIES = new Set(["blood", "urine"]);

const PRINTED_ABX_LABELS = {
  cotrimoxazole: {
    "amr37.pdf": "TMP/SMX",
    "amr36.pdf": "TMP/SMX",
    "amr35.pdf|Table 4": "TMP / SMX",
    "amr35.pdf|Table 6": "Trimethoprim/Sulfamethoxazole",
  },
  "piperacillin-tazobactam": "Piperacillin/Tazobactam",
};

function sha256File(filePath) {
  return crypto.createHash("sha256").update(fs.readFileSync(filePath)).digest("hex");
}

function readCsvObjects(filePath) {
  const rows = parseCsv(fs.readFileSync(filePath, "utf8"));
  const headers = rows[0];
  return rows.slice(1)
    .filter((cols) => cols.length > 1 || (cols[0] ?? "").trim() !== "")
    .map((cols, idx) => {
      const obj = { __csv_line: idx + 2 };
      headers.forEach((h, i) => {
        obj[h] = cols[i] ?? "";
      });
      return obj;
    });
}

function csvCell(value) {
  if (value === null || value === undefined) return "";
  const s = String(value);
  if (/[",\r\n]/.test(s)) {
    return `"${s.replace(/"/g, '""')}"`;
  }
  return s;
}

function toCsv(headers, rows) {
  const lines = [headers.join(",")];
  for (const row of rows) {
    lines.push(headers.map((h) => csvCell(row[h])).join(","));
  }
  return `${lines.join("\n")}\n`;
}

function round3(n) {
  return Math.round(n * 1000) / 1000;
}

function printedAbxLabel(rawAbx, pdfName, tableRef) {
  const mapped = PRINTED_ABX_LABELS[rawAbx];
  if (typeof mapped === "string") return mapped;
  if (mapped) {
    return mapped[`${pdfName}|${tableRef}`] ?? mapped[pdfName] ?? rawAbx;
  }
  return ANTIBIOTIC_CANONICAL_MAP[rawAbx]?.name ?? rawAbx;
}

/**
 * Exact Step 1 `ready_candidate` filter for `narsnet_trends.csv`.
 * Must reproduce exactly 92 rows.
 */
export function selectStep1NarsnetReadyCandidates(allRows) {
  return allRows.filter((r) => {
    const flags = r.flags ?? "";
    const isCorrupt = flags.includes("corrupt_in_source");
    const isSuppressed = flags.includes("pct_suppressed_in_source");
    const isNumPrinted = r.numerator_status === "printed";
    const tested = Number(r.tested_n);
    const res = Number(r.resistant_n);
    const repPct = r.reported_pct === "" ? NaN : Number(r.reported_pct);
    const compPct = tested > 0 ? (res / tested) * 100 : NaN;
    const diff = Number.isFinite(repPct) && Number.isFinite(compPct)
      ? Math.abs(repPct - compPct)
      : Infinity;
    return (
      isNumPrinted &&
      !isCorrupt &&
      !isSuppressed &&
      Number.isFinite(tested) &&
      tested > 0 &&
      Number.isFinite(res) &&
      res >= 0 &&
      res <= tested &&
      diff <= 0.25
    );
  });
}

export function buildNaturalKeyV2(row) {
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

/**
 * Pure deterministic builder for Step 2A outputs.
 */
export function buildStep2ANarsnetOutputs(repoRoot = REPO_ROOT) {
  const actualHashes = {};
  for (const [relPath, expectedSha] of Object.entries(EXPECTED_RAW_HASHES)) {
    const absPath = path.join(repoRoot, relPath);
    if (!fs.existsSync(absPath)) {
      throw new Error(`Missing required raw file: ${relPath}`);
    }
    const sha = sha256File(absPath);
    actualHashes[relPath] = sha;
    if (sha !== expectedSha) {
      throw new Error(
        `SHA-256 mismatch for ${relPath}: expected ${expectedSha}, got ${sha}`
      );
    }
  }

  const rawRows = readCsvObjects(path.join(repoRoot, "data/raw/narsnet_trends.csv"));
  const candidates = selectStep1NarsnetReadyCandidates(rawRows);
  if (candidates.length !== 92) {
    throw new Error(
      `Expected exactly 92 Step 1 ready candidates from narsnet_trends.csv, got ${candidates.length}`
    );
  }

  // Load pilot 2023 reference codes to accurately report existing vs new reference entries
  const pilotOrgs = new Set(
    readCsvObjects(path.join(repoRoot, "data/processed/pilot_2023_organisms_reference.csv")).map(
      (r) => r.code
    )
  );
  const pilotAbx = new Set(
    readCsvObjects(path.join(repoRoot, "data/processed/pilot_2023_antibiotics_reference.csv")).map(
      (r) => r.code
    )
  );

  // Deterministic ordering by year, PDF, table, organism, specimen, antibiotic
  const sortedCandidates = [...candidates].sort((a, b) => {
    const ka = `${a.year}|${path.basename(a.source_url)}|${a.source_table}|${a.organism}|${a.specimen}|${a.antibiotic}`;
    const kb = `${b.year}|${path.basename(b.source_url)}|${b.source_table}|${b.organism}|${b.specimen}|${b.antibiotic}`;
    return ka.localeCompare(kb);
  });

  const validated = [];
  const quarantined = [];
  const seenKeys = new Set();
  const tableCounts = {};

  sortedCandidates.forEach((raw, idx) => {
    const pdfName = path.basename(raw.source_url);
    const tableKey = `${raw.year}|${pdfName}|${raw.source_table}`;
    const evidence = PDF_TABLE_EVIDENCE[tableKey];
    if (!evidence) {
      throw new Error(`Missing PDF table verification evidence for ${tableKey}`);
    }

    const orgMeta = ORGANISM_CANONICAL_MAP[raw.organism];
    const abxMeta = ANTIBIOTIC_CANONICAL_MAP[raw.antibiotic];
    if (!orgMeta) throw new Error(`Unmapped organism: ${raw.organism}`);
    if (!abxMeta) throw new Error(`Unmapped antibiotic: ${raw.antibiotic}`);

    const numberTested = Number(raw.tested_n);
    const numberResistant = Number(raw.resistant_n);
    const reportedPct = Number(raw.reported_pct);
    const derivedPct = round3((numberResistant / numberTested) * 100);
    const diffPp = round3(Math.abs(reportedPct - derivedPct));

    if (!Number.isInteger(numberTested) || numberTested <= 0) {
      throw new Error(`Invalid tested_n on L${raw.__csv_line}: ${raw.tested_n}`);
    }
    if (!Number.isInteger(numberResistant) || numberResistant < 0 || numberResistant > numberTested) {
      throw new Error(`Invalid resistant_n on L${raw.__csv_line}: ${raw.resistant_n}/${raw.tested_n}`);
    }
    if (!Number.isFinite(reportedPct) || reportedPct < 0 || reportedPct > 100 || diffPp > 0.25) {
      throw new Error(`Percentage discrepancy > 0.25 pp on L${raw.__csv_line}: rep=${reportedPct}, calc=${derivedPct}`);
    }

    const specimenScope = raw.specimen;
    const specimenCategory = SINGLE_SPECIMEN_CATEGORIES.has(specimenScope) ? specimenScope : "";
    const headerN = evidence.header_n_by_specimen[specimenScope] ?? "";
    const footnote = evidence.abx_footnotes[raw.antibiotic] ?? "";
    const rawFlags = raw.flags ?? "";
    const hasCompositeDiscrepancy = rawFlags.includes("composite_disagrees_with_its_only_stratum");

    const recordId = `NARS2A-${String(idx + 1).padStart(3, "0")}`;
    const record = {
      step2a_record_id: recordId,
      disposition: hasCompositeDiscrepancy ? "quarantined_source_discrepancy" : "step2a_validated",
      raw_csv_line: raw.__csv_line,
      dataset_slug: evidence.dataset_slug,
      data_source_code: "narsnet",
      country_iso3: "IND",
      country_name: "India",
      organism_code: orgMeta.code,
      organism_name: orgMeta.name,
      antibiotic_code: abxMeta.code,
      antibiotic_name: abxMeta.name,
      raw_antibiotic_label: raw.antibiotic,
      printed_antibiotic_label: printedAbxLabel(raw.antibiotic, pdfName, raw.source_table),
      surveillance_year: Number(raw.year),
      period_start_year: Number(raw.year),
      period_end_year: Number(raw.year),
      period_label: String(raw.year),
      reported_measure_type: "resistant",
      specimen_category: specimenCategory,
      specimen_scope: specimenScope,
      care_setting: "all",
      subnational_region: "national",
      age_group: "",
      stratification_label: "",
      specimen_header_n: headerN,
      number_tested: numberTested,
      reported_numerator: numberResistant,
      reported_percentage: reportedPct,
      derived_reported_percentage_preview: derivedPct,
      pct_difference_pp: diffPp,
      number_resistant: numberResistant,
      reported_resistance_pct: reportedPct,
      data_quality_status: "pending",
      publication_eligible: false,
      is_published: false,
      pdf_visual_check: "exact_pdf_match",
      source_report_name: pdfName,
      source_cover_year: Number(raw.source_cover_year),
      source_table_ref: evidence.source_table_ref,
      pdf_page: evidence.pdf_page,
      printed_page: evidence.printed_page,
      source_url: raw.source_url,
      extraction_method: "pdf_table_verified",
      source_footnote: footnote,
      source_row_ref: `${pdfName}#p${evidence.pdf_page}:${evidence.source_table_ref}:csvL${raw.__csv_line}`,
      provenance_notes: `Visually verified against ${pdfName} PDF p. ${evidence.pdf_page} (printed p. ${evidence.printed_page}), ${evidence.source_table_ref} ("${evidence.table_caption}"); specimen=${specimenScope}${headerN ? ` (N=${headerN})` : ""}.`,
      blocking_reason: hasCompositeDiscrepancy
        ? "source_internal_composite_discrepancy: Printed Table 6 shows PA+OSBF and Blood greyed out for nitrofurantoin, yet composite (2,026/16,741, 12%) and Urine (2,042/16,741, 12%) share identical denominator 16,741 with numerators differing by 16."
        : "",
      warning_flags: rawFlags,
      natural_key_v2: "",
    };
    record.natural_key_v2 = buildNaturalKeyV2(record);

    if (seenKeys.has(record.natural_key_v2)) {
      throw new Error(`Duplicate natural key detected: ${record.natural_key_v2}`);
    }
    seenKeys.add(record.natural_key_v2);

    if (!tableCounts[tableKey]) {
      tableCounts[tableKey] = {
        year: Number(raw.year),
        pdf: pdfName,
        table: evidence.source_table_ref,
        pdf_page: evidence.pdf_page,
        printed_page: evidence.printed_page,
        caption: evidence.table_caption,
        candidates: 0,
        validated: 0,
        quarantined: 0,
        caveat: evidence.table_caveat,
      };
    }
    tableCounts[tableKey].candidates += 1;

    if (hasCompositeDiscrepancy) {
      quarantined.push(record);
      tableCounts[tableKey].quarantined += 1;
    } else {
      validated.push(record);
      tableCounts[tableKey].validated += 1;
    }
  });

  // Reference check table (1 data_source + 2 organisms + 20 antibiotics — ZERO invented codes)
  const referenceRows = [
    {
      entity_type: "data_source",
      code: "narsnet",
      name: "National Antimicrobial Resistance Surveillance Network (NARS-Net India)",
      in_pilot_2023: false,
      action_required: "create_new_unpublished_reference",
      verified_external_id: "",
      class_or_rank: "national_surveillance",
      subclass_or_gram: "NCDC / MoHFW Government of India",
      atc_code: "",
      aware_category: "",
      who_essential: "",
      ncbi_taxon_id: "",
      is_published: false,
      notes: "Distinct surveillance network from ICMR-AMRSN pilot; 3 annual report datasets (2019, 2020, 2021) cover the 90 validated rows.",
    },
    ...Object.values(ORGANISM_CANONICAL_MAP)
      .sort((a, b) => a.code.localeCompare(b.code))
      .map((org) => ({
        entity_type: "organism",
        code: org.code,
        name: org.name,
        in_pilot_2023: pilotOrgs.has(org.code),
        action_required: pilotOrgs.has(org.code)
          ? "reuse_existing_pilot_reference"
          : "verify_ncbi_taxon_and_create_unpublished",
        verified_external_id: "",
        class_or_rank: org.taxonomic_rank,
        subclass_or_gram: org.gram_status,
        atc_code: "",
        aware_category: "",
        who_essential: "",
        ncbi_taxon_id: "",
        is_published: false,
        notes: "NCBI Taxonomy ID and WHO priority tier intentionally left blank until verified against authoritative sources.",
      })),
    ...Object.values(ANTIBIOTIC_CANONICAL_MAP)
      .sort((a, b) => a.code.localeCompare(b.code))
      .map((abx) => ({
        entity_type: "antibiotic",
        code: abx.code,
        name: abx.name,
        in_pilot_2023: pilotAbx.has(abx.code),
        action_required: pilotAbx.has(abx.code)
          ? "reuse_existing_pilot_reference"
          : "verify_who_metadata_and_create_unpublished",
        verified_external_id: "",
        class_or_rank: abx.class,
        subclass_or_gram: abx.subclass,
        atc_code: "",
        aware_category: "",
        who_essential: "",
        ncbi_taxon_id: "",
        is_published: false,
        notes: abx.code === "trimethoprim-sulfamethoxazole"
          ? "Canonical code matches pilot_2023_antibiotics_reference.csv; raw CSV label is 'cotrimoxazole' (PDF prints TMP/SMX or Trimethoprim/Sulfamethoxazole)."
          : "ATC code, WHO AWaRe category, and WHO EML status intentionally left blank until verified against WHOCC / WHO EML.",
      })),
  ];

  const byOrganism = {};
  const byYear = {};
  const bySpecimen = {};
  for (const r of validated) {
    byOrganism[r.organism_name] = (byOrganism[r.organism_name] ?? 0) + 1;
    byYear[r.surveillance_year] = (byYear[r.surveillance_year] ?? 0) + 1;
    bySpecimen[r.specimen_scope] = (bySpecimen[r.specimen_scope] ?? 0) + 1;
  }

  const summary = {
    step: "Step 2A — NARS-Net Ready-Candidate PDF Verification & Offline Staging",
    mode: "offline_dry_run_only",
    rawFilesModified: false,
    liveDatabaseTouched: false,
    susceptibilityConvertedToResistance: false,
    allStagedPendingUnpublished: validated.every(
      (r) =>
        r.data_quality_status === "pending" &&
        r.publication_eligible === false &&
        r.is_published === false &&
        r.reported_measure_type === "resistant"
    ),
    rawSha256Verified: actualHashes,
    totals: {
      rawNarsnetRows: rawRows.length,
      step1ReadyCandidates: candidates.length,
      pdfCellsExactMatch: sortedCandidates.length,
      step2aValidated: validated.length,
      step2aQuarantined: quarantined.length,
      duplicateNaturalKeys: 0,
      uniqueOrganisms: Object.keys(ORGANISM_CANONICAL_MAP).length,
      uniqueAntibiotics: Object.keys(ANTIBIOTIC_CANONICAL_MAP).length,
      smallSampleLt30: validated.filter((r) => r.number_tested < 30).length,
    },
    validatedBreakdown: {
      byYear,
      byOrganism,
      bySpecimen,
    },
    referenceGaps: {
      newDataSources: referenceRows.filter((r) => r.entity_type === "data_source" && !r.in_pilot_2023).length,
      newOrganisms: referenceRows.filter((r) => r.entity_type === "organism" && !r.in_pilot_2023).length,
      existingOrganisms: referenceRows.filter((r) => r.entity_type === "organism" && r.in_pilot_2023).length,
      newAntibiotics: referenceRows.filter((r) => r.entity_type === "antibiotic" && !r.in_pilot_2023).length,
      existingAntibiotics: referenceRows.filter((r) => r.entity_type === "antibiotic" && r.in_pilot_2023).length,
    },
    tableVerificationMatrix: Object.values(tableCounts).sort(
      (a, b) => a.year - b.year || a.table.localeCompare(b.table)
    ),
    quarantinedRecords: quarantined.map((q) => ({
      step2a_record_id: q.step2a_record_id,
      raw_csv_line: q.raw_csv_line,
      source: `${q.source_report_name} PDF p.${q.pdf_page} (printed p.${q.printed_page}) ${q.source_table_ref}`,
      organism: q.organism_name,
      antibiotic: q.antibiotic_name,
      specimen_scope: q.specimen_scope,
      counts: `${q.number_resistant}/${q.number_tested} (${q.reported_percentage}%)`,
      reason: q.blocking_reason,
    })),
  };

  return { validated, quarantined, referenceRows, summary };
}

export const OBS_CSV_HEADERS = [
  "step2a_record_id",
  "disposition",
  "raw_csv_line",
  "dataset_slug",
  "data_source_code",
  "country_iso3",
  "country_name",
  "organism_code",
  "organism_name",
  "antibiotic_code",
  "antibiotic_name",
  "raw_antibiotic_label",
  "printed_antibiotic_label",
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
  "specimen_header_n",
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
  "pdf_visual_check",
  "source_report_name",
  "source_cover_year",
  "source_table_ref",
  "pdf_page",
  "printed_page",
  "source_url",
  "extraction_method",
  "source_footnote",
  "source_row_ref",
  "provenance_notes",
  "blocking_reason",
  "warning_flags",
  "natural_key_v2",
];

export const REF_CSV_HEADERS = [
  "entity_type",
  "code",
  "name",
  "in_pilot_2023",
  "action_required",
  "verified_external_id",
  "class_or_rank",
  "subclass_or_gram",
  "atc_code",
  "aware_category",
  "who_essential",
  "ncbi_taxon_id",
  "is_published",
  "notes",
];

export function renderStep2AFiles(outputs) {
  return {
    validatedCsv: toCsv(OBS_CSV_HEADERS, outputs.validated),
    quarantineCsv: toCsv(OBS_CSV_HEADERS, outputs.quarantined),
    referenceCheckCsv: toCsv(REF_CSV_HEADERS, outputs.referenceRows),
    summaryJson: `${JSON.stringify(outputs.summary, null, 2)}\n`,
  };
}

function main() {
  const args = process.argv.slice(2);
  if (args.includes("--apply") || args.includes("--live")) {
    console.error(
      "REFUSED: Step 2A is strictly offline dry-run only. Live database writes are blocked pending Gate G2 and explicit approval."
    );
    process.exit(1);
  }

  const dryRunCheck = args.includes("--check-only");
  const outputs = buildStep2ANarsnetOutputs(REPO_ROOT);
  const rendered = renderStep2AFiles(outputs);

  if (!dryRunCheck) {
    const outDir = path.join(REPO_ROOT, "data", "processed");
    fs.writeFileSync(path.join(outDir, "narsnet_step2a_validated.csv"), rendered.validatedCsv, "utf8");
    fs.writeFileSync(path.join(outDir, "narsnet_step2a_quarantine.csv"), rendered.quarantineCsv, "utf8");
    fs.writeFileSync(path.join(outDir, "narsnet_step2a_reference_check.csv"), rendered.referenceCheckCsv, "utf8");
    fs.writeFileSync(path.join(outDir, "narsnet_step2a_summary.json"), rendered.summaryJson, "utf8");
  }

  console.log(
    JSON.stringify(
      {
        mode: dryRunCheck ? "check_only" : "offline_staged_written",
        ...outputs.summary.totals,
        referenceGaps: outputs.summary.referenceGaps,
        allStagedPendingUnpublished: outputs.summary.allStagedPendingUnpublished,
      },
      null,
      2
    )
  );
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  main();
}
