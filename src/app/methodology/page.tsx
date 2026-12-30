import type { Metadata } from "next";
import { CheckCircle2, FileCheck2, GitBranch, ShieldCheck } from "lucide-react";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";

export const metadata: Metadata = {
  title: "Methodology",
  description:
    "Planned data provenance, harmonization, quality assurance, and reproducibility framework for AMR Sentinel.",
};

const METHODOLOGY_PILLARS = [
  {
    title: "1. Source Provenance & Attribution",
    icon: ShieldCheck,
    summary:
      "Every dataset intended for ingestion must originate from an identifiable, citable, or formally submitted research source.",
    points: [
      "Preserve original repository identifiers, release versions, and access dates.",
      "Record explicit licensing terms and academic citation instructions alongside each dataset.",
      "Maintain an immutable reference to raw imported snapshots before harmonization.",
    ],
  },
  {
    title: "2. Schema Validation & Harmonization",
    icon: CheckCircle2,
    summary:
      "Planned ingestion workflows will validate records against structured surveillance schemas before exposing them to analytical views.",
    points: [
      "Standardize organism, antimicrobial agent, specimen, and geographic identifiers.",
      "Retain original source terminology alongside mapped canonical labels for auditability.",
      "Distinguish explicitly between missing/unavailable measurements and true zero values.",
    ],
  },
  {
    title: "3. Reproducibility & Version Control",
    icon: GitBranch,
    summary:
      "Analytical outputs and exported tables are planned to remain traceable to specific dataset versions and transformation rules.",
    points: [
      "Document aggregation logic, inclusion/exclusion rules, and denominator definitions.",
      "Attach dataset version identifiers and timestamps to future exported tables and figures.",
      "Track schema and ingestion pipeline revisions through versioned migrations.",
    ],
  },
  {
    title: "4. Transparent Uncertainty & Reporting",
    icon: FileCheck2,
    summary:
      "Visualizations will communicate data coverage, sample size context, and methodological caveats rather than obscuring limitations.",
    points: [
      "Avoid fabricated values, synthetic interpolations, or unflagged imputations.",
      "Display isolate counts and coverage gaps alongside summary resistance metrics.",
      "Note breakpoint standard changes or surveillance scope differences where documented.",
    ],
  },
] as const;

export default function MethodologyPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Information"
        badge="Framework — Planned"
        title="Methodology"
        description="Planned data governance, provenance, and reproducibility principles for AMR Sentinel. Backend pipelines and external dataset integrations described here have not yet been implemented."
      />

      <SectionCard
        title="Implementation Status Notice"
        description="Clear distinction between architectural intent and current functionality."
      >
        <p className="text-sm leading-relaxed text-foreground/80">
          AMR Sentinel is currently in <strong>Phase 2</strong> (UI/UX design
          system and application shell). Database schemas, validation scripts,
          authentication controls, automated ingestion pipelines, and analytical
          engines are scheduled for subsequent approved phases. No external
          surveillance source is currently integrated.
        </p>
      </SectionCard>

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
        {METHODOLOGY_PILLARS.map((pillar) => {
          const Icon = pillar.icon;
          return (
            <SectionCard key={pillar.title} title={pillar.title}>
              <div className="flex items-start gap-3.5">
                <span
                  className="mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border border-border bg-light-green/60 text-primary"
                  aria-hidden="true"
                >
                  <Icon className="h-4 w-4" />
                </span>
                <div className="space-y-3">
                  <p className="text-sm leading-relaxed text-foreground/80">
                    {pillar.summary}
                  </p>
                  <ul className="space-y-1.5 text-sm leading-relaxed text-foreground/75">
                    {pillar.points.map((point) => (
                      <li key={point}>• {point}</li>
                    ))}
                  </ul>
                </div>
              </div>
            </SectionCard>
          );
        })}
      </div>
    </div>
  );
}
