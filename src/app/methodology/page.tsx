import type { Metadata } from "next";
import Link from "next/link";
import {
  AlertTriangle,
  Calculator,
  CheckCircle2,
  FileCheck2,
  GitBranch,
  Layers,
  MinusCircle,
  ShieldCheck,
} from "lucide-react";
import { EvidenceTypeBadge } from "@/components/research/EvidenceTypeBadge";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import {
  BIAS_AND_LIMITATIONS,
  REPRODUCIBILITY_REQUIREMENTS,
  SUITABLE_EVALUATION_METRICS,
  VARIABLE_AUDIT,
} from "@/lib/research/scientific-readiness";

export const metadata: Metadata = {
  title: "Methodology",
  description:
    "Implemented scientific calculation rules, R/S/I/NS isolation, small-sample warnings, data quality lifecycle, and source provenance standards for AMR Sentinel.",
};

const MEASURE_TYPES = [
  {
    code: "R",
    name: "Resistant (R)",
    rule: "Only explicitly reported resistant counts and percentages are stored and displayed in R mode.",
    classes: "border-rose-300 bg-rose-50 text-rose-900",
  },
  {
    code: "S",
    name: "Susceptible (S)",
    rule: "Kept strictly separate from resistance. Never converted into resistance via 100 − % S.",
    classes: "border-primary/30 bg-light-green text-forest",
  },
  {
    code: "I",
    name: "Intermediate (I)",
    rule: "Reported independently whenever source tables list intermediate susceptibility.",
    classes: "border-amber-300 bg-amber-50 text-amber-900",
  },
  {
    code: "NS",
    name: "Non-susceptible (NS)",
    rule: "Isolated mode that remains empty when no NS observations exist rather than borrowing R, S, or I rows.",
    classes: "border-orange-300 bg-orange-50 text-orange-900",
  },
] as const;

const QUALITY_STAGES = [
  {
    status: "pending",
    meaning:
      "Initial staged state after verified table extraction. Hidden from public dashboards and read-only views.",
  },
  {
    status: "verified",
    meaning:
      "Checked against original report table, page, footnote, counts, and polarity. Still unpublished until explicitly approved.",
  },
  {
    status: "flagged",
    meaning:
      "Contains an unresolved discrepancy, rounding outlier, or small-sample caveat requiring manual inspection.",
  },
  {
    status: "excluded",
    meaning:
      "Kept outside published analyses and public views (e.g., ambiguous denominators or quarantined duplicate keys).",
  },
] as const;

const PROVENANCE_FIELDS = [
  "Source report name & dataset version identifier",
  "Exact table reference, PDF page number, and printed page number",
  "Verbatim footnote text & extraction method classification",
  "Surveillance year or explicit multi-year period (never collapsed silently)",
  "Specimen scope, care setting, subnational region & stratification label",
  "SHA-256 export integrity & formula-safe CSV/JSON metadata headers",
] as const;

