/**
 * AMR Sentinel — Scientific Readiness, Variable Audit & Experiment Registry
 *
 * Strictly evidence-grounded inventory derived from verified repository files:
 *   - Live Supabase RLS published surveillance pool (805 rows: 90 R, 711 S, 4 I)
 *   - data/raw/PRJEB107017_AssemblyDetails.txt (26 contig-level BioSample rows)
 *   - data/raw/hospital_locations.csv (14 unlinked institutional coordinates)
 *   - docs/CONSOLIDATED_SCIENTIFIC_REVIEW_REPORT.md
 *
 * SCIENTIFIC INTEGRITY INVARIANT:
 *   - Zero fabricated ARG gene counts, model scores, calibration curves,
 *     uncertainty intervals, sampling strategies, or budget curves.
 *   - VERIFIED_EXPERIMENTS remains strictly empty until reproducible runs
 *     with checksums, seeds, code SHAs, and logs are completed and reviewed.
 */

export type EvidenceLayerType =
  | "observed"
  | "assembly_metadata"
  | "model_output"
  | "experimental_result"
  | "not_evaluated";

export interface VariableAuditRow {
  variable: string;
  domain: "Clinical AMR" | "Genomic / ARG" | "Environmental" | "Geospatial" | "Modeling / Covariates";
  status: "available" | "partial" | "missing";
  source: string;
  note: string;
}

export interface EvaluationMetricSpec {
  id: string;
  category: "Discrimination" | "Calibration" | "Uncertainty" | "Spatial / Temporal" | "Sampling Efficiency";
  metric: string;
  formulaOrDefinition: string;
  prerequisite: string;
  status: "not_evaluated";
}

export interface BiasEntry {
  id: string;
  title: string;
  severity: "High" | "Moderate" | "Low";
  evidence: string;
  mitigation: string;
}

export interface ReproducibilityItem {
  id: string;
  requirement: string;
  currentState: "implemented" | "partial" | "pending";
  detail: string;
}

export interface ExperimentRecord {
  experimentId: string;
  title: string;
  category: "model_evaluation" | "uncertainty_calibration" | "sampling_strategy" | "arg_profiling";
  datasetVersion: string;
  codeCommitSha: string;
  randomSeed: number | null;
  status: "completed" | "not_evaluated";
  methodology: string;
  metrics: Record<string, number | string | null>;
  limitations: string;
  createdAt: string;
}

export interface PrjebAssemblyRecord {
  assembly: string;
  level: string;
  wgs: string;
  bioSample: string;
  taxonomy: string;
}

/**
 * Verbatim metadata from data/raw/PRJEB107017_AssemblyDetails.txt (26 rows).
 * IMPORTANT: These are genome assembly accessions only. No CARD / ResFinder /
 * AMRFinderPlus ARG annotations, virulence profiles, or environmental sample
 * metadata (matrix, date, coordinates) are present in the repository yet.
 */
