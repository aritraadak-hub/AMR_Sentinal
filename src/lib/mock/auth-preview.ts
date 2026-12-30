/**
 * Presentation-only mock data for Phase 4.2 UI foundation review.
 *
 * IMPORTANT:
 * - Zero real credentials, zero Supabase calls, zero live permissions.
 * - Observations below are ILLUSTRATIVE UI PLACEHOLDERS only — they are NOT
 *   actual ICMR-AMRSN measurements and must never be treated as scientific data.
 * - All 164 live 2023 pilot observations remain untouched and unpublished in Supabase.
 */

export type UserRole = "viewer" | "researcher" | "curator" | "admin";

export type MeasurePolarity =
  | "susceptible"
  | "intermediate"
  | "resistant"
  | "non_susceptible";

export type ReviewQualityStatus =
  | "pending"
  | "verified"
  | "flagged"
  | "excluded";

export interface MockUserProfile {
  id: string;
  displayName: string;
  email: string;
  emailVerified: boolean;
  institution: string;
  roles: UserRole[];
  lastSignInLabel: string;
  authMethod: string;
  initials: string;
}

export interface MockReviewObservation {
  id: string;
  sourceRowRef: string;
  datasetSlug: string;
  sourceReportName: string;
  sourceTableRef: string;
  pdfPage: number;
  printedPage: string;
  organismName: string;
  stratumLabel: string;
  antibioticName: string;
  antibioticCode: string | null;
  surveillancePeriod: string;
  reportedMeasureType: MeasurePolarity;
  reportedNumerator: number | null;
  numberTested: number | null;
  reportedPercentage: number | null;
  derivedPercentage: number | null;
  absDiffPp: number | null;
  numberResistant: number | null;
  reportedResistancePct: number | null;
  dataQualityStatus: ReviewQualityStatus;
  publicationEligible: boolean;
  isPublished: boolean;
  sourceFootnote: string | null;
  qualityFlags: string[];
  validationNotes: string;
}

export interface MockAuditEvent {
  id: string;
  actorName: string;
  actorRole: UserRole;
  timestampLabel: string;
  action: string;
  transitionLabel: string;
  rationale: string;
}

export const ROLE_DESCRIPTIONS: Record<UserRole, string> = {
  viewer: "Read-only access to explicitly published surveillance data.",
  researcher:
    "Read access to published surveillance data and future export tooling.",
  curator:
    "Inspects unpublished staging rows and prepares quality review decisions (future Phase 4.3+).",
  admin:
    "Full curation oversight, role administration, and single-row publish approval (future Phase 4.3+).",
};

export const MOCK_CURRENT_USER: MockUserProfile = {
  id: "mock-user-00000000-0000-0000-0000-preview",
  displayName: "Dr. Preview Curator",
  email: "curator.preview@example.org",
  emailVerified: true,
  institution: "Demo Surveillance Lab (Mock Profile)",
  roles: ["curator"],
  lastSignInLabel: "Preview session — no live authentication",
  authMethod: "Email & Password (Mock UI)",
  initials: "PC",
};

/**
 * Intentionally synthetic UI rows exercising every polarity, quality,
 * small-n, suppressed-percentage, and quality-flag state for layout review.
 */
