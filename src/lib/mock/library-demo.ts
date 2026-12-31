/**
 * Synthetic demonstration fixtures and pure filtering/citation helpers for the
 * offline Dataset Library (/datasets) and Research Library (/research).
 *
 * IMPORTANT:
 * - ZERO real research papers, ZERO real authors, ZERO DOIs, ZERO URLs.
 * - All entries below are clearly labelled SYNTHETIC DEMO / TEMPLATE records
 *   for offline UI and workflow testing only.
 * - Zero connection to Supabase; all 164 verified 2023 pilot observations
 *   remain staged, pending, and unpublished.
 */

export type DemoDatasetSourceType =
  | "national_surveillance"
  | "international_agency"
  | "academic_consortium"
  | "institutional_repository";

export type DemoDatasetScope = "national" | "multi_country" | "subnational";

export type DemoValidationStatus =
  | "validated"
  | "passed_with_warnings"
  | "pending"
  | "draft";

export type DemoMeasureCode = "R" | "S" | "I" | "NS";

export interface DemoDatasetEntry {
  id: string;
  slug: string;
  title: string;
  sourceLabel: string;
  sourceType: DemoDatasetSourceType;
  scope: DemoDatasetScope;
  scopeLabel: string;
  version: string;
  yearStart: number;
  yearEnd: number;
  recordCount: number | null;
  measures: DemoMeasureCode[];
  validationStatus: DemoValidationStatus;
  licenseLabel: string;
  checksumLabel: string;
  provenanceSummary: string;
  extractionMethod: string;
  qualityNotes: string;
  isPublished: false;
  syntheticDemo: true;
}

export interface DatasetFilters {
  query: string;
  sourceType: "" | DemoDatasetSourceType;
  scope: "" | DemoDatasetScope;
  validationStatus: "" | DemoValidationStatus;
  measure: "" | DemoMeasureCode;
}

export const DATASET_SOURCE_TYPE_LABELS: Record<DemoDatasetSourceType, string> = {
  national_surveillance: "National Surveillance",
  international_agency: "International Agency",
  academic_consortium: "Academic Consortium",
  institutional_repository: "Institutional Repository",
};

export const DATASET_SCOPE_LABELS: Record<DemoDatasetScope, string> = {
  national: "National",
  multi_country: "Multi-country",
  subnational: "Subnational",
};

export const DATASET_VALIDATION_LABELS: Record<DemoValidationStatus, string> = {
  validated: "Validated (Demo)",
  passed_with_warnings: "Warnings (Demo)",
  pending: "Pending Review",
  draft: "Draft Fixture",
};

export const DEMO_DATASETS: DemoDatasetEntry[] = [
  {
    id: "DEMO-DS-001",
    slug: "synthetic-national-panel-a",
    title: "Synthetic National Surveillance Fixture A",
    sourceLabel: "Demo Source Alpha (Placeholder)",
    sourceType: "national_surveillance",
    scope: "national",
    scopeLabel: "Synthetic Country A (National)",
    version: "v0.1-demo",
    yearStart: 2020,
    yearEnd: 2024,
    recordCount: 400,
    measures: ["R"],
    validationStatus: "validated",
    licenseLabel: "TBD — synthetic fixture",
    checksumLabel: "SHA-256 unavailable (offline fixture)",
    provenanceSummary:
      "Placeholder national-level fixture illustrating Resistant (R) only metadata, versioning, and checksum display.",
    extractionMethod: "Synthetic generator (offline)",
    qualityNotes: "No real surveillance measurements included.",
    isPublished: false,
    syntheticDemo: true,
  },
  {
    id: "DEMO-DS-002",
    slug: "synthetic-susceptibility-panel-b",
    title: "Synthetic Susceptibility & Intermediate Fixture B",
    sourceLabel: "Demo Source Beta (Placeholder)",
    sourceType: "national_surveillance",
    scope: "subnational",
    scopeLabel: "4 Synthetic Subnational Regions",
    version: "v0.1-demo",
    yearStart: 2020,
    yearEnd: 2024,
    recordCount: 310,
    measures: ["S", "I"],
    validationStatus: "passed_with_warnings",
    licenseLabel: "TBD — synthetic fixture",
    checksumLabel: "SHA-256 unavailable (offline fixture)",
    provenanceSummary:
      "Placeholder fixture demonstrating strict S/I polarity separation, missing-year gap (2022), and small-sample warnings (n < 30).",
    extractionMethod: "Synthetic generator (offline)",
    qualityNotes: "Includes intentional null denominator and sparse rows for UI testing.",
    isPublished: false,
    syntheticDemo: true,
  },
  {
    id: "DEMO-DS-003",
    slug: "synthetic-multicountry-template-c",
    title: "Synthetic Multi-Country Surveillance Template C",
    sourceLabel: "Demo Agency Gamma (Placeholder)",
    sourceType: "international_agency",
    scope: "multi_country",
    scopeLabel: "Multi-country placeholder",
    version: "v0.0-draft",
    yearStart: 2019,
    yearEnd: 2023,
    recordCount: null,
    measures: ["R", "S"],
    validationStatus: "pending",
    licenseLabel: "Pending license verification",
    checksumLabel: "Not ingested (template only)",
    provenanceSummary:
      "Illustrates how an un-ingested multi-country catalog entry displays null record counts and pending validation status.",
    extractionMethod: "Pending ingestion",
    qualityNotes: "Record count intentionally null — never displayed as zero.",
    isPublished: false,
    syntheticDemo: true,
  },
  {
    id: "DEMO-DS-004",
    slug: "synthetic-consortium-draft-d",
    title: "Synthetic Academic Consortium Schema Fixture D",
    sourceLabel: "Demo Consortium Delta (Placeholder)",
    sourceType: "academic_consortium",
    scope: "subnational",
    scopeLabel: "Institutional site placeholder",
    version: "v0.0-draft",
    yearStart: 2022,
    yearEnd: 2024,
    recordCount: 0,
    measures: ["NS"],
    validationStatus: "draft",
    licenseLabel: "Pending attribution review",
    checksumLabel: "Not ingested (template only)",
    provenanceSummary:
      "Placeholder demonstrating Non-susceptible (NS) metadata tagging and zero-observation draft state.",
    extractionMethod: "Not extracted",
    qualityNotes: "Empty NS fixture; never borrows R, S, or I rows.",
    isPublished: false,
    syntheticDemo: true,
  },
];

