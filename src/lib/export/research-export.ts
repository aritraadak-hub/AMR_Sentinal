/**
 * AMR Sentinel — Offline Research Export & Citation Utilities
 *
 * Pure, deterministic helpers for exporting filtered aggregate surveillance
 * tables and longitudinal trend series as CSV or JSON, plus honest citation
 * snippets built STRICTLY from available platform/source metadata.
 *
 * Scientific & Integrity Guarantees:
 * - Preserves explicit R, S, I, and NS polarity labels (never mixes modes or
 *   computes 100 - % S).
 * - Preserves sample sizes, AST denominators, and NULL values (never coerces
 *   missing/zero denominators to 0%).
 * - Flags small samples (n < 30) and explicitly labels synthetic demo data.
 * - Neutralizes CSV spreadsheet formula injection (=, +, -, @, tab, CR) on
 *   untrusted text cells while keeping numeric values intact.
 * - NEVER invents authors, journals, volumes, DOIs, or fake publication URLs.
 */

export type ExportMeasureType =
  | "resistant"
  | "susceptible"
  | "intermediate"
  | "non_susceptible";

export interface ExportObservationRow {
  id: string;
  year: number;
  region: string;
  organism: string;
  antibiotic: string;
  measureType: ExportMeasureType;
  testedCount: number | null;
  numeratorCount: number | null;
  percentage: number | null;
}

export interface ExportTrendPoint {
  year: number;
  pct: number | null;
  astCount: number;
  numeratorCount: number;
  observationCount: number;
  smallSampleRows: number;
}

export interface ExportTrendSeries {
  id: string;
  label: string;
  points: ExportTrendPoint[];
}

export interface ExportSummaryMeta {
  observationCount: number;
  astCount: number;
  numeratorCount: number;
  weightedPct: number | null;
  smallSampleRows: number;
  nullOrInvalidRows: number;
}

export interface ExportFilterMeta {
  region?: string;
  organism?: string;
  antibiotic?: string;
  yearStart?: number;
  yearEnd?: number;
  searchQuery?: string;
  compareBy?: "organism" | "antibiotic";
  extraFilters?: string[];
}

export interface ExportMetadata {
  platformName?: string;
  platformFullName?: string;
  viewName: string;
  sourceLabel?: string;
  syntheticDemo: boolean;
  measureType: ExportMeasureType;
  measureCode: string;
  measureLabel: string;
  filters: ExportFilterMeta;
  summary: ExportSummaryMeta;
  generatedAt?: string;
  smallSampleThreshold?: number;
}

export interface CitationBundle {
  apa: string;
  bibtex: string;
  plainText: string;
}

const DEFAULT_PLATFORM_NAME = "AMR Sentinel";
const DEFAULT_PLATFORM_FULL_NAME =
  "Antimicrobial Resistance Surveillance and Intelligence Platform";
const DEFAULT_SMALL_SAMPLE_THRESHOLD = 30;
const FORMULA_PREFIX_RE = /^[=+\-@\t\r]/;

function isValidDenom(
  tested: number | null,
  numerator: number | null
): boolean {
  return (
    tested !== null &&
    numerator !== null &&
    Number.isFinite(tested) &&
    Number.isFinite(numerator) &&
    tested > 0 &&
    numerator >= 0 &&
    numerator <= tested
  );
}

/**
 * Escapes a CSV cell following RFC 4180 and neutralizes spreadsheet formula
 * injection on string cells starting with =, +, -, @, TAB, or CR.
 */