export const MOCK_REVIEW_OBSERVATIONS: MockReviewObservation[] = [
  {
    id: "mock-obs-1",
    sourceRowRef: "MOCK-T-A-001",
    datasetSlug: "mock-ui-preview-dataset",
    sourceReportName: "Illustrative Preview Report (Not Real Data)",
    sourceTableRef: "Mock Table A",
    pdfPage: 101,
    printedPage: "95",
    organismName: "Example Organism Alpha",
    stratumLabel: "All isolates (mock stratum)",
    antibioticName: "Example Agent One",
    antibioticCode: "MOCK-01",
    surveillancePeriod: "2023",
    reportedMeasureType: "susceptible",
    reportedNumerator: 80,
    numberTested: 200,
    reportedPercentage: 40.0,
    derivedPercentage: 40.0,
    absDiffPp: 0.0,
    numberResistant: null,
    reportedResistancePct: null,
    dataQualityStatus: "pending",
    publicationEligible: false,
    isPublished: false,
    sourceFootnote: "Mock footnote demonstrating verbatim source citation display.",
    qualityFlags: [],
    validationNotes: "Synthetic row demonstrating standard susceptible (S) layout.",
  },
  {
    id: "mock-obs-2",
    sourceRowRef: "MOCK-T-B-002",
    datasetSlug: "mock-ui-preview-dataset",
    sourceReportName: "Illustrative Preview Report (Not Real Data)",
    sourceTableRef: "Mock Table B",
    pdfPage: 112,
    printedPage: "106",
    organismName: "Example Organism Beta",
    stratumLabel: "Non-faecal specimens (mock stratum)",
    antibioticName: "Example Agent Two*",
    antibioticCode: null,
    surveillancePeriod: "2022–2023",
    reportedMeasureType: "intermediate",
    reportedNumerator: 95,
    numberTested: 100,
    reportedPercentage: 95.1,
    derivedPercentage: 95.0,
    absDiffPp: 0.1,
    numberResistant: null,
    reportedResistancePct: null,
    dataQualityStatus: "pending",
    publicationEligible: false,
    isPublished: false,
    sourceFootnote: "*Mock footnote illustrating intermediate-only reporting note.",
    qualityFlags: ["rounding_diff_minor"],
    validationNotes:
      "Synthetic row verifying intermediate (I) polarity badge and multi-year display.",
  },
  {
    id: "mock-obs-3",
    sourceRowRef: "MOCK-T-C-003",
    datasetSlug: "mock-ui-preview-dataset",
    sourceReportName: "Illustrative Preview Report (Not Real Data)",
    sourceTableRef: "Mock Table C",
    pdfPage: 128,
    printedPage: "122",
    organismName: "Example Organism Gamma",
    stratumLabel: "Blood isolates — Subnational site (mock)",
    antibioticName: "Example Agent Three",
    antibioticCode: "MOCK-03",
    surveillancePeriod: "2023",
    reportedMeasureType: "susceptible",
    reportedNumerator: 12,
    numberTested: 18,
    reportedPercentage: null,
    derivedPercentage: 66.7,
    absDiffPp: null,
    numberResistant: null,
    reportedResistancePct: null,
    dataQualityStatus: "flagged",
    publicationEligible: false,
    isPublished: false,
    sourceFootnote: "Percentage suppressed in mock source when denominator < 30.",
    qualityFlags: ["small_denominator", "suppressed_pct"],
    validationNotes:
      "Synthetic row confirming suppressed % displays as em dash (—), never 0%.",
  },
  {
    id: "mock-obs-4",
    sourceRowRef: "MOCK-T-D-004",
    datasetSlug: "mock-ui-preview-dataset",
    sourceReportName: "Illustrative Preview Report (Not Real Data)",
    sourceTableRef: "Mock Table D",
    pdfPage: 140,
    printedPage: "134",
    organismName: "Example Organism Delta",
    stratumLabel: "National aggregate (mock)",
    antibioticName: "Example Agent Four",
    antibioticCode: "MOCK-04",
    surveillancePeriod: "2023",
    reportedMeasureType: "non_susceptible",
    reportedNumerator: 42,
    numberTested: 150,
    reportedPercentage: 28.0,
    derivedPercentage: 28.0,
    absDiffPp: 0.0,
    numberResistant: null,
    reportedResistancePct: null,
    dataQualityStatus: "excluded",
    publicationEligible: false,
    isPublished: false,
    sourceFootnote: null,
    qualityFlags: ["mock_excluded_example"],
    validationNotes:
      "Synthetic row demonstrating non-susceptible (NS) and excluded status badges.",
  },
  {
    id: "mock-obs-5",
    sourceRowRef: "MOCK-T-D-005",
    datasetSlug: "mock-ui-preview-dataset",
    sourceReportName: "Illustrative Preview Report (Not Real Data)",
    sourceTableRef: "Mock Table D",
    pdfPage: 141,
    printedPage: "135",
    organismName: "Example Organism Epsilon",
    stratumLabel: "National aggregate (mock)",
    antibioticName: "Example Agent Five",
    antibioticCode: "MOCK-05",
    surveillancePeriod: "2023",
    reportedMeasureType: "resistant",
    reportedNumerator: 36,
    numberTested: 120,
    reportedPercentage: 30.0,
    derivedPercentage: 30.0,
    absDiffPp: 0.0,
    numberResistant: 36,
    reportedResistancePct: 30.0,
    dataQualityStatus: "verified",
    publicationEligible: false,
    isPublished: false,
    sourceFootnote: "Illustrative R-measure example (NOT from 2023 pilot dataset).",
    qualityFlags: [],
    validationNotes:
      "Synthetic row demonstrating resistant (R) badge with populated R columns.",
  },
];

/** Intentionally empty so AuditTimeline renders its empty state during UI review. */
export const MOCK_AUDIT_EVENTS: MockAuditEvent[] = [];