export const PRJEB107017_ASSEMBLIES: readonly PrjebAssemblyRecord[] = [
  { assembly: "GCA_978243245.1", level: "Contig", wgs: "CDYKBD000000000", bioSample: "SAMEA121050447", taxonomy: "Acinetobacter pittii" },
  { assembly: "GCA_978247545.1", level: "Contig", wgs: "CDYKRS000000000", bioSample: "SAMEA121050463", taxonomy: "Acinetobacter shaoyimingii" },
  { assembly: "GCA_978247915.1", level: "Contig", wgs: "CDYKTD000000000", bioSample: "SAMEA121050472", taxonomy: "Alcaligenes ammonioxydans" },
  { assembly: "GCA_979492545.1", level: "Contig", wgs: "CEFMGT000000000", bioSample: "SAMEA121050455", taxonomy: "Brucella ciceri" },
  { assembly: "GCA_979502475.1", level: "Contig", wgs: "CEFNOO000000000", bioSample: "SAMEA121050461", taxonomy: "Brucella lupini" },
  { assembly: "GCA_978247955.1", level: "Contig", wgs: "CDYKTH000000000", bioSample: "SAMEA121050471", taxonomy: "Burkholderia lata" },
  { assembly: "GCA_978247865.1", level: "Contig", wgs: "CDYKSZ000000000", bioSample: "SAMEA121050470", taxonomy: "Castellaniella defragrans" },
  { assembly: "GCA_978243395.1", level: "Contig", wgs: "CDYKBQ000000000", bioSample: "SAMEA121050452", taxonomy: "Cellulosimicrobium cellulans" },
  { assembly: "GCA_978243315.1", level: "Contig", wgs: "CDYKBK000000000", bioSample: "SAMEA121050449", taxonomy: "Citrobacter sedlakii" },
  { assembly: "GCA_978241145.1", level: "Contig", wgs: "CDYJSZ000000000", bioSample: "SAMEA121050448", taxonomy: "Enterococcus faecium" },
  { assembly: "GCA_978243425.1", level: "Contig", wgs: "CDYKBW000000000", bioSample: "SAMEA121050453", taxonomy: "Haematomicrobium sanguinis" },
  { assembly: "GCA_978241015.1", level: "Contig", wgs: "CDYJSO000000000", bioSample: "SAMEA121050445", taxonomy: "Leclercia adecarboxylata" },
  { assembly: "GCA_979502505.1", level: "Contig", wgs: "CEFNOM000000000", bioSample: "SAMEA121050464", taxonomy: "Macrococcoides caseolyticum" },
  { assembly: "GCA_978243365.1", level: "Contig", wgs: "CDYKBP000000000", bioSample: "SAMEA121050451", taxonomy: "Morganella morganii" },
  { assembly: "GCA_978247205.1", level: "Contig", wgs: "CDYKQD000000000", bioSample: "SAMEA121050466", taxonomy: "Paenarthrobacter ureafaciens" },
  { assembly: "GCA_979498125.1", level: "Contig", wgs: "CEFMZJ000000000", bioSample: "SAMEA121050457", taxonomy: "Pantoea anthophila" },
  { assembly: "GCA_978246205.1", level: "Contig", wgs: "CDYKMO000000000", bioSample: "SAMEA121050456", taxonomy: "Pantoea dispersa" },
  { assembly: "GCA_978246845.1", level: "Contig", wgs: "CDYKOL000000000", bioSample: "SAMEA121050462", taxonomy: "Providencia alcalifaciens" },
  { assembly: "GCA_978243445.1", level: "Contig", wgs: "CDYKBY000000000", bioSample: "SAMEA121050454", taxonomy: "Pseudomonas aeruginosa" },
  { assembly: "GCA_978247735.1", level: "Contig", wgs: "CDYKSM000000000", bioSample: "SAMEA121050465", taxonomy: "Pseudomonas ceruminis" },
  { assembly: "GCA_978243345.1", level: "Contig", wgs: "CDYKBN000000000", bioSample: "SAMEA121050450", taxonomy: "Serratia marcescens" },
  { assembly: "GCA_979492485.1", level: "Contig", wgs: "CEFMGS000000000", bioSample: "SAMEA121050460", taxonomy: "Serratia rhizosphaerae" },
  { assembly: "GCA_978247165.1", level: "Contig", wgs: "CDYKPW000000000", bioSample: "SAMEA121050459", taxonomy: "Serratia rhizosphaerae" },
  { assembly: "GCA_979581185.1", level: "Contig", wgs: "CEFZEX000000000", bioSample: "SAMEA121050469", taxonomy: "Staphylococcus arlettae" },
  { assembly: "GCA_978247845.1", level: "Contig", wgs: "CDYKST000000000", bioSample: "SAMEA121050468", taxonomy: "Staphylococcus saprophyticus" },
  { assembly: "GCA_978247085.1", level: "Contig", wgs: "CDYKPT000000000", bioSample: "SAMEA121050467", taxonomy: "Stutzerimonas stutzeri" },
] as const;

/**
 * Completed, verified modeling / uncertainty / sampling / ARG experiments.
 * Strictly empty until reproducible runs are archived and peer-reviewed.
 */
export const VERIFIED_EXPERIMENTS: readonly ExperimentRecord[] = [];

