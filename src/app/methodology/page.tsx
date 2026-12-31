import type { Metadata } from "next";
import Link from "next/link";
import {
  AlertTriangle,
  Calculator,
  FileCheck2,
  GitBranch,
  Layers,
  ShieldCheck,
} from "lucide-react";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";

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
          Database migrations <strong>0001–0005</strong> are live in Supabase
          with <strong>164 verified 2023 pilot observations</strong> confirmed
          staged in a pending, unpublished state (<code>0</code> rows exposed in
          public views; <strong>641 additional PDF-verified rows</strong> —{" "}
          <code>90</code> NARS-Net <code>% R</code> and <code>551</code>{" "}
          ICMR-AMRSN 2023 <code>% S</code> — are prepared offline for controlled
          staging). Migrations <strong>0006</strong> (auth, roles, audit RPCs)
          and <strong>0007</strong> (<code>D1</code> reference/dataset publish
          RPCs) are drafted and pending at <strong>Gate G2</strong>. The{" "}
          <code>/dashboard</code>, <code>/explorer</code>, <code>/trends</code>,{" "}
          <code>/map</code>, <code>/datasets</code>, <code>/organisms</code>,
          and <code>/antibiotics</code> routes query Supabase read-only via RLS
          by default, displaying honest empty states when <code>0</code> rows are
          published while keeping <strong>Synthetic Demo</strong> mode strictly
          separated behind a manual toggle.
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
        <p className="mt-3 flex items-center gap-2 text-xs text-foreground/70">
          <Layers className="h-3.5 w-3.5 shrink-0 text-primary" aria-hidden="true" />
          Cross-polarity pooling is programmatically blocked in{" "}
          <code className="font-mono">computeWeightedSummary()</code> and{" "}
          <code className="font-mono">obs_measure_polarity_isolation</code>.
        </p>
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

      {/* Navigation links */}
      <div className="flex flex-wrap items-center gap-3 text-xs">
        <Link
          href="/explorer"
          className="inline-flex h-9 items-center rounded-lg border border-border bg-surface px-4 font-medium text-forest transition-colors hover:bg-light-green/50"
        >
          Open Explorer (Demo)
        </Link>
        <Link
          href="/trends"
          className="inline-flex h-9 items-center rounded-lg border border-border bg-surface px-4 font-medium text-forest transition-colors hover:bg-light-green/50"
        >
          Open Trends (Demo)
        </Link>
        <Link
          href="/map"
          className="inline-flex h-9 items-center rounded-lg border border-border bg-surface px-4 font-medium text-forest transition-colors hover:bg-light-green/50"
        >
          Open Map (Demo)
        </Link>
      </div>
    </div>
  );
}