export default function MethodologyPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Information"
        badge="Project Rules Active"
        title="Methodology"
        description="Scientific aggregation rules, strict measurement polarity isolation, small-sample handling, data quality gates, and provenance standards enforced across AMR Sentinel."
      />

      {/* Honest current status */}
      <SectionCard
        title="Current Platform & Data Status"
        description="Clear separation between implemented offline rules, staged database records, and pending approval gates."
      >
        <p className="text-sm leading-relaxed text-foreground/80">
          Database migrations <strong>0001–0008</strong> are live in Supabase
          with <strong>805 verified aggregate observations</strong> published
          via audited RPCs (<code>90</code> resistant, <code>711</code>{" "}
          susceptible, and <code>4</code> intermediate) across{" "}
          <strong>4 datasets</strong>, <strong>2 primary sources</strong> (
          <code>ICMR-AMRSN</code> and <code>NARS-Net</code>),{" "}
          <strong>1 country</strong> (<code>India</code>),{" "}
          <strong>7 organisms</strong>, and <strong>35 antibiotics</strong>. All
          quarantined rows remain strictly excluded. Every user-facing route
          reads verified Supabase data only via Row Level Security — synthetic
          demo datasets are never displayed in the portal.
        </p>
      </SectionCard>

      {/* Weighted percentages */}
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
        <SectionCard title="1. Weighted Percentage Formula">
          <div className="flex items-start gap-3.5">
            <span
              className="mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border border-border bg-light-green/60 text-primary"
              aria-hidden="true"
            >
              <Calculator className="h-4 w-4" />
            </span>
            <div className="space-y-3 text-sm leading-relaxed text-foreground/80">
              <p>
                Pooled percentages across regions, organisms, antibiotics, or
                years are always calculated by summing valid numerators and
                denominators — never by taking an unweighted mean of row
                percentages:
              </p>
              <div className="rounded-lg border border-border bg-background/70 px-3.5 py-2.5 font-mono text-xs font-semibold text-forest">
                Weighted % = (Σ numeratorCount / Σ testedAstCount) × 100
              </div>
              <ul className="space-y-1.5 text-sm text-foreground/75">
                <li>
                  • <strong>Observations</strong> count aggregate surveillance
                  rows.
                </li>
                <li>
                  • <strong>ASTs</strong> sum valid susceptibility test
                  denominators.
                </li>
                <li>
                  • <strong>Unique Isolates</strong> remains{" "}
                  <span className="font-mono font-semibold text-forest">—</span>{" "}
                  unless deduplicated per isolate at the source.
                </li>
              </ul>
            </div>
          </div>
        </SectionCard>

        <SectionCard title="2. Small-Sample Warnings & Missing Values">
          <div className="flex items-start gap-3.5">
            <span
              className="mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border border-amber-300 bg-amber-50 text-amber-800"
              aria-hidden="true"
            >
              <AlertTriangle className="h-4 w-4" />
            </span>
            <div className="space-y-3 text-sm leading-relaxed text-foreground/80">
              <ul className="space-y-2">
                <li>
                  • <strong>Small-sample threshold (n &lt; 30):</strong> Rows
                  with valid denominators below <code>30</code> are preserved
                  for transparency and flagged explicitly with{" "}
                  <span className="rounded border border-amber-300 bg-amber-50 px-1.5 py-0.5 font-mono text-[11px] text-amber-900">
                    n&lt;30
                  </span>{" "}
                  badges and CSV/JSON flags.
                </li>
                <li>
                  • <strong>Null &amp; zero denominators:</strong> Missing,{" "}
                  <code>NULL</code>, zero, negative, or non-finite denominators
                  are never coerced to <code>0.0%</code>. Tables show{" "}
                  <span className="font-mono font-semibold text-forest">—</span>
                  , maps use the neutral <strong>No / Null data</strong> swatch,
                  and trend lines break cleanly across missing years.
                </li>
                <li>
                  • <strong>No silent interpolation:</strong> Multi-year periods
                  are stored as explicit start/end ranges and are not silently
                  collapsed into a single year.
                </li>
              </ul>
            </div>
          </div>
        </SectionCard>
      </div>

      {/* Measurement types */}
      <SectionCard
        title="3. Strictly Isolated Measurement Types (R / S / I / NS)"
        description="Enforced across SQL constraints (Migration 0005), data adapters, charts, maps, tables, and exports."
      >
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {MEASURE_TYPES.map((item) => (
            <div
              key={item.code}
              className="rounded-lg border border-border bg-background/50 p-4"
            >
              <span
                className={`inline-flex items-center rounded border px-2 py-0.5 font-mono text-xs font-semibold ${item.classes}`}
              >
                {item.code}
              </span>
              <h3 className="mt-2.5 text-sm font-semibold text-forest">
                {item.name}
              </h3>
              <p className="mt-1.5 text-xs leading-relaxed text-foreground/75">
                {item.rule}
              </p>
            </div>
          ))}
        </div>
        <div className="mt-3 flex items-start gap-2 text-xs leading-relaxed text-foreground/70">
          <Layers className="mt-0.5 h-3.5 w-3.5 shrink-0 text-primary" aria-hidden="true" />
          <p className="min-w-0 break-words">
            Cross-polarity pooling is programmatically blocked in{" "}
            <code className="break-all font-mono">computeWeightedSummary()</code> and{" "}
            <code className="break-all font-mono">obs_measure_polarity_isolation</code>.
          </p>
        </div>
      </SectionCard>

      {/* Data quality & provenance */}
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
        <SectionCard
          title="4. Data Quality & Publication Gate"
          description="Four-stage review lifecycle enforced before any row can appear publicly."
        >
          <div className="space-y-2.5">
            {QUALITY_STAGES.map((stage) => (
              <div
                key={stage.status}
                className="flex items-start gap-2.5 rounded-lg border border-border bg-background/50 p-3 text-xs"
              >
                <FileCheck2
                  className="mt-0.5 h-3.5 w-3.5 shrink-0 text-primary"
                  aria-hidden="true"
                />
                <div>
                  <span className="font-mono font-semibold text-forest">
                    {stage.status}
                  </span>
                  <p className="mt-0.5 leading-relaxed text-foreground/75">
                    {stage.meaning}
                  </p>
                </div>
              </div>
            ))}
          </div>
          <p className="mt-3 text-xs leading-relaxed text-foreground/70">
            Publication requires <code>data_quality_status = verified</code>,{" "}
            <code>publication_eligible = true</code>, non-null{" "}
            <code>reported_measure_type</code>, and an explicit published parent
            dataset (<code>obs_publication_gate</code>). Quarantined records
            (18 pilot + 2 Step 2A NARS-Net + 61 Step 2C/2D ICMR-AMRSN 2023 +
            9,289 legacy master CSV + 277 other unverified CSV rows) and 4
            patient-level <code>.dta</code> files remain strictly excluded
            outside public tables.
          </p>
        </SectionCard>

        <SectionCard
          title="5. Source Provenance & Export Integrity"
          description="Every observation and exported file carries traceable metadata."
        >
          <div className="flex items-start gap-3.5">
            <span
              className="mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border border-border bg-light-green/60 text-primary"
              aria-hidden="true"
            >
              <ShieldCheck className="h-4 w-4" />
            </span>
            <ul className="space-y-2 text-sm leading-relaxed text-foreground/75">
              {PROVENANCE_FIELDS.map((field) => (
                <li key={field}>• {field}</li>
              ))}
            </ul>
          </div>
          <div className="mt-4 flex items-center gap-2 rounded-lg border border-border bg-background/60 px-3 py-2.5 text-xs text-foreground/75">
            <GitBranch className="h-3.5 w-3.5 shrink-0 text-primary" aria-hidden="true" />
            <span>
              Citations generated inside AMR Sentinel use only verified or
              available metadata — never fabricated authors, journals, or DOIs.
            </span>
          </div>
        </SectionCard>
      </div>

      {/* Phase 4 Scientific Readiness: Available vs Missing Variables */}
      <SectionCard
        title="6. Dataset Fitness &amp; Variable Audit (Clinical vs. Environmental AMR)"
        description="Honest inventory of variables currently available in verified live tables versus missing variables needed for environmental AMR, ARG modeling, and sampling optimization."
      >
        <div className="overflow-x-auto">
          <table className="w-full min-w-[700px] text-left text-xs">
            <thead>
              <tr className="border-b border-border text-[11px] font-semibold uppercase tracking-[0.06em] text-foreground/60">
                <th className="pb-2.5 pr-4">Domain</th>
                <th className="pb-2.5 pr-4">Variable</th>
                <th className="pb-2.5 pr-4">Status</th>
                <th className="pb-2.5 pr-4">Source</th>
                <th className="pb-2.5">Research Impact</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border/70">
              {VARIABLE_AUDIT.map((row) => (
                <tr key={row.variable} className="align-top">
                  <td className="py-2.5 pr-4 font-medium text-forest whitespace-nowrap">
                    {row.domain}
                  </td>
                  <td className="py-2.5 pr-4 font-medium text-forest">
                    {row.variable}
                  </td>
                  <td className="py-2.5 pr-4 whitespace-nowrap">
                    <span
                      className={
                        row.status === "available"
                          ? "inline-flex rounded-full border border-primary/30 bg-light-green px-2 py-0.5 text-[11px] font-semibold text-forest"
                          : row.status === "partial"
                            ? "inline-flex rounded-full border border-amber-300 bg-amber-50 px-2 py-0.5 text-[11px] font-semibold text-amber-900"
                            : "inline-flex rounded-full border border-rose-200 bg-rose-50 px-2 py-0.5 text-[11px] font-semibold text-rose-900"
                      }
                    >
                      {row.status === "available"
                        ? "Available"
                        : row.status === "partial"
                          ? "Partial"
                          : "Missing"}
                    </span>
                  </td>
                  <td className="py-2.5 pr-4 font-mono text-[11px] text-foreground/75">
                    {row.source}
                  </td>
                  <td className="py-2.5 leading-relaxed text-foreground/75">
                    {row.note}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </SectionCard>

      {/* Potential Sources of Bias & Limitations */}
      <SectionCard
        title="7. Potential Sources of Bias &amp; Key Limitations"
        description="Structural threats to external validity, comparability, and causal interpretation."
      >
        <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
          {BIAS_AND_LIMITATIONS.map((bias) => (
            <div
              key={bias.id}
              className="rounded-lg border border-border bg-background/50 p-4 text-xs"
            >
              <div className="flex items-start justify-between gap-2">
                <h3 className="font-semibold text-forest">{bias.title}</h3>
                <span
                  className={
                    bias.severity === "High"
                      ? "shrink-0 rounded-full border border-rose-200 bg-rose-50 px-2 py-0.5 text-[10px] font-semibold text-rose-900"
                      : "shrink-0 rounded-full border border-amber-300 bg-amber-50 px-2 py-0.5 text-[10px] font-semibold text-amber-900"
                  }
                >
                  {bias.severity}
                </span>
              </div>
              <p className="mt-2 leading-relaxed text-foreground/75">
                <strong>Evidence:</strong> {bias.evidence}
              </p>
              <p className="mt-1.5 leading-relaxed text-foreground/75">
                <strong>Mitigation:</strong> {bias.mitigation}
              </p>
            </div>
          ))}
        </div>
      </SectionCard>

      {/* Suitable Evaluation Metrics */}
      <SectionCard
        title="8. Prespecified Evaluation Metrics (Not Yet Evaluated)"
        description="Metrics reserved for future completed, reproducible modeling, uncertainty, and sampling experiments."
      >
        <div className="overflow-x-auto">
          <table className="w-full min-w-[680px] text-left text-xs">
            <thead>
              <tr className="border-b border-border text-[11px] font-semibold uppercase tracking-[0.06em] text-foreground/60">
                <th className="pb-2.5 pr-4">Category</th>
                <th className="pb-2.5 pr-4">Metric</th>
                <th className="pb-2.5 pr-4">Prerequisite</th>
                <th className="pb-2.5">Status</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border/70">
              {SUITABLE_EVALUATION_METRICS.map((m) => (
                <tr key={m.id} className="align-top">
                  <td className="py-2.5 pr-4 font-semibold text-forest whitespace-nowrap">
                    {m.category}
                  </td>
                  <td className="py-2.5 pr-4 text-forest">{m.metric}</td>
                  <td className="py-2.5 pr-4 leading-relaxed text-foreground/75">
                    {m.prerequisite}
                  </td>
                  <td className="py-2.5 whitespace-nowrap">
                    <EvidenceTypeBadge type="not_evaluated" />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </SectionCard>

      {/* Reproducibility Requirements */}
      <SectionCard
        title="9. Reproducibility Requirements"
        description="Controls currently implemented versus prerequisites pending before manuscript submission."
      >
        <ul className="space-y-2.5 text-xs">
          {REPRODUCIBILITY_REQUIREMENTS.map((req) => (
            <li
              key={req.id}
              className="flex items-start gap-2.5 rounded-lg border border-border bg-background/50 p-3"
            >
              {req.currentState === "implemented" ? (
                <CheckCircle2
                  className="mt-0.5 h-4 w-4 shrink-0 text-primary"
                  aria-hidden="true"
                />
              ) : (
                <MinusCircle
                  className="mt-0.5 h-4 w-4 shrink-0 text-amber-700"
                  aria-hidden="true"
                />
              )}
              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <span className="font-semibold text-forest">
                    {req.requirement}
                  </span>
                  <span className="rounded-full border border-border bg-surface px-2 py-0.5 text-[10px] font-semibold uppercase tracking-[0.04em] text-foreground/75">
                    {req.currentState}
                  </span>
                </div>
                <p className="mt-1 leading-relaxed text-foreground/75">
                  {req.detail}
                </p>
              </div>
            </li>
          ))}
        </ul>
      </SectionCard>

      {/* Navigation links */}
      <div className="flex flex-wrap items-center gap-3 text-xs">
        <Link
          href="/explorer"
          className="inline-flex h-9 items-center rounded-lg border border-border bg-surface px-4 font-medium text-forest transition-colors hover:bg-light-green/50"
        >
          Open Explorer
        </Link>
        <Link
          href="/trends"
          className="inline-flex h-9 items-center rounded-lg border border-border bg-surface px-4 font-medium text-forest transition-colors hover:bg-light-green/50"
        >
          Open Trends
        </Link>
        <Link
          href="/map"
          className="inline-flex h-9 items-center rounded-lg border border-border bg-surface px-4 font-medium text-forest transition-colors hover:bg-light-green/50"
        >
          Open Map
        </Link>
      </div>
    </div>
  );
}