export const VARIABLE_AUDIT: readonly VariableAuditRow[] = [
  {
    variable: "Organism, antibiotic, ATC code & WHO AWaRe class",
    domain: "Clinical AMR",
    status: "available",
    source: "Supabase public.organisms & public.antibiotics",
    note: "7 organisms (incl. MRSA phenotype subset linked to S. aureus) and 35 antibiotics; unverified fields remain NULL.",
  },
  {
    variable: "Aggregate AST numerator, tested denominator (N) & polarity (R/S/I)",
    domain: "Clinical AMR",
    status: "available",
    source: "Supabase public.resistance_observations (805 published rows)",
    note: "90 % R (NARS-Net 2019–2021), 711 % S (ICMR-AMRSN 2023), 4 % I (Colistin pilot). Strictly isolated.",
  },
  {
    variable: "Specimen scope, care setting (OPD/Ward/ICU) & PDF provenance",
    domain: "Clinical AMR",
    status: "available",
    source: "source_report_name, source_table_ref, pdf_page, printed_page",
    note: "10 specimen scopes across 12 source tables in 4 institutional PDFs (0 missing provenance keys).",
  },
  {
    variable: "Surveillance year (2017–2023)",
    domain: "Clinical AMR",
    status: "partial",
    source: "surveillance_year",
    note: "Sparse multi-year continuity: 2022 & 2024 ICMR-AMRSN PDFs are missing locally (1,619 blocked rows).",
  },
  {
    variable: "Isolate-level deduplicated ASTs & MIC distributions",
    domain: "Clinical AMR",
    status: "missing",
    source: "Not available in published aggregate tables",
    note: "Unique isolate count is reported as — unless deduplicated at source; 4 patient-level .dta files are strictly excluded.",
  },
  {
    variable: "Genome assembly & BioSample accessions (PRJEB107017)",
    domain: "Genomic / ARG",
    status: "partial",
    source: "data/raw/PRJEB107017_AssemblyDetails.txt",
    note: "26 contig-level accessions recorded locally; not ingested into Supabase and not linked to clinical rows.",
  },
  {
    variable: "ARG gene presence/absence, copy number & class annotations",
    domain: "Genomic / ARG",
    status: "missing",
    source: "Requires CARD / ResFinder / AMRFinderPlus run",
    note: "No verified ARG annotation matrix or sequence-read depth files exist in the repository.",
  },
  {
    variable: "Environmental matrix (wastewater, river, soil, sediment, air)",
    domain: "Environmental",
    status: "missing",
    source: "Not present in verified datasets",
    note: "Current 805 published rows originate from hospital/clinical surveillance networks, not environmental sampling.",
  },
  {
    variable: "Physicochemical & antimicrobial residue covariates",
    domain: "Environmental",
    status: "missing",
    source: "Not present",
    note: "No pH, temperature, BOD/COD, heavy metal, antibiotic concentration, or flow-rate measurements available.",
  },
  {
    variable: "Regional centre labels (RC1–RC21) vs. geocoded coordinates",
    domain: "Geospatial",
    status: "partial",
    source: "data/raw/hospital_locations.csv (14 rows, unlinked)",
    note: "Published observations use anonymized RC1–RC21 codes; 14 hospital lat/lon rows are unlinked to protect attribution integrity.",
  },
  {
    variable: "Population density, AMU consumption & sampling cost covariates",
    domain: "Modeling / Covariates",
    status: "missing",
    source: "Not linked (NACNET 2025 PDF raw only)",
    note: "Required before spatial risk modeling or budget-constrained sampling optimization can be evaluated.",
  },
];

export const SUITABLE_EVALUATION_METRICS: readonly EvaluationMetricSpec[] = [
  {
    id: "auroc-prauc",
    category: "Discrimination",
    metric: "AUROC & PR-AUC (binary threshold exceedance)",
    formulaOrDefinition: "Area under ROC / Precision-Recall curve for predicting resistance or ARG presence above a prespecified threshold.",
    prerequisite: "Linked isolate/site-level outcome labels and out-of-sample validation splits.",
    status: "not_evaluated",
  },
  {
    id: "brier",
    category: "Calibration",
    metric: "Brier Score & Expected Calibration Error (ECE)",
    formulaOrDefinition: "Mean squared probability error and binned reliability gap |accuracy − confidence| across predicted probabilities.",
    prerequisite: "Probabilistic model outputs evaluated on held-out site or temporal cohorts.",
    status: "not_evaluated",
  },
  {
    id: "picp-width",
    category: "Uncertainty",
    metric: "Predictive Interval Coverage (90% / 95% PICP) & Mean Width",
    formulaOrDefinition: "Fraction of held-out observations falling inside nominal Bayesian or conformal intervals versus interval sharpness.",
    prerequisite: "Calibrated posterior predictive or conformal prediction pipeline.",
    status: "not_evaluated",
  },
  {
    id: "block-cv",
    category: "Spatial / Temporal",
    metric: "Leave-One-Centre-Out & Forward-Year Block CV Error (MAE / RMSE)",
    formulaOrDefinition: "Weighted error evaluated across held-out regions and future surveillance years to prevent spatial/temporal leakage.",
    prerequisite: "Continuous multi-year panels (2022/2024 PDFs) and unblinded spatial site mapping.",
    status: "not_evaluated",
  },
  {
    id: "sampling-budget",
    category: "Sampling Efficiency",
    metric: "Budget-Normalized Uncertainty Reduction & Hot-Spot Recall@K",
    formulaOrDefinition: "Reduction in posterior variance or proportion of high-burden sites detected per unit sampling cost K vs. uniform baseline.",
    prerequisite: "Site-level cost model, true environmental sampling frame, and validated spatial covariance model.",
    status: "not_evaluated",
  },
];

