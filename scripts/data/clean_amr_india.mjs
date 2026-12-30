/**
 * AMR Sentinel — Phase 04.2: Deterministic AMR India Master Dataset Validator & Cleaner
 *
 * Reads:
 *   data/raw/amr_india_master_2017_2024.csv (strictly read-only; never modified)
 *
 * Writes:
 *   data/processed/amr_india_master_cleaned.csv
 *   data/processed/amr_india_master_review.csv
 *   data/processed/organism_reference.csv
 *   data/processed/antibiotic_reference.csv
 *   data/processed/source_reference.csv
 *
 * Guarantees:
 *   - Deterministic, reproducible output (stable sorting & RFC 4180 CSV escaping)
 *   - Zero fabricated values; missing measurements remain empty (mapped to NULL)
 *   - Original reported percentages, PDF names, page numbers, and notes preserved
 *   - No hardcoded credentials and no live database writes
 *   - Complete row accounting: cleaned + review === raw data rows
 */

import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const REPO_ROOT = path.resolve(__dirname, "..", "..");

const DEFAULT_INPUT = path.join(
  REPO_ROOT,
  "data",
  "raw",
  "amr_india_master_2017_2024.csv"
);
const DEFAULT_OUTPUT_DIR = path.join(REPO_ROOT, "data", "processed");

const EXPECTED_HEADERS = [
  "year",
  "organism",
  "antimicrobial",
  "specimen_type",
  "geography_level",
  "geography_name",
  "time_unit",
  "time_period",
  "n_tested",
  "n_resistant",
  "pct_resistant",
  "interpretation_standard",
  "source_pdf",
  "source_page",
  "notes",
];

// Conservative organism reference mapping (NCBI taxon IDs and WHO priority tiers
// intentionally left empty for authoritative verification in Phase 04.3).
const ORGANISM_MAP = {
  "Escherichia coli": {
    code: "escherichia-coli",
    scientific_name: "Escherichia coli",
    common_name: "E. coli",
    taxonomic_rank: "species",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "exact_species",
    notes: "Standard species-level mapping.",
  },
  "Klebsiella pneumoniae": {
    code: "klebsiella-pneumoniae",
    scientific_name: "Klebsiella pneumoniae",
    common_name: "K. pneumoniae",
    taxonomic_rank: "species",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "exact_species",
    notes: "Standard species-level mapping.",
  },
  Klebsiella: {
    code: "klebsiella-spp",
    scientific_name: "Klebsiella spp.",
    common_name: "Klebsiella (genus)",
    taxonomic_rank: "genus",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "standardized_genus",
    notes: "Genus-level label preserved separately from Klebsiella pneumoniae.",
  },
  "Pseudomonas aeruginosa": {
    code: "pseudomonas-aeruginosa",
    scientific_name: "Pseudomonas aeruginosa",
    common_name: "P. aeruginosa",
    taxonomic_rank: "species",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "exact_species",
    notes: "Standard species-level mapping.",
  },
  "Acinetobacter baumannii": {
    code: "acinetobacter-baumannii",
    scientific_name: "Acinetobacter baumannii",
    common_name: "A. baumannii",
    taxonomic_rank: "species",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "exact_species",
    notes: "Standard species-level mapping.",
  },
  Acinetobacter: {
    code: "acinetobacter-spp",
    scientific_name: "Acinetobacter spp.",
    common_name: "Acinetobacter (genus)",
    taxonomic_rank: "genus",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "standardized_genus",
    notes: "Genus-level label preserved separately from Acinetobacter baumannii.",
  },
  Enterobacter: {
    code: "enterobacter-spp",
    scientific_name: "Enterobacter spp.",
    common_name: "Enterobacter (genus)",
    taxonomic_rank: "genus",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "standardized_genus",
    notes: "Genus-level label standardized to Enterobacter spp.",
  },
  Citrobacter: {
    code: "citrobacter-spp",
    scientific_name: "Citrobacter spp.",
    common_name: "Citrobacter (genus)",
    taxonomic_rank: "genus",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "standardized_genus",
    notes: "Genus-level label standardized to Citrobacter spp.",
  },
  "Staphylococcus aureus": {
    code: "staphylococcus-aureus",
    scientific_name: "Staphylococcus aureus",
    common_name: "S. aureus",
    taxonomic_rank: "species",
    gram_status: "gram_positive",
    is_phenotype_subset: false,
    mapping_status: "exact_species",
    notes: "Standard species-level mapping.",
  },
  Mrsa: {
    code: "mrsa",
    scientific_name: "Staphylococcus aureus (MRSA)",
    common_name: "MRSA",
    taxonomic_rank: "group",
    gram_status: "gram_positive",
    is_phenotype_subset: true,
    mapping_status: "phenotype_subset",
    notes: "Methicillin-resistant S. aureus phenotype subset; do not double-count with overall S. aureus.",
  },
  Mssa: {
    code: "mssa",
    scientific_name: "Staphylococcus aureus (MSSA)",
    common_name: "MSSA",
    taxonomic_rank: "group",
    gram_status: "gram_positive",
    is_phenotype_subset: true,
    mapping_status: "phenotype_subset",
    notes: "Methicillin-susceptible S. aureus phenotype subset; do not double-count with overall S. aureus.",
  },
  Cons: {
    code: "cons",
    scientific_name: "Coagulase-negative staphylococci",
    common_name: "CoNS",
    taxonomic_rank: "group",
    gram_status: "gram_positive",
    is_phenotype_subset: false,
    mapping_status: "standardized_group",
    notes: "Standardized from 'Cons' (coagulase-negative staphylococci group).",
  },
  Staph: {
    code: "staphylococcus-spp",
    scientific_name: "Staphylococcus spp.",
    common_name: "Staphylococcus (genus)",
    taxonomic_rank: "genus",
    gram_status: "gram_positive",
    is_phenotype_subset: false,
    mapping_status: "ambiguous_genus",
    notes: "Source label 'Staph' may aggregate S. aureus, MRSA, MSSA, and/or CoNS; verify source table before pooling.",
  },
  "Enterococcus faecalis": {
    code: "enterococcus-faecalis",
    scientific_name: "Enterococcus faecalis",
    common_name: "E. faecalis",
    taxonomic_rank: "species",
    gram_status: "gram_positive",
    is_phenotype_subset: false,
    mapping_status: "exact_species",
    notes: "Standard species-level mapping.",
  },
  "Enterococcus faecium": {
    code: "enterococcus-faecium",
    scientific_name: "Enterococcus faecium",
    common_name: "E. faecium",
    taxonomic_rank: "species",
    gram_status: "gram_positive",
    is_phenotype_subset: false,
    mapping_status: "exact_species",
    notes: "Standard species-level mapping.",
  },
  Enterococcus: {
    code: "enterococcus-spp",
    scientific_name: "Enterococcus spp.",
    common_name: "Enterococcus (genus)",
    taxonomic_rank: "genus",
    gram_status: "gram_positive",
    is_phenotype_subset: false,
    mapping_status: "standardized_genus",
    notes: "Genus-level label preserved separately from E. faecalis and E. faecium.",
  },
  "Salmonella Typhi": {
    code: "salmonella-typhi",
    scientific_name: "Salmonella enterica serovar Typhi",
    common_name: "Salmonella Typhi",
    taxonomic_rank: "serovar",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "standardized_serovar",
    notes: "Standardized serovar nomenclature for Salmonella Typhi.",
  },
  "Salmonella Paratyphi": {
    code: "salmonella-paratyphi",
    scientific_name: "Salmonella enterica serovar Paratyphi",
    common_name: "Salmonella Paratyphi",
    taxonomic_rank: "serovar",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "standardized_serovar",
    notes: "Serovar group label; raw notes may specify Paratyphi A/B.",
  },
  "Salmonella spp.": {
    code: "salmonella-spp",
    scientific_name: "Salmonella spp.",
    common_name: "Salmonella (genus)",
    taxonomic_rank: "genus",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "exact_genus",
    notes: "Genus-level label; raw notes sometimes specify Typhi/Paratyphi A strata.",
  },
  Shigella: {
    code: "shigella-spp",
    scientific_name: "Shigella spp.",
    common_name: "Shigella (genus)",
    taxonomic_rank: "genus",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "merged_synonym",
    notes: "Merged with 'Shigella spp.' under canonical code 'shigella-spp'.",
  },
  "Shigella spp.": {
    code: "shigella-spp",
    scientific_name: "Shigella spp.",
    common_name: "Shigella (genus)",
    taxonomic_rank: "genus",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "exact_genus",
    notes: "Canonical genus-level label matching 'Shigella'.",
  },
  "Vibrio cholerae": {
    code: "vibrio-cholerae",
    scientific_name: "Vibrio cholerae",
    common_name: "V. cholerae",
    taxonomic_rank: "species",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "exact_species",
    notes: "Standard species-level mapping.",
  },
  Vibrio: {
    code: "vibrio-spp",
    scientific_name: "Vibrio spp.",
    common_name: "Vibrio (genus)",
    taxonomic_rank: "genus",
    gram_status: "gram_negative",
    is_phenotype_subset: false,
    mapping_status: "standardized_genus",
    notes: "Genus-level label preserved separately from Vibrio cholerae.",
  },
};