export type ResearchCategory =
  | "surveillance_guideline"
  | "peer_reviewed_literature"
  | "technical_standard";

export type ResearchDocumentType =
  | "protocol_template"
  | "article_template"
  | "taxonomy_template";

export type ResearchCitationFormat = "apa" | "bibtex" | "plainText";

export interface DemoResearchRecord {
  id: string;
  title: string;
  category: ResearchCategory;
  documentType: ResearchDocumentType;
  year: number | null;
  authorLabel: string;
  venueLabel: string;
  identifierLabel: string;
  scopeNote: string;
  tags: string[];
  syntheticTemplate: true;
}

export interface ResearchFilters {
  query: string;
  category: "" | ResearchCategory;
  year: string;
  documentType: "" | ResearchDocumentType;
}

export const RESEARCH_CATEGORY_LABELS: Record<ResearchCategory, string> = {
  surveillance_guideline: "Surveillance Guidelines",
  peer_reviewed_literature: "Peer-Reviewed Literature",
  technical_standard: "Technical Standards & Taxonomies",
};

export const RESEARCH_DOCUMENT_TYPE_LABELS: Record<ResearchDocumentType, string> = {
  protocol_template: "Protocol Template",
  article_template: "Article Template",
  taxonomy_template: "Taxonomy Template",
};

/**
 * Intentionally synthetic template cards ONLY — zero real or fabricated
 * academic citations, authors, journals, DOIs, or URLs.
 */