export const BIAS_AND_LIMITATIONS: readonly BiasEntry[] = [
  {
    id: "clinical-vs-env",
    title: "Domain mismatch: clinical aggregate rows vs. environmental AMR",
    severity: "High",
    evidence:
      "All 805 live observations come from ICMR-AMRSN and NARS-Net India hospital surveillance reports (not wastewater, river, soil, or sludge).",
    mitigation:
      "Label all live data explicitly as institutional clinical surveillance; do not extrapolate findings directly to environmental reservoirs.",
  },
  {
    id: "tertiary-selection",
    title: "Tertiary-hospital & sentinel-centre selection bias",
    severity: "High",
    evidence:
      "Surveillance reflects participating tertiary centres and anonymized RC1–RC21 networks; RC18 is absent from Table 7.3 (S. aureus).",
    mitigation:
      "Report centre-level denominators verbatim and block national extrapolation without representativeness weighting.",
  },
  {
    id: "polarity-asymmetry",
    title: "Reporting polarity asymmetry across primary sources",
    severity: "High",
    evidence:
      "NARS-Net (2019–2021) contributes 90 % R observations; ICMR-AMRSN (2023) contributes 711 % S and 4 % I observations.",
    mitigation:
      "Strict R/S/I/NS database constraints and UI mode isolation; 100 − % S is never computed as resistance.",
  },
  {
    id: "small-sample-suppressed",
    title: "Small-sample variance & suppressed PDF cells",
    severity: "Moderate",
    evidence:
      "33 live rows have n < 30; 26 pilot rows have suppressed % in the PDF; 81 rows are quarantined (incl. 3 PDF printing errors).",
    mitigation:
      "Retain valid denominators with explicit n<30 and % suppressed in PDF warnings; keep quarantined rows strictly excluded.",
  },
  {
    id: "temporal-gaps",
    title: "Temporal sparsity & missing 2022/2024 source reports",
    severity: "Moderate",
    evidence:
      "2022 and 2024 ICMR-AMRSN PDFs are not yet available locally, blocking 1,619 additional candidate rows.",
    mitigation:
      "Break trend lines across missing years and document exact missing PDF filenames in dataset readiness logs.",
  },
  {
    id: "unlinked-genomics",
    title: "Unlinked genomic accessions without ARG annotations",
    severity: "Moderate",
    evidence:
      "PRJEB107017 provides 26 contig-level assembly IDs only; no ARG gene calls, sequencing depth, or sample matrix metadata exist.",
    mitigation:
      "Expose PRJEB107017 strictly as Assembly Metadata with zero fabricated ARG gene abundances or AMR phenotype links.",
  },
];