export function csvEscape(value: string | number | boolean | null | undefined): string {
  if (value === null || value === undefined) return "";
  if (typeof value === "number") {
    return Number.isFinite(value) ? String(value) : "";
  }
  if (typeof value === "boolean") {
    return value ? "true" : "false";
  }
  const safe = FORMULA_PREFIX_RE.test(value) ? `'${value}` : value;
  if (/[",\r\n]/.test(safe)) {
    return `"${safe.replace(/"/g, '""')}"`;
  }
  return safe;
}

export function buildMethodologyNotes(meta: ExportMetadata): string[] {
  const threshold = meta.smallSampleThreshold ?? DEFAULT_SMALL_SAMPLE_THRESHOLD;
  const notes = [
    meta.syntheticDemo
      ? "DATA NOTICE: Synthetic demonstration data only — NOT real surveillance findings or published scientific records."
      : "DATA NOTICE: Verified surveillance export with preserved source provenance.",
    `Measurement isolation: Restricted strictly to ${meta.measureLabel} (${meta.measureCode}). Never combines R, S, I, or NS and never computes resistance as 100 - % S.`,
    "Weighted percentage formula: sum(numeratorCount) / sum(testedAstCount) * 100 across valid denominators (never an unweighted mean of row percentages).",
    "Denominators represent aggregate antibiotic susceptibility tests (ASTs), not deduplicated unique patient isolates.",
    "Missing, null, zero, or invalid denominators remain null/blank and are never coerced to 0%.",
    `Small-sample flag: rows with valid denominator < ${threshold} are preserved and explicitly flagged.`,
  ];
  return notes;
}

function formatFilterSummary(filters: ExportFilterMeta): string {
  const parts: string[] = [];
  if (filters.compareBy) parts.push(`compareBy=${filters.compareBy}`);
  if (filters.region) parts.push(`region=${filters.region}`);
  if (filters.organism) parts.push(`organism=${filters.organism}`);
  if (filters.antibiotic) parts.push(`antibiotic=${filters.antibiotic}`);
  if (filters.yearStart !== undefined && filters.yearEnd !== undefined) {
    parts.push(`years=${filters.yearStart}-${filters.yearEnd}`);
  }
  if (filters.searchQuery && filters.searchQuery.trim()) {
    parts.push(`search=${filters.searchQuery.trim()}`);
  }
  if (filters.extraFilters && filters.extraFilters.length > 0) {
    parts.push(...filters.extraFilters);
  }
  return parts.length > 0 ? parts.join("; ") : "none";
}

function buildMetadataHeaderComments(meta: ExportMetadata): string[] {
  const platform = meta.platformName ?? DEFAULT_PLATFORM_NAME;
  const fullName = meta.platformFullName ?? DEFAULT_PLATFORM_FULL_NAME;
  const generatedAt = meta.generatedAt ?? new Date().toISOString();
  const dataLabel = meta.syntheticDemo
    ? "SYNTHETIC DEMO DATA ONLY (NOT REAL FINDINGS)"
    : meta.sourceLabel ?? "Verified Surveillance Export";

  const lines = [
    `# ${platform} — ${fullName}`,
    `# View: ${meta.viewName}`,
    `# Data Label: ${dataLabel}`,
    `# Measurement Mode: ${meta.measureLabel} (${meta.measureCode})`,
    `# Active Filters: ${formatFilterSummary(meta.filters)}`,
    `# Summary: observations=${meta.summary.observationCount}; valid_asts=${meta.summary.astCount}; numerator_sum=${meta.summary.numeratorCount}; weighted_pct=${meta.summary.weightedPct === null ? "NULL" : meta.summary.weightedPct.toFixed(1)}; small_sample_rows=${meta.summary.smallSampleRows}; null_or_invalid_rows=${meta.summary.nullOrInvalidRows}`,
    `# Generated At (UTC): ${generatedAt}`,
    ...buildMethodologyNotes(meta).map((note) => `# Methodology: ${note}`),
  ];

  return lines;
}

export function formatObservationsCsv(
  rows: readonly ExportObservationRow[],
  meta: ExportMetadata
): string {
  const threshold = meta.smallSampleThreshold ?? DEFAULT_SMALL_SAMPLE_THRESHOLD;
  const headerComments = buildMetadataHeaderComments(meta);
  const columns = [
    "id",
    "year",
    "region",
    "organism",
    "antibiotic",
    "measure_type",
    "measure_code",
    "numerator_count",
    "tested_ast_count",
    "percentage",
    "small_sample_flag",
    "denominator_status",
    "data_label",
  ];

  const dataLabel = meta.syntheticDemo ? "synthetic_demo" : "verified";
  const dataLines = rows.map((row) => {
    const valid = isValidDenom(row.testedCount, row.numeratorCount);
    const isSmall = valid && (row.testedCount as number) < threshold;
    const pct =
      valid && row.percentage !== null && Number.isFinite(row.percentage)
        ? Number(row.percentage.toFixed(1))
        : null;

    return [
      row.id,
      row.year,
      row.region,
      row.organism,
      row.antibiotic,
      row.measureType,
      meta.measureCode,
      valid ? row.numeratorCount : null,
      valid ? row.testedCount : null,
      pct,
      isSmall,
      valid ? "valid" : "null_or_invalid",
      dataLabel,
    ]
      .map(csvEscape)
      .join(",");
  });

  return [...headerComments, columns.join(","), ...dataLines].join("\n");
}

export function formatObservationsJson(
  rows: readonly ExportObservationRow[],
  meta: ExportMetadata
): string {
  const threshold = meta.smallSampleThreshold ?? DEFAULT_SMALL_SAMPLE_THRESHOLD;
  const generatedAt = meta.generatedAt ?? new Date().toISOString();

  const payload = {
    metadata: {
      platform: meta.platformName ?? DEFAULT_PLATFORM_NAME,
      platformFullName: meta.platformFullName ?? DEFAULT_PLATFORM_FULL_NAME,
      view: meta.viewName,
      dataLabel: meta.syntheticDemo ? "synthetic_demo" : "verified",
      syntheticDemo: meta.syntheticDemo,
      sourceLabel: meta.sourceLabel ?? null,
      measureType: meta.measureType,
      measureCode: meta.measureCode,
      measureLabel: meta.measureLabel,
      filters: meta.filters,
      summary: {
        ...meta.summary,
        uniqueIsolates: null,
      },
      smallSampleThreshold: threshold,
      generatedAt,
      methodologyNotes: buildMethodologyNotes(meta),
    },
    records: rows.map((row) => {
      const valid = isValidDenom(row.testedCount, row.numeratorCount);
      return {
        id: row.id,
        year: row.year,
        region: row.region,
        organism: row.organism,
        antibiotic: row.antibiotic,
        measureType: row.measureType,
        measureCode: meta.measureCode,
        numeratorCount: valid ? row.numeratorCount : null,
        testedAstCount: valid ? row.testedCount : null,
        percentage:
          valid && row.percentage !== null && Number.isFinite(row.percentage)
            ? Number(row.percentage.toFixed(1))
            : null,
        smallSampleFlag: valid && (row.testedCount as number) < threshold,
        denominatorStatus: valid ? "valid" : "null_or_invalid",
        syntheticDemo: meta.syntheticDemo,
      };
    }),
  };

  return JSON.stringify(payload, null, 2);
}

export function formatTrendSeriesCsv(
  series: readonly ExportTrendSeries[],
  meta: ExportMetadata
): string {
  const headerComments = buildMetadataHeaderComments(meta);
  const columns = [
    "series_dimension",
    "series_label",
    "year",
    "measure_type",
    "measure_code",
    "numerator_count",
    "tested_ast_count",
    "observation_count",
    "weighted_percentage",
    "small_sample_rows",
    "data_label",
  ];

  const dimension = meta.filters.compareBy ?? "organism";
  const dataLabel = meta.syntheticDemo ? "synthetic_demo" : "verified";
  const lines: string[] = [];

  for (const item of series) {
    for (const pt of item.points) {
      lines.push(
        [
          dimension,
          item.label,
          pt.year,
          meta.measureType,
          meta.measureCode,
          pt.astCount > 0 ? pt.numeratorCount : null,
          pt.astCount > 0 ? pt.astCount : null,
          pt.observationCount,
          pt.pct !== null && Number.isFinite(pt.pct)
            ? Number(pt.pct.toFixed(1))
            : null,
          pt.smallSampleRows,
          dataLabel,
        ]
          .map(csvEscape)
          .join(",")
      );
    }
  }

  return [...headerComments, columns.join(","), ...lines].join("\n");
}

export function formatTrendSeriesJson(
  series: readonly ExportTrendSeries[],
  meta: ExportMetadata
): string {
  const threshold = meta.smallSampleThreshold ?? DEFAULT_SMALL_SAMPLE_THRESHOLD;
  const generatedAt = meta.generatedAt ?? new Date().toISOString();

  const payload = {
    metadata: {
      platform: meta.platformName ?? DEFAULT_PLATFORM_NAME,
      platformFullName: meta.platformFullName ?? DEFAULT_PLATFORM_FULL_NAME,
      view: meta.viewName,
      seriesDimension: meta.filters.compareBy ?? "organism",
      dataLabel: meta.syntheticDemo ? "synthetic_demo" : "verified",
      syntheticDemo: meta.syntheticDemo,
      sourceLabel: meta.sourceLabel ?? null,
      measureType: meta.measureType,
      measureCode: meta.measureCode,
      measureLabel: meta.measureLabel,
      filters: meta.filters,
      summary: {
        ...meta.summary,
        uniqueIsolates: null,
      },
      smallSampleThreshold: threshold,
      generatedAt,
      methodologyNotes: buildMethodologyNotes(meta),
    },
    series: series.map((item) => ({
      id: item.id,
      label: item.label,
      points: item.points.map((pt) => ({
        year: pt.year,
        numeratorCount: pt.astCount > 0 ? pt.numeratorCount : null,
        testedAstCount: pt.astCount > 0 ? pt.astCount : null,
        observationCount: pt.observationCount,
        weightedPercentage:
          pt.pct !== null && Number.isFinite(pt.pct)
            ? Number(pt.pct.toFixed(1))
            : null,
        smallSampleRows: pt.smallSampleRows,
      })),
    })),
  };

  return JSON.stringify(payload, null, 2);
}

/**
 * Generates APA, BibTeX, and plain-text citation snippets strictly from
 * available metadata. Never fabricates authors, journals, DOIs, or fake URLs.
 */
export function formatCitations(meta: ExportMetadata): CitationBundle {
  const platform = meta.platformName ?? DEFAULT_PLATFORM_NAME;
  const fullName = meta.platformFullName ?? DEFAULT_PLATFORM_FULL_NAME;
  const generatedAt = meta.generatedAt ?? new Date().toISOString();
  const year = generatedAt.slice(0, 4);
  const dateOnly = generatedAt.slice(0, 10);
  const yearSpan =
    meta.filters.yearStart !== undefined && meta.filters.yearEnd !== undefined
      ? `${meta.filters.yearStart}–${meta.filters.yearEnd}`
      : "unspecified period";
  const statusTag = meta.syntheticDemo
    ? "Synthetic demonstration data — not real surveillance findings"
    : meta.sourceLabel ?? "Source metadata pending publication";
  const slug = meta.viewName
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "_")
    .replace(/^_|_$/g, "");
  const citeKey = `amr_sentinel_${slug}_${meta.measureCode.toLowerCase()}_${year}`;

  const apa = `${platform}. (${year}). ${meta.viewName}: ${meta.measureLabel} (${yearSpan}) [${statusTag}]. ${fullName}. Accessed ${dateOnly}.`;

  const bibtex = [
    `@misc{${citeKey},`,
    `  title = {${platform}: ${meta.viewName} -- ${meta.measureLabel} (${yearSpan})},`,
    `  year = {${year}},`,
    `  howpublished = {${fullName}},`,
    `  note = {${statusTag}; exported ${dateOnly}; filter scope: ${formatFilterSummary(meta.filters)}; no DOI or external authors assigned},`,
    `}`,
  ].join("\n");

  const plainText = `${platform} (${fullName}) — ${meta.viewName}, ${meta.measureLabel} (${yearSpan}). Status: ${statusTag}. Exported: ${dateOnly}. Active filters: ${formatFilterSummary(meta.filters)}. Observations: ${meta.summary.observationCount}; Valid ASTs: ${meta.summary.astCount}; Weighted ${meta.measureCode}: ${meta.summary.weightedPct === null ? "unavailable" : `${meta.summary.weightedPct.toFixed(1)}%`}.`;

  return { apa, bibtex, plainText };
}

export function buildExportFilename(
  viewSlug: string,
  measureCode: string,
  extension: "csv" | "json",
  syntheticDemo: boolean,
  generatedAt?: string
): string {
  const safeView = viewSlug
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");
  const safeCode = measureCode
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "");
  const datePart = (generatedAt ?? new Date().toISOString()).slice(0, 10);
  const demoTag = syntheticDemo ? "-demo" : "";
  return `amr-sentinel-${safeView}-${safeCode}${demoTag}-${datePart}.${extension}`;
}

export function triggerBrowserDownload(
  content: string,
  filename: string,
  mimeType: string
): void {
  const blob = new Blob([content], { type: mimeType });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = filename;
  link.style.display = "none";
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}