// Conservative antimicrobial reference mapping (ATC codes, WHO AWaRe category,
// and WHO essential flags intentionally left empty for authoritative verification).
const ANTIBIOTIC_MAP = {
  Amikacin: {
    code: "amikacin",
    name: "Amikacin",
    antibiotic_class: "Aminoglycoside",
    subclass: "",
    mapping_status: "exact",
    notes: "",
  },
  Ampicillin: {
    code: "ampicillin",
    name: "Ampicillin",
    antibiotic_class: "Beta-lactam",
    subclass: "Aminopenicillin",
    mapping_status: "exact",
    notes: "",
  },
  Azithromycin: {
    code: "azithromycin",
    name: "Azithromycin",
    antibiotic_class: "Macrolide",
    subclass: "",
    mapping_status: "exact",
    notes: "",
  },
  Cefepime: {
    code: "cefepime",
    name: "Cefepime",
    antibiotic_class: "Cephalosporin",
    subclass: "Fourth-generation cephalosporin",
    mapping_status: "exact",
    notes: "",
  },
  Cefotaxime: {
    code: "cefotaxime",
    name: "Cefotaxime",
    antibiotic_class: "Cephalosporin",
    subclass: "Third-generation cephalosporin",
    mapping_status: "exact",
    notes: "",
  },
  Ceftazidime: {
    code: "ceftazidime",
    name: "Ceftazidime",
    antibiotic_class: "Cephalosporin",
    subclass: "Third-generation cephalosporin",
    mapping_status: "exact",
    notes: "",
  },
  Ceftriaxone: {
    code: "ceftriaxone",
    name: "Ceftriaxone",
    antibiotic_class: "Cephalosporin",
    subclass: "Third-generation cephalosporin",
    mapping_status: "exact",
    notes: "",
  },
  Chloramphenicol: {
    code: "chloramphenicol",
    name: "Chloramphenicol",
    antibiotic_class: "Amphenicol",
    subclass: "",
    mapping_status: "exact",
    notes: "",
  },
  Ciprofloxacin: {
    code: "ciprofloxacin",
    name: "Ciprofloxacin",
    antibiotic_class: "Fluoroquinolone",
    subclass: "Second-generation fluoroquinolone",
    mapping_status: "exact",
    notes: "",
  },
  Clindamycin: {
    code: "clindamycin",
    name: "Clindamycin",
    antibiotic_class: "Lincosamide",
    subclass: "",
    mapping_status: "exact",
    notes: "",
  },
  Colistin: {
    code: "colistin",
    name: "Colistin",
    antibiotic_class: "Polymyxin",
    subclass: "Polymyxin E",
    mapping_status: "exact",
    notes: "",
  },
  "Co-trimoxazole": {
    code: "trimethoprim-sulfamethoxazole",
    name: "Trimethoprim-sulfamethoxazole",
    antibiotic_class: "Sulfonamide / Trimethoprim",
    subclass: "Folate pathway inhibitor",
    mapping_status: "merged_synonym",
    notes: "Mapped from 'Co-trimoxazole' to canonical 'Trimethoprim-sulfamethoxazole'; raw row flagged separately for susceptibility wording.",
  },
  Ertapenem: {
    code: "ertapenem",
    name: "Ertapenem",
    antibiotic_class: "Carbapenem",
    subclass: "",
    mapping_status: "exact",
    notes: "",
  },
  Gentamicin: {
    code: "gentamicin",
    name: "Gentamicin",
    antibiotic_class: "Aminoglycoside",
    subclass: "",
    mapping_status: "exact",
    notes: "",
  },
  Imipenem: {
    code: "imipenem",
    name: "Imipenem",
    antibiotic_class: "Carbapenem",
    subclass: "",
    mapping_status: "exact",
    notes: "",
  },
  Levofloxacin: {
    code: "levofloxacin",
    name: "Levofloxacin",
    antibiotic_class: "Fluoroquinolone",
    subclass: "Third-generation fluoroquinolone",
    mapping_status: "exact",
    notes: "",
  },
  Linezolid: {
    code: "linezolid",
    name: "Linezolid",
    antibiotic_class: "Oxazolidinone",
    subclass: "",
    mapping_status: "exact",
    notes: "",
  },
  Meropenem: {
    code: "meropenem",
    name: "Meropenem",
    antibiotic_class: "Carbapenem",
    subclass: "",
    mapping_status: "exact",
    notes: "",
  },
  Oxacillin: {
    code: "oxacillin",
    name: "Oxacillin",
    antibiotic_class: "Beta-lactam",
    subclass: "Anti-staphylococcal penicillin",
    mapping_status: "exact",
    notes: "",
  },
  Penicillin: {
    code: "penicillin",
    name: "Penicillin",
    antibiotic_class: "Beta-lactam",
    subclass: "Natural penicillin",
    mapping_status: "exact",
    notes: "",
  },
  "Piperacillin-tazobactam": {
    code: "piperacillin-tazobactam",
    name: "Piperacillin-tazobactam",
    antibiotic_class: "Beta-lactam / Beta-lactamase inhibitor",
    subclass: "Antipseudomonal penicillin combination",
    mapping_status: "exact",
    notes: "",
  },
  Tigecycline: {
    code: "tigecycline",
    name: "Tigecycline",
    antibiotic_class: "Glycylcycline",
    subclass: "",
    mapping_status: "exact",
    notes: "",
  },
  "Trimethoprim-sulfamethoxazole": {
    code: "trimethoprim-sulfamethoxazole",
    name: "Trimethoprim-sulfamethoxazole",
    antibiotic_class: "Sulfonamide / Trimethoprim",
    subclass: "Folate pathway inhibitor",
    mapping_status: "exact",
    notes: "Canonical name; synonym 'Co-trimoxazole' maps to the same code.",
  },
  Vancomycin: {
    code: "vancomycin",
    name: "Vancomycin",
    antibiotic_class: "Glycopeptide",
    subclass: "",
    mapping_status: "exact",
    notes: "",
  },
};