export const REPRODUCIBILITY_REQUIREMENTS: readonly ReproducibilityItem[] = [
  {
    id: "dataset-checksums",
    requirement: "Versioned datasets with SHA-256 checksums & source PDF page references",
    currentState: "implemented",
    detail: "All 4 live datasets carry checksum_sha256 metadata, version tags, and row-level PDF table/page references.",
  },
  {
    id: "polarity-isolation",
    requirement: "Immutable R/S/I/NS separation & weighted denominator pooling",
    currentState: "implemented",
    detail: "Enforced by PostgreSQL CHECK constraints (Migration 0005), adapter guards, and automated unit tests.",
  },
  {
    id: "quarantine-ledger",
    requirement: "Auditable exclusion ledger for quarantined & patient-level files",
    currentState: "implemented",
    detail: "81 quarantined aggregate rows, 9,289 legacy CSV rows, 277 unverified rows, and 4 .dta files stay strictly excluded.",
  },
  {
    id: "export-manifests",
    requirement: "Formula-safe CSV/JSON exports & honest non-fabricated citations",
    currentState: "implemented",
    detail: "Exports include provenance headers, polarity labels, denominators, and zero fabricated DOIs or authors.",
  },
  {
    id: "experiment-tracking",
    requirement: "Frozen experiment manifests (experiment ID, git SHA, seed, split hash)",
    currentState: "partial",
    detail: "Typed schema & /reports manifest download implemented; awaiting first verified modeling/ARG run.",
  },
  {
    id: "arg-pipeline",
    requirement: "Pinned ARG profiling workflow (e.g., AMRFinderPlus / CARD DB version)",
    currentState: "pending",
    detail: "Requires retrieval of FASTA contigs/reads for PRJEB107017 and pinned tool/database version archive.",
  },
  {
    id: "model-validation",
    requirement: "Spatial/temporal block-CV scripts & locked Python/R environment",
    currentState: "pending",
    detail: "Not yet implemented; requires linked environmental/site covariates and prespecified evaluation protocol.",
  },
];

export const RESEARCH_SECTIONS_CATALOG = [
  {
    number: "01",
    title: "Research Dashboard",
    href: "/dashboard",
    evidenceType: "observed" as EvidenceLayerType,
    status: "Live Data (805 rows)",
    description:
      "Weighted KPIs, organism/antibiotic distributions, and longitudinal trajectories across isolated R, S, I, and NS modes.",
    requiresAuth: true,
  },
  {
    number: "02",
    title: "Dataset Management",
    href: "/datasets",
    evidenceType: "observed" as EvidenceLayerType,
    status: "Live Catalog (4 datasets)",
    description:
      "Published dataset versions, coverage spans, SHA-256 provenance checksums, validation status, and source links.",
    requiresAuth: true,
  },
  {
    number: "03",
    title: "ARG Analysis",
    href: "/arg-analysis",
    evidenceType: "assembly_metadata" as EvidenceLayerType,
    status: "26 Accessions · ARG Pending",
    description:
      "Inventory of PRJEB107017 contig-level BioSample accessions. Gene-level ARG profiling is not yet executed.",
    requiresAuth: true,
  },
  {
    number: "04",
    title: "Model Evaluation",
    href: "/model-evaluation",
    evidenceType: "not_evaluated" as EvidenceLayerType,
    status: "Not Yet Evaluated",
    description:
      "Structured evaluation view for AUROC, PR-AUC, spatial/temporal block CV, and baseline comparisons.",
    requiresAuth: true,
  },
  {
    number: "05",
    title: "Uncertainty Analysis",
    href: "/uncertainty",
    evidenceType: "not_evaluated" as EvidenceLayerType,
    status: "Calibration Pending",
    description:
      "Distinguishes observational small-sample uncertainty (33 live n<30 rows) from uncomputed model calibration (ECE, Brier, PICP).",
    requiresAuth: true,
  },
  {
    number: "06",
    title: "Sampling Strategy Evaluation",
    href: "/sampling",
    evidenceType: "not_evaluated" as EvidenceLayerType,
    status: "Not Yet Evaluated",
    description:
      "Framework for adaptive vs. uniform/stratified allocation and budget-performance comparisons once site covariates exist.",
    requiresAuth: true,
  },
  {
    number: "07",
    title: "Geographic Visualization",
    href: "/map",
    evidenceType: "observed" as EvidenceLayerType,
    status: "Live Regional Grid",
    description:
      "Regional-centre summaries with polarity-isolated colour scales and explicit missing-data neutrality.",
    requiresAuth: true,
  },
  {
    number: "08",
    title: "Research Reports",
    href: "/reports",
    evidenceType: "observed" as EvidenceLayerType,
    status: "1 Baseline Report · Reproducible",
    description:
      "Structured reports capturing dataset version, experiment ID, methodology, results, limitations, and JSON manifest export.",
    requiresAuth: true,
  },
  {
    number: "09",
    title: "Methodology & Limitations",
    href: "/methodology",
    evidenceType: "observed" as EvidenceLayerType,
    status: "Public Reference",
    description:
      "Scientific rules, variable fitness audit, sources of bias, suitable evaluation metrics, and reproducibility checklist.",
    requiresAuth: false,
  },
] as const;