export const DEMO_RESEARCH_RECORDS: DemoResearchRecord[] = [
  {
    id: "TMPL-REF-001",
    title: "Template Slot: National AST Reporting Guideline",
    category: "surveillance_guideline",
    documentType: "protocol_template",
    year: 2024,
    authorLabel: "Unassigned (template placeholder)",
    venueLabel: "No issuing body linked yet",
    identifierLabel: "No DOI / URL assigned",
    scopeNote:
      "Placeholder demonstrating how verified national surveillance guidelines and breakpoint protocols will be indexed.",
    tags: ["template", "guideline", "breakpoints"],
    syntheticTemplate: true,
  },
  {
    id: "TMPL-REF-002",
    title: "Template Slot: Aggregate Surveillance Methodology Paper",
    category: "peer_reviewed_literature",
    documentType: "article_template",
    year: 2023,
    authorLabel: "Unassigned (template placeholder)",
    venueLabel: "No journal linked yet",
    identifierLabel: "No DOI / URL assigned",
    scopeNote:
      "Placeholder demonstrating how verified peer-reviewed articles will display provenance metadata and copyable citations.",
    tags: ["template", "methodology", "weighted-pct"],
    syntheticTemplate: true,
  },
  {
    id: "TMPL-REF-003",
    title: "Template Slot: Antimicrobial Nomenclature & Classification",
    category: "technical_standard",
    documentType: "taxonomy_template",
    year: 2024,
    authorLabel: "Unassigned (template placeholder)",
    venueLabel: "No standards body linked yet",
    identifierLabel: "No DOI / URL assigned",
    scopeNote:
      "Placeholder for verified organism taxonomy, ATC code, and AWaRe reference standards once formally curated.",
    tags: ["template", "taxonomy", "nomenclature"],
    syntheticTemplate: true,
  },
  {
    id: "TMPL-REF-004",
    title: "Template Slot: Small-Sample Reporting Standards Note",
    category: "surveillance_guideline",
    documentType: "protocol_template",
    year: null,
    authorLabel: "Unassigned (template placeholder)",
    venueLabel: "No issuing body linked yet",
    identifierLabel: "No DOI / URL assigned",
    scopeNote:
      "Placeholder showing how records lacking a verified publication year display an honest unavailable state (—).",
    tags: ["template", "small-sample", "suppression"],
    syntheticTemplate: true,
  },
];

export function filterDatasets(
  datasets: readonly DemoDatasetEntry[],
  filters: DatasetFilters
): DemoDatasetEntry[] {
  const q = filters.query.trim().toLowerCase();

  return datasets.filter((entry) => {
    if (filters.sourceType && entry.sourceType !== filters.sourceType) {
      return false;
    }
    if (filters.scope && entry.scope !== filters.scope) {
      return false;
    }
    if (
      filters.validationStatus &&
      entry.validationStatus !== filters.validationStatus
    ) {
      return false;
    }
    if (filters.measure && !entry.measures.includes(filters.measure)) {
      return false;
    }
    if (q) {
      const haystack = [
        entry.id,
        entry.slug,
        entry.title,
        entry.sourceLabel,
        entry.scopeLabel,
        entry.version,
        entry.provenanceSummary,
        entry.measures.join(" "),
      ]
        .join(" ")
        .toLowerCase();
      if (!haystack.includes(q)) return false;
    }
    return true;
  });
}

export function filterResearchRecords(
  records: readonly DemoResearchRecord[],
  filters: ResearchFilters
): DemoResearchRecord[] {
  const q = filters.query.trim().toLowerCase();

  return records.filter((record) => {
    if (filters.category && record.category !== filters.category) {
      return false;
    }
    if (filters.documentType && record.documentType !== filters.documentType) {
      return false;
    }
    if (filters.year) {
      if (filters.year === "unspecified") {
        if (record.year !== null) return false;
      } else if (String(record.year) !== filters.year) {
        return false;
      }
    }
    if (q) {
      const haystack = [
        record.id,
        record.title,
        record.scopeNote,
        RESEARCH_CATEGORY_LABELS[record.category],
        RESEARCH_DOCUMENT_TYPE_LABELS[record.documentType],
        record.tags.join(" "),
      ]
        .join(" ")
        .toLowerCase();
      if (!haystack.includes(q)) return false;
    }
    return true;
  });
}

/**
 * Generates APA, BibTeX, or plain-text citation copy strictly from available
 * record fields. Clearly labels synthetic template entries and NEVER invents
 * authors, journals, DOIs, or URLs.
 */
export function formatLibraryCitation(
  record: DemoResearchRecord,
  format: ResearchCitationFormat
): string {
  const yearLabel = record.year === null ? "n.d." : String(record.year);
  const categoryLabel = RESEARCH_CATEGORY_LABELS[record.category];
  const notice =
    "Synthetic template entry — not a real publication or verified reference";
  const key = `amr_sentinel_${record.id.toLowerCase().replace(/[^a-z0-9]+/g, "_")}`;

  if (format === "apa") {
    return `AMR Sentinel. (${yearLabel}). ${record.title} [${categoryLabel}; ${notice}]. ${record.identifierLabel}.`;
  }

  if (format === "bibtex") {
    return [
      `@misc{${key},`,
      `  title = {${record.title}},`,
      `  year = {${yearLabel}},`,
      `  note = {${notice}; category: ${categoryLabel}; ${record.identifierLabel}},`,
      `}`,
    ].join("\n");
  }

  return `${record.title} (${yearLabel}) — ${categoryLabel}. ${notice}. Author: ${record.authorLabel}. Venue: ${record.venueLabel}. Identifier: ${record.identifierLabel}.`;
}