const SOURCE_MAP = {
  "1720315291_annual_report_amr_jan2017-18.pdf": {
    data_source_code: "icmr-amrsn",
    data_source_name:
      "Indian Council of Medical Research — Antimicrobial Resistance Surveillance & Research Network",
    acronym: "ICMR-AMRSN",
    source_type: "national_surveillance",
    dataset_slug: "icmr-amrsn-annual-report-2017-18",
    dataset_title: "ICMR-AMRSN Annual Report Jan 2017–Dec 2018",
    dataset_version: "2017-18",
    report_year_label: "2017-18",
  },
  "AMRSN_Annual_Report_2018_0.pdf": {
    data_source_code: "icmr-amrsn",
    data_source_name:
      "Indian Council of Medical Research — Antimicrobial Resistance Surveillance & Research Network",
    acronym: "ICMR-AMRSN",
    source_type: "national_surveillance",
    dataset_slug: "icmr-amrsn-annual-report-2018",
    dataset_title: "ICMR-AMRSN Annual Report 2018",
    dataset_version: "2018",
    report_year_label: "2018",
  },
  "Final_AMRSN_Annual_Report_2019_29072020.pdf": {
    data_source_code: "icmr-amrsn",
    data_source_name:
      "Indian Council of Medical Research — Antimicrobial Resistance Surveillance & Research Network",
    acronym: "ICMR-AMRSN",
    source_type: "national_surveillance",
    dataset_slug: "icmr-amrsn-annual-report-2019",
    dataset_title: "ICMR-AMRSN Annual Report 2019",
    dataset_version: "2019",
    report_year_label: "2019",
  },
  "AMRSN_annual_report_2020_1.pdf": {
    data_source_code: "icmr-amrsn",
    data_source_name:
      "Indian Council of Medical Research — Antimicrobial Resistance Surveillance & Research Network",
    acronym: "ICMR-AMRSN",
    source_type: "national_surveillance",
    dataset_slug: "icmr-amrsn-annual-report-2020",
    dataset_title: "ICMR-AMRSN Annual Report 2020",
    dataset_version: "2020",
    report_year_label: "2020",
  },
  "AMR_Annual_Report_2021.pdf": {
    data_source_code: "icmr-amrsn",
    data_source_name:
      "Indian Council of Medical Research — Antimicrobial Resistance Surveillance & Research Network",
    acronym: "ICMR-AMRSN",
    source_type: "national_surveillance",
    dataset_slug: "icmr-amrsn-annual-report-2021",
    dataset_title: "ICMR-AMRSN Annual Report 2021",
    dataset_version: "2021",
    report_year_label: "2021",
  },
  "AMRSN_Annual_Report_2022.pdf": {
    data_source_code: "icmr-amrsn",
    data_source_name:
      "Indian Council of Medical Research — Antimicrobial Resistance Surveillance & Research Network",
    acronym: "ICMR-AMRSN",
    source_type: "national_surveillance",
    dataset_slug: "icmr-amrsn-annual-report-2022",
    dataset_title: "ICMR-AMRSN Annual Report 2022",
    dataset_version: "2022",
    report_year_label: "2022",
  },
  "1725536060_annual_report_2023.pdf": {
    data_source_code: "icmr-amrsn",
    data_source_name:
      "Indian Council of Medical Research — Antimicrobial Resistance Surveillance & Research Network",
    acronym: "ICMR-AMRSN",
    source_type: "national_surveillance",
    dataset_slug: "icmr-amrsn-annual-report-2023",
    dataset_title: "ICMR-AMRSN Annual Report 2023",
    dataset_version: "2023",
    report_year_label: "2023",
  },
  "1763981012_icmramrsnannualreport2024.pdf": {
    data_source_code: "icmr-amrsn",
    data_source_name:
      "Indian Council of Medical Research — Antimicrobial Resistance Surveillance & Research Network",
    acronym: "ICMR-AMRSN",
    source_type: "national_surveillance",
    dataset_slug: "icmr-amrsn-annual-report-2024",
    dataset_title: "ICMR-AMRSN Annual Report 2024",
    dataset_version: "2024",
    report_year_label: "2024",
  },
};

const SPECIMEN_MAP = {
  blood: "blood",
  urine: "urine",
  csf: "csf",
  "pus/wound": "pus/wound",
};

/**
 * RFC 4180 compliant CSV parser.
 */
export function parseCsv(text) {
  const rows = [];
  let row = [];
  let field = "";
  let inQuotes = false;
  let i = 0;

  if (text.charCodeAt(0) === 0xfeff) {
    i = 1;
  }

  while (i < text.length) {
    const ch = text[i];
    if (inQuotes) {
      if (ch === '"') {
        if (text[i + 1] === '"') {
          field += '"';
          i += 2;
        } else {
          inQuotes = false;
          i++;
        }
      } else {
        field += ch;
        i++;
      }
    } else if (ch === '"') {
      inQuotes = true;
      i++;
    } else if (ch === ",") {
      row.push(field);
      field = "";
      i++;
    } else if (ch === "\r") {
      row.push(field);
      rows.push(row);
      row = [];
      field = "";
      i += text[i + 1] === "\n" ? 2 : 1;
    } else if (ch === "\n") {
      row.push(field);
      rows.push(row);
      row = [];
      field = "";
      i++;
    } else {
      field += ch;
      i++;
    }
  }

  if (field.length > 0 || row.length > 0) {
    row.push(field);
    rows.push(row);
  }

  return rows;
}

/**
 * RFC 4180 CSV encoder with deterministic LF line endings.
 */
export function escapeCsvCell(value) {
  if (value === null || value === undefined) return "";
  const str = String(value);
  if (/[",\r\n]/.test(str)) {
    return `"${str.replace(/"/g, '""')}"`;
  }
  return str;
}

export function serializeCsv(headers, records) {
  const lines = [headers.map(escapeCsvCell).join(",")];
  for (const rec of records) {
    lines.push(headers.map((h) => escapeCsvCell(rec[h] ?? "")).join(","));
  }
  return lines.join("\n") + "\n";
}

function roundTo(num, decimals) {
  const factor = 10 ** decimals;
  return Math.round((num + Number.EPSILON) * factor) / factor;
}

function parseNumeric(raw) {
  const trimmed = String(raw ?? "").trim();
  if (trimmed === "") {
    return { kind: "empty", value: null, isInteger: false, raw: "" };
  }
  const value = Number(trimmed);
  if (!Number.isFinite(value)) {
    return { kind: "invalid", value: null, isInteger: false, raw: trimmed };
  }
  return {
    kind: "number",
    value,
    isInteger: Number.isInteger(value),
    raw: trimmed,
  };
}

function extractCareSettingFromNotes(notes) {
  const normalized = notes.trim();
  if (!normalized) return { value: "", source: "" };
  // Extract only unambiguous exact care-setting stratifications
  const match = normalized.match(
    /^stratified by\s+(ICU|OPD|Ward|Total|National|All Specimens)(?:;|$)/i
  );
  if (!match) return { value: "", source: "" };

  const token = match[1].toLowerCase();
  if (token === "icu") return { value: "icu", source: "notes" };
  if (token === "opd") return { value: "opd", source: "notes" };
  if (token === "ward") return { value: "ward", source: "notes" };
  if (token === "total" || token === "national" || token === "all specimens") {
    return { value: "all", source: "notes" };
  }
  return { value: "", source: "" };
}

function parseYear(rawYear) {
  const trimmed = rawYear.trim();
  if (/^\d{4}$/.test(trimmed)) {
    const y = Number(trimmed);
    if (y >= 1900 && y <= 2100) {
      return {
        kind: "single",
        surveillanceYear: String(y),
        startYear: String(y),
        endYear: String(y),
      };
    }
    return {
      kind: "invalid",
      surveillanceYear: "",
      startYear: "",
      endYear: "",
    };
  }
  const rangeMatch = trimmed.match(/^(\d{4})-(\d{2}|\d{4})$/);
  if (rangeMatch) {
    const start = Number(rangeMatch[1]);
    const endPart = rangeMatch[2];
    const end =
      endPart.length === 2
        ? Math.floor(start / 100) * 100 + Number(endPart)
        : Number(endPart);
    return {
      kind: "range",
      surveillanceYear: "",
      startYear: String(start),
      endYear: String(end),
    };
  }
  return {
    kind: "invalid",
    surveillanceYear: "",
    startYear: "",
    endYear: "",
  };
}

function bump(map, key, by = 1) {
  map.set(key, (map.get(key) || 0) + by);
}

export function processMasterDataset(
  inputPath = DEFAULT_INPUT,
  outputDir = DEFAULT_OUTPUT_DIR
) {
  const rawBuffer = fs.readFileSync(inputPath);
  const rawSha256 = crypto.createHash("sha256").update(rawBuffer).digest("hex");
  const parsed = parseCsv(rawBuffer.toString("utf8"));

  if (parsed.length === 0) {
    throw new Error(`Input CSV is empty: ${inputPath}`);
  }

  const headers = parsed[0];
  if (
    headers.length !== EXPECTED_HEADERS.length ||
    EXPECTED_HEADERS.some((h, idx) => headers[idx] !== h)
  ) {
    throw new Error(
      `Unexpected CSV headers. Expected ${JSON.stringify(
        EXPECTED_HEADERS
      )}, got ${JSON.stringify(headers)}`
    );
  }

  const dataRows = parsed.slice(1);
  const exactKeyCounts = new Map();
  const pageNotesKeyCounts = new Map();
  const pageNotesValues = new Map();

  // Pass 1: build raw rows & duplicate indexes
  const rawRecords = dataRows.map((cols, idx) => {
    if (cols.length !== EXPECTED_HEADERS.length) {
      throw new Error(
        `Row ${idx + 2} has ${cols.length} columns; expected ${EXPECTED_HEADERS.length}`
      );
    }
    const rec = { _row: idx + 2 };
    EXPECTED_HEADERS.forEach((h, hi) => {
      rec[h] = cols[hi] ?? "";
    });

    const exactKey = EXPECTED_HEADERS.map((h) => rec[h]).join("\u001f");
    bump(exactKeyCounts, exactKey);

    const pageNotesKey = [
      rec.year,
      rec.organism,
      rec.antimicrobial,
      rec.specimen_type,
      rec.source_pdf,
      rec.source_page,
      rec.notes,
    ]
      .map((s) => s.trim().toLowerCase())
      .join("|");
    bump(pageNotesKeyCounts, pageNotesKey);

    const valSig = `${rec.n_tested.trim()}|${rec.n_resistant.trim()}|${rec.pct_resistant.trim()}`;
    if (!pageNotesValues.has(pageNotesKey)) {
      pageNotesValues.set(pageNotesKey, new Set());
    }
    pageNotesValues.get(pageNotesKey).add(valSig);

    rec._exactKey = exactKey;
    rec._pageNotesKey = pageNotesKey;
    return rec;
  });

  // Pass 2: validate & standardize each row (without assigning final clean/review yet)
  const exactSeen = new Map();
  const orgCounts = new Map();
  const abxCounts = new Map();
  const sourceStats = new Map();

  const processed = rawRecords.map((rec) => {
    const blocking = [];
    const warnings = [];

    const origYear = rec.year.trim();
    const origOrg = rec.organism.trim();
    const origAbx = rec.antimicrobial.trim();
    const origSpecimen = rec.specimen_type.trim();
    const origStd = rec.interpretation_standard.trim();
    const sourcePdf = rec.source_pdf.trim();
    const sourcePage = rec.source_page.trim();
    const origNotes = rec.notes.trim();

    bump(orgCounts, origOrg);
    bump(abxCounts, origAbx);

    if (!sourceStats.has(sourcePdf)) {
      sourceStats.set(sourcePdf, {
        count: 0,
        minPage: Infinity,
        maxPage: -Infinity,
        missingCounts: 0,
        discGt1: 0,
      });
    }
    const sStat = sourceStats.get(sourcePdf);
    sStat.count++;
    const pageNum = Number(sourcePage);
    if (Number.isInteger(pageNum)) {
      sStat.minPage = Math.min(sStat.minPage, pageNum);
      sStat.maxPage = Math.max(sStat.maxPage, pageNum);
    }

    // Source mapping
    const srcInfo = SOURCE_MAP[sourcePdf] ?? null;
    if (!sourcePdf || !sourcePage || !srcInfo) {
      blocking.push("MISSING_OR_UNKNOWN_SOURCE_REF");
    }

    // Geography check
    const geoName = rec.geography_name.trim();
    const geoLevel = rec.geography_level.trim().toLowerCase();
    if (geoName !== "India" || geoLevel !== "national") {
      blocking.push("UNEXPECTED_GEOGRAPHY");
    }

    // Year check
    const yr = parseYear(origYear);
    if (yr.kind === "range") {
      blocking.push("MULTI_YEAR_PERIOD");
    } else if (yr.kind === "invalid") {
      blocking.push("INVALID_YEAR_FORMAT");
    }
    if (origYear !== rec.time_period.trim()) {
      blocking.push("YEAR_TIME_PERIOD_MISMATCH");
    }

    // Check year mentions inside notes (e.g. "Year-2016" or "Year 2021")
    const noteYearMatch = origNotes.match(/Year[-\s]+(\d{4})\b/i);
    if (noteYearMatch) {
      if (yr.kind === "single" && noteYearMatch[1] !== yr.surveillanceYear) {
        blocking.push("YEAR_NOTES_CONFLICT");
      } else if (yr.kind === "single") {
        warnings.push("YEAR_CONFIRMED_BY_NOTES");
      }
    }
    if (/Year-(?:\.\d+)?\s*(?:;|$)/i.test(origNotes)) {
      blocking.push("INCOMPLETE_YEAR_LABEL_IN_NOTES");
    }

    // Organism mapping
    const orgInfo = origOrg ? ORGANISM_MAP[origOrg] : null;
    if (!origOrg) {
      blocking.push("MISSING_ORGANISM");
    } else if (!orgInfo) {
      blocking.push("UNMAPPED_ORGANISM");
    } else if (orgInfo.mapping_status !== "exact_species") {
      warnings.push(
        orgInfo.is_phenotype_subset
          ? "ORGANISM_PHENOTYPE_SUBSET"
          : `ORGANISM_${orgInfo.mapping_status.toUpperCase()}`
      );
    }

    // Antimicrobial mapping
    const abxInfo = origAbx ? ANTIBIOTIC_MAP[origAbx] : null;
    if (!origAbx) {
      blocking.push("MISSING_ANTIMICROBIAL");
    } else if (!abxInfo) {
      blocking.push("UNMAPPED_ANTIMICROBIAL");
    } else if (abxInfo.mapping_status === "merged_synonym") {
      warnings.push("ANTIMICROBIAL_SYNONYM_MAPPED");
    }

    // Specimen mapping
    const specimenNorm = origSpecimen
      ? SPECIMEN_MAP[origSpecimen.toLowerCase()] ?? origSpecimen.toLowerCase()
      : "";
    if (!specimenNorm) {
      warnings.push("MISSING_SPECIMEN_TYPE");
    }

    // Interpretation standard
    if (!origStd) {
      warnings.push("MISSING_INTERPRETATION_STANDARD");
    }

    // Notes quality checks
    if (/Unnamed:/i.test(origNotes)) {
      blocking.push("UNNAMED_ARTIFACT_IN_NOTES");
    }
    if (/counts?\s+inferred/i.test(origNotes)) {
      blocking.push("COUNTS_INFERRED_IN_NOTES");
    }
    if (/\bsusceptible\b/i.test(origNotes)) {
      blocking.push("SUSCEPTIBLE_KEYWORD_IN_NOTES");
    }

    const careSettingExtracted = extractCareSettingFromNotes(origNotes);
    if (careSettingExtracted.value) {
      warnings.push("CARE_SETTING_EXTRACTED_FROM_NOTES");
    } else if (/stratified by/i.test(origNotes)) {
      warnings.push("NON_STANDARD_STRATUM_IN_NOTES");
    }

    // Numeric checks
    const nt = parseNumeric(rec.n_tested);
    const nr = parseNumeric(rec.n_resistant);
    const pct = parseNumeric(rec.pct_resistant);

    if (nt.kind === "empty" || nr.kind === "empty") {
      sStat.missingCounts++;
    }

    if (nt.kind === "invalid" || nr.kind === "invalid" || pct.kind === "invalid") {
      blocking.push("INVALID_NUMERIC_VALUE");
    }
    if (
      (nt.kind === "number" && nt.value < 0) ||
      (nr.kind === "number" && nr.value < 0) ||
      (pct.kind === "number" && pct.value < 0)
    ) {
      blocking.push("NEGATIVE_VALUE");
    }
    if (
      (nt.kind === "number" && !nt.isInteger) ||
      (nr.kind === "number" && !nr.isInteger)
    ) {
      blocking.push("NON_INTEGER_COUNT");
    }
    if (pct.kind === "number" && pct.value > 100) {
      blocking.push("PCT_OUT_OF_RANGE");
    }

    if (nt.kind === "empty" && nr.kind === "empty" && pct.kind === "empty") {
      blocking.push("ALL_METRICS_MISSING");
    } else if (nt.kind === "empty" && nr.kind === "number") {
      blocking.push("RESISTANT_WITHOUT_TESTED");
    } else if (nt.kind === "number" && nr.kind === "empty") {
      blocking.push("TESTED_WITHOUT_RESISTANT");
    } else if (nt.kind === "empty" && nr.kind === "empty" && pct.kind === "number") {
      warnings.push("MISSING_COUNTS_PCT_ONLY");
    }

    if (nt.kind === "number" && nr.kind === "number" && nr.value > nt.value) {
      blocking.push("RESISTANT_EXCEEDS_TESTED");
    }

    if (nt.kind === "number" && nt.value === 0) {
      if (pct.kind === "number") {
        blocking.push("ZERO_TESTED_WITH_PCT");
      } else {
        blocking.push("ZERO_TESTED_NO_DATA");
      }
    }

    // Derived preview percentage matching PostgreSQL generated column formula
    let derivedPct = null;
    let pctDiffPp = null;
    if (
      nt.kind === "number" &&
      nt.isInteger &&
      nt.value > 0 &&
      nr.kind === "number" &&
      nr.isInteger &&
      nr.value >= 0 &&
      nr.value <= nt.value
    ) {
      derivedPct = roundTo((nr.value / nt.value) * 100, 3);
      if (pct.kind === "number") {
        pctDiffPp = roundTo(Math.abs(derivedPct - pct.value), 3);
        if (pctDiffPp > 1.0) {
          blocking.push("PCT_DISCREPANCY_GT_1PP");
          sStat.discGt1++;
          if (
            Math.abs(100 - derivedPct - pct.value) <= 1.5 &&
            Math.abs(derivedPct - 50) > 5
          ) {
            warnings.push("POSSIBLE_S_R_INVERSION");
          }
        } else if (pctDiffPp > 0.5) {
          warnings.push("PCT_ROUNDING_DIFF_0_5_TO_1PP");
        }
      } else {
        warnings.push("PCT_NOT_REPORTED_DERIVED_FROM_COUNTS");
      }
    } else if (pct.kind === "number" && pct.value >= 0 && pct.value <= 100) {
      // Fallback to reported_resistance_pct (never 0 for missing!)
      derivedPct = roundTo(pct.value, 3);
    }

    // Exact raw duplicate check
    const exactTotal = exactKeyCounts.get(rec._exactKey);
    const seenIndex = (exactSeen.get(rec._exactKey) || 0) + 1;
    exactSeen.set(rec._exactKey, seenIndex);
    if (exactTotal > 1) {
      if (seenIndex === 1) {
        warnings.push("HAS_EXACT_DUPLICATE_IN_RAW");
      } else {
        blocking.push("EXACT_DUPLICATE_ROW");
      }
    }

    // Duplicate key conflict check (same PDF, page, year, organism, antimicrobial, specimen, notes)
    const keyTotal = pageNotesKeyCounts.get(rec._pageNotesKey);
    const distinctValueSigs = pageNotesValues.get(rec._pageNotesKey).size;
    if (keyTotal > 1) {
      if (distinctValueSigs > 1) {
        blocking.push("DUPLICATE_KEY_CONFLICT");
      } else if (!blocking.includes("EXACT_DUPLICATE_ROW")) {
        warnings.push("DUPLICATE_KEY_IDENTICAL_VALUES");
      }
    }

    // Natural key matching uidx_resistance_observations_natural_key
    const naturalKey = [
      srcInfo ? srcInfo.dataset_slug : "",
      "IND",
      orgInfo ? orgInfo.code : "",
      abxInfo ? abxInfo.code : "",
      yr.surveillanceYear,
      specimenNorm.toLowerCase(),
      careSettingExtracted.value.toLowerCase(),
      "", // age_group not provided in master CSV
    ].join("|");

    return {
      raw_row_number: rec._row,
      original_year: origYear,
      original_organism: origOrg,
      original_antimicrobial: origAbx,
      original_specimen_type: origSpecimen,
      original_interpretation_standard: origStd,
      dataset_slug: srcInfo ? srcInfo.dataset_slug : "",
      country_iso3: "IND",
      country_name: "India",
      organism_code: orgInfo ? orgInfo.code : "",
      organism_name: orgInfo ? orgInfo.scientific_name : "",
      antibiotic_code: abxInfo ? abxInfo.code : "",
      antibiotic_name: abxInfo ? abxInfo.name : "",
      surveillance_year: yr.surveillanceYear,
      surveillance_year_start: yr.startYear,
      surveillance_year_end: yr.endYear,
      specimen_category: specimenNorm,
      care_setting: careSettingExtracted.value,
      age_group: "",
      // Preserve counts strictly as integers when valid; leave empty (NULL) when missing
      number_tested: nt.kind === "number" && nt.isInteger ? String(nt.value) : "",
      number_resistant:
        nr.kind === "number" && nr.isInteger ? String(nr.value) : "",
      original_n_tested: rec.n_tested.trim(),
      original_n_resistant: rec.n_resistant.trim(),
      reported_resistance_pct: rec.pct_resistant.trim(),
      derived_resistance_pct_preview:
        derivedPct !== null ? String(derivedPct) : "",
      pct_difference_pp: pctDiffPp !== null ? String(pctDiffPp) : "",
      breakpoint_standard: origStd,
      breakpoint_version: "",
      data_quality_status: "pending",
      is_published: "false",
      source_pdf: sourcePdf,
      source_page: sourcePage,
      source_row_ref: `${sourcePdf}#p${sourcePage}:row${rec._row}`,
      provenance_notes: origNotes
        ? `raw_notes=${origNotes}`
        : "raw_notes=(empty)",
      original_notes: origNotes,
      natural_key: naturalKey,
      _blocking: blocking,
      _warnings: warnings,
    };
  });

  // Pass 3: detect PostgreSQL natural-key collisions among otherwise clean rows
  const candidateKeyCounts = new Map();
  for (const row of processed) {
    if (row._blocking.length === 0) {
      bump(candidateKeyCounts, row.natural_key);
    }
  }

  let dbNaturalKeyCollisions = 0;
  for (const row of processed) {
    if (row._blocking.length === 0 && candidateKeyCounts.get(row.natural_key) > 1) {
      row._blocking.push("DB_NATURAL_KEY_COLLISION");
      dbNaturalKeyCollisions++;
    }
  }

  // Finalize flags & split deterministically
  const cleaned = [];
  const review = [];
  const blockingFlagCounts = new Map();
  const warningFlagCounts = new Map();

  for (const row of processed) {
    const blockingUnique = [...new Set(row._blocking)].sort();
    const warningsUnique = [...new Set(row._warnings)].sort();
    const allFlags = [...blockingUnique, ...warningsUnique];

    for (const f of blockingUnique) bump(blockingFlagCounts, f);
    for (const f of warningsUnique) bump(warningFlagCounts, f);

    const out = {
      raw_row_number: row.raw_row_number,
      record_disposition:
        blockingUnique.length === 0 ? "clean_candidate" : "review_required",
      dataset_slug: row.dataset_slug,
      country_iso3: row.country_iso3,
      country_name: row.country_name,
      organism_code: row.organism_code,
      organism_name: row.organism_name,
      antibiotic_code: row.antibiotic_code,
      antibiotic_name: row.antibiotic_name,
      surveillance_year: row.surveillance_year,
      surveillance_year_start: row.surveillance_year_start,
      surveillance_year_end: row.surveillance_year_end,
      specimen_category: row.specimen_category,
      care_setting: row.care_setting,
      age_group: row.age_group,
      number_tested: row.number_tested,
      number_resistant: row.number_resistant,
      reported_resistance_pct: row.reported_resistance_pct,
      derived_resistance_pct_preview: row.derived_resistance_pct_preview,
      pct_difference_pp: row.pct_difference_pp,
      breakpoint_standard: row.breakpoint_standard,
      breakpoint_version: row.breakpoint_version,
      data_quality_status: row.data_quality_status,
      quality_flags: allFlags.join(";"),
      blocking_flags: blockingUnique.join(";"),
      warning_flags: warningsUnique.join(";"),
      source_pdf: row.source_pdf,
      source_page: row.source_page,
      source_row_ref: row.source_row_ref,
      provenance_notes: row.provenance_notes,
      is_published: row.is_published,
      natural_key: row.natural_key,
      original_year: row.original_year,
      original_organism: row.original_organism,
      original_antimicrobial: row.original_antimicrobial,
      original_specimen_type: row.original_specimen_type,
      original_n_tested: row.original_n_tested,
      original_n_resistant: row.original_n_resistant,
      original_interpretation_standard: row.original_interpretation_standard,
      original_notes: row.original_notes,
    };

    if (blockingUnique.length === 0) {
      cleaned.push(out);
    } else {
      review.push(out);
    }
  }

  // Deterministic ordering by original raw_row_number
  cleaned.sort((a, b) => a.raw_row_number - b.raw_row_number);
  review.sort((a, b) => a.raw_row_number - b.raw_row_number);

  // Build reference tables deterministically
  const organismRef = Object.keys(ORGANISM_MAP)
    .sort((a, b) => a.localeCompare(b))
    .map((label) => {
      const m = ORGANISM_MAP[label];
      return {
        original_label: label,
        code: m.code,
        scientific_name: m.scientific_name,
        common_name: m.common_name,
        taxonomic_rank: m.taxonomic_rank,
        gram_status: m.gram_status,
        ncbi_taxon_id: "",
        who_priority_tier: "",
        is_phenotype_subset: String(m.is_phenotype_subset),
        raw_record_count: String(orgCounts.get(label) || 0),
        mapping_status: m.mapping_status,
        is_published: "false",
        notes: m.notes,
      };
    });

  const antibioticRef = Object.keys(ANTIBIOTIC_MAP)
    .sort((a, b) => a.localeCompare(b))
    .map((label) => {
      const m = ANTIBIOTIC_MAP[label];
      return {
        original_label: label,
        code: m.code,
        name: m.name,
        antibiotic_class: m.antibiotic_class,
        subclass: m.subclass,
        atc_code: "",
        aware_category: "",
        who_essential: "",
        raw_record_count: String(abxCounts.get(label) || 0),
        mapping_status: m.mapping_status,
        is_published: "false",
        notes: m.notes,
      };
    });

  const sourceRef = Object.keys(SOURCE_MAP)
    .sort((a, b) =>
      SOURCE_MAP[a].dataset_slug.localeCompare(SOURCE_MAP[b].dataset_slug)
    )
    .map((pdf) => {
      const s = SOURCE_MAP[pdf];
      const st = sourceStats.get(pdf) || {
        count: 0,
        minPage: "",
        maxPage: "",
        missingCounts: 0,
        discGt1: 0,
      };
      return {
        source_pdf: pdf,
        data_source_code: s.data_source_code,
        data_source_name: s.data_source_name,
        acronym: s.acronym,
        source_type: s.source_type,
        dataset_slug: s.dataset_slug,
        dataset_title: s.dataset_title,
        dataset_version: s.dataset_version,
        report_year_label: s.report_year_label,
        raw_record_count: String(st.count),
        min_page: st.minPage === Infinity ? "" : String(st.minPage),
        max_page: st.maxPage === -Infinity ? "" : String(st.maxPage),
        missing_count_rows: String(st.missingCounts),
        pct_discrepancy_gt_1pp_rows: String(st.discGt1),
        official_url: "",
        license_name: "",
        citation_text: "",
        is_published: "false",
        notes: "Verify official URL, license, and exact citation text from source PDF in Phase 04.3.",
      };
    });

  const obsHeaders = [
    "raw_row_number",
    "record_disposition",
    "dataset_slug",
    "country_iso3",
    "country_name",
    "organism_code",
    "organism_name",
    "antibiotic_code",
    "antibiotic_name",
    "surveillance_year",
    "surveillance_year_start",
    "surveillance_year_end",
    "specimen_category",
    "care_setting",
    "age_group",
    "number_tested",
    "number_resistant",
    "reported_resistance_pct",
    "derived_resistance_pct_preview",
    "pct_difference_pp",
    "breakpoint_standard",
    "breakpoint_version",
    "data_quality_status",
    "quality_flags",
    "blocking_flags",
    "warning_flags",
    "source_pdf",
    "source_page",
    "source_row_ref",
    "provenance_notes",
    "is_published",
    "natural_key",
    "original_year",
    "original_organism",
    "original_antimicrobial",
    "original_specimen_type",
    "original_n_tested",
    "original_n_resistant",
    "original_interpretation_standard",
    "original_notes",
  ];

  const orgHeaders = [
    "original_label",
    "code",
    "scientific_name",
    "common_name",
    "taxonomic_rank",
    "gram_status",
    "ncbi_taxon_id",
    "who_priority_tier",
    "is_phenotype_subset",
    "raw_record_count",
    "mapping_status",
    "is_published",
    "notes",
  ];

  const abxHeaders = [
    "original_label",
    "code",
    "name",
    "antibiotic_class",
    "subclass",
    "atc_code",
    "aware_category",
    "who_essential",
    "raw_record_count",
    "mapping_status",
    "is_published",
    "notes",
  ];

  const srcHeaders = [
    "source_pdf",
    "data_source_code",
    "data_source_name",
    "acronym",
    "source_type",
    "dataset_slug",
    "dataset_title",
    "dataset_version",
    "report_year_label",
    "raw_record_count",
    "min_page",
    "max_page",
    "missing_count_rows",
    "pct_discrepancy_gt_1pp_rows",
    "official_url",
    "license_name",
    "citation_text",
    "is_published",
    "notes",
  ];

  fs.mkdirSync(outputDir, { recursive: true });

  fs.writeFileSync(
    path.join(outputDir, "amr_india_master_cleaned.csv"),
    serializeCsv(obsHeaders, cleaned),
    "utf8"
  );
  fs.writeFileSync(
    path.join(outputDir, "amr_india_master_review.csv"),
    serializeCsv(obsHeaders, review),
    "utf8"
  );
  fs.writeFileSync(
    path.join(outputDir, "organism_reference.csv"),
    serializeCsv(orgHeaders, organismRef),
    "utf8"
  );
  fs.writeFileSync(
    path.join(outputDir, "antibiotic_reference.csv"),
    serializeCsv(abxHeaders, antibioticRef),
    "utf8"
  );
  fs.writeFileSync(
    path.join(outputDir, "source_reference.csv"),
    serializeCsv(srcHeaders, sourceRef),
    "utf8"
  );

  // Verify strict row accounting
  if (cleaned.length + review.length !== rawRecords.length) {
    throw new Error(
      `Row accounting mismatch: cleaned(${cleaned.length}) + review(${review.length}) !== raw(${rawRecords.length})`
    );
  }

  // Verify cleaned set has zero duplicate natural keys
  const uniqueCleanKeys = new Set(cleaned.map((r) => r.natural_key));
  if (uniqueCleanKeys.size !== cleaned.length) {
    throw new Error("Cleaned dataset contains duplicate database natural keys!");
  }

  const sortEntries = (m) =>
    [...m.entries()].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]));

  return {
    inputPath,
    outputDir,
    rawSha256,
    rawBytes: rawBuffer.length,
    totalRawRows: rawRecords.length,
    cleanedRows: cleaned.length,
    reviewRows: review.length,
    dbNaturalKeyCollisions,
    uniqueCleanNaturalKeys: uniqueCleanKeys.size,
    organismRefRows: organismRef.length,
    antibioticRefRows: antibioticRef.length,
    sourceRefRows: sourceRef.length,
    blockingFlags: Object.fromEntries(sortEntries(blockingFlagCounts)),
    warningFlags: Object.fromEntries(sortEntries(warningFlagCounts)),
    blankOrganismRows: orgCounts.get("") || 0,
  };
}

// Run as CLI if executed directly
const isDirectRun =
  process.argv[1] && path.resolve(process.argv[1]) === __filename;

if (isDirectRun) {
  const summary = processMasterDataset();
  console.log("=== AMR Sentinel Phase 04.2 Validation & Cleaning Summary ===");
  console.log(JSON.stringify(summary, null, 2));
}
