import type { Metadata } from "next";
import Link from "next/link";
import { ArrowRight, CheckCircle2, FileText } from "lucide-react";
import { EvidenceTypeBadge } from "@/components/research/EvidenceTypeBadge";
import { ReportManifestDownload } from "@/components/research/ReportManifestDownload";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import { VERIFIED_EXPERIMENTS } from "@/lib/research/scientific-readiness";
import { requireSession } from "@/lib/supabase/auth-server";
import {
  loadPortalOverviewSummary,
  loadPublishedDatasetsStatus,
} from "@/lib/surveillance/published-loader";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Research Reports",
  description:
    "Reproducible research reports recording dataset versions, experiment IDs, methodology, verified evaluation results, limitations, and JSON manifests.",
};

export default async function ReportsPage() {
  await requireSession("/reports");

  const [overview, datasetStatus] = await Promise.all([
    loadPortalOverviewSummary(),
    loadPublishedDatasetsStatus(),
  ]);

  const datasetVersions = datasetStatus.datasets.map((ds) => ({
    slug: ds.slug,
    version: ds.version,
    record_count: ds.record_count,
    checksum_sha256: ds.checksum_sha256,
    coverage_start_year: ds.coverage_start_year,
    coverage_end_year: ds.coverage_end_year,
    validation_status: ds.validation_status,
  }));

  const baselineManifest = {
    report_id: "AMR-RPT-DATA-2027-01",
    experiment_id: "BASELINE-OBSERVATIONAL-SNAPSHOT (non-modeling)",
    evidence_layer: "observed_data",
    generated_at_iso: new Date().toISOString(),
    data_source_policy: "Verified Supabase RLS published observations only (zero synthetic demo data)",
    observation_summary: {
      total_published_rows: overview.observationCount,
      resistant_rows: overview.resistantCount,
      susceptible_rows: overview.susceptibleCount,
      intermediate_rows: overview.intermediateCount,
      non_susceptible_rows: overview.nonSusceptibleCount,
      datasets_count: overview.datasetCount,
      primary_sources_count: overview.sourceCount,
      organisms_count: overview.organismCount,
      antibiotics_count: overview.antibioticCount,
      countries_count: overview.countryCount,
      year_span:
        overview.yearMin !== null && overview.yearMax !== null
          ? `${overview.yearMin}-${overview.yearMax}`
          : null,
    },
    dataset_versions: datasetVersions,
    methodology: {
      percentage_formula: "sum(numerator) / sum(tested_ast_count) * 100",
      polarity_isolation: "Strict R / S / I / NS separation; 100 - %S is never derived.",
      missing_denominators: "Preserved as null; never converted to 0%.",
      small_sample_threshold: "n < 30 flagged visually and in exports.",
    },
    evaluation_results: {
      arg_profiling: "Not yet evaluated",
      model_evaluation: "Not yet evaluated",
      uncertainty_calibration: "Not yet evaluated",
      sampling_strategy_evaluation: "Not yet evaluated",
    },
    limitations: [
      "Clinical/institutional surveillance data only; not environmental wastewater/soil/river sampling.",
      "Anonymized RC1-RC21 labels are not linked to raw hospital_locations.csv coordinates.",
      "2022 and 2024 ICMR-AMRSN PDFs are missing locally (1,619 blocked candidate rows).",
      "81 quarantined aggregate rows, 9,289 legacy CSV rows, 277 unverified CSV rows, and 4 patient-level .dta files remain excluded.",
    ],
    reproducibility: {
      database_migrations_live: "0001-0008",
      random_seed: null,
      code_note: "Refer to active Git commit SHA in repository history.",
    },
  };

  const pendingReportSlots = [
    {
      reportId: "AMR-RPT-ARG-PENDING",
      title: "PRJEB107017 ARG Profiling & Resistance Class Report",
      experimentId: "Not assigned",
      datasetVersion: "PRJEB107017 (26 raw assemblies; FASTA pending)",
      href: "/arg-analysis",
    },
    {
      reportId: "AMR-RPT-MOD-PENDING",
      title: "Predictive Model Evaluation & Block-CV Benchmark",
      experimentId: "Not assigned",
      datasetVersion: "Pending linked covariates & 2022/2024 reports",
      href: "/model-evaluation",
    },
    {
      reportId: "AMR-RPT-UNC-PENDING",
      title: "Calibration, ECE, Brier & Interval Coverage Report",
      experimentId: "Not assigned",
      datasetVersion: "Pending completed model run",
      href: "/uncertainty",
    },
    {
      reportId: "AMR-RPT-SMP-PENDING",
      title: "Sampling Strategy & Budget–Performance Comparison",
      experimentId: "Not assigned",
      datasetVersion: "Pending site mapping & sampling cost frame",
      href: "/sampling",
    },
  ] as const;

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research Workspace · 08"
        badge="1 Verified Report · 4 Pending"
        title="Research Reports"
        description="Reproducible report archive linking dataset versions, checksums, experiment identifiers, methodology, evaluation results, and explicit limitations."
      />

      {/* Verified Live Baseline Report */}
      <SectionCard
        title="AMR-RPT-DATA-2027-01 — Published Surveillance Baseline & Provenance"
        description="Automatically populated from live verified Supabase RLS tables. Contains zero fabricated model outputs or experimental claims."
        action={
          <div className="flex flex-wrap items-center gap-2">
            <EvidenceTypeBadge type="observed" />
            <ReportManifestDownload
              filename="amr-sentinel-baseline-report-manifest.json"
              manifest={baselineManifest}
            />
          </div>
        }
      >
        <dl className="grid grid-cols-1 gap-4 text-xs sm:grid-cols-2 lg:grid-cols-4">
          <div className="rounded-lg border border-border bg-background/60 p-3.5">
            <dt className="font-semibold uppercase tracking-[0.06em] text-foreground/60">
              Report / Experiment ID
            </dt>
            <dd className="mt-1 font-mono font-semibold text-forest">
              AMR-RPT-DATA-2027-01
            </dd>
            <dd className="mt-0.5 text-foreground/65">Observational baseline</dd>
          </div>
          <div className="rounded-lg border border-border bg-background/60 p-3.5">
            <dt className="font-semibold uppercase tracking-[0.06em] text-foreground/60">
              Dataset Version Scope
            </dt>
            <dd className="mt-1 font-semibold text-forest">
              {datasetStatus.datasets.length} published datasets
            </dd>
            <dd className="mt-0.5 text-foreground/65">
              {overview.yearMin ?? "—"}–{overview.yearMax ?? "—"} · India
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/60 p-3.5">
            <dt className="font-semibold uppercase tracking-[0.06em] text-foreground/60">
              Live Observation Counts
            </dt>
            <dd className="mt-1 font-mono font-semibold text-forest tabular-nums">
              {overview.observationCount?.toLocaleString("en-US") ?? "—"} total
            </dd>
            <dd className="mt-0.5 font-mono text-foreground/70 tabular-nums">
              R:{overview.resistantCount ?? "—"} · S:
              {overview.susceptibleCount ?? "—"} · I:
              {overview.intermediateCount ?? "—"} · NS:
              {overview.nonSusceptibleCount ?? "—"}
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/60 p-3.5">
            <dt className="font-semibold uppercase tracking-[0.06em] text-foreground/60">
              Modeling Status
            </dt>
            <dd className="mt-1 font-semibold text-foreground/80">
              Not yet evaluated
            </dd>
            <dd className="mt-0.5 text-foreground/65">
              {VERIFIED_EXPERIMENTS.length} verified runs archived
            </dd>
          </div>
        </dl>

        <div className="mt-4 grid grid-cols-1 gap-4 md:grid-cols-2">
          <div className="rounded-lg border border-border bg-background/50 p-4 text-xs">
            <h3 className="flex items-center gap-1.5 font-semibold text-forest">
              <CheckCircle2 className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Methodology &amp; Reproducibility
            </h3>
            <ul className="mt-2 space-y-1.5 leading-relaxed text-foreground/75">
              <li>
                • Weighted formula: <code>sum(numerator) / sum(tested) × 100</code>.
              </li>
              <li>
                • Strict R/S/I/NS polarity isolation enforced in PostgreSQL &amp;
                UI adapters.
              </li>
              <li>
                • Dataset SHA-256 checksums embedded in downloadable JSON manifest.
              </li>
              <li>
                • Live schema version: Migrations <code>0001–0008</code> with RLS.
              </li>
            </ul>
          </div>
          <div className="rounded-lg border border-border bg-background/50 p-4 text-xs">
            <h3 className="flex items-center gap-1.5 font-semibold text-forest">
              <FileText className="h-3.5 w-3.5 text-amber-700" aria-hidden="true" />
              Key Limitations Recorded
            </h3>
            <ul className="mt-2 space-y-1.5 leading-relaxed text-foreground/75">
              <li>
                • Clinical/institutional data only (no environmental matrices).
              </li>
              <li>
                • 2022 &amp; 2024 ICMR-AMRSN PDFs missing locally (1,619 blocked
                rows).
              </li>
              <li>
                • <code>RC1–RC21</code> anonymized codes are unlinked to raw hospital
                coordinates.
              </li>
              <li>
                • Zero patient-level data; 81 quarantined aggregate rows excluded.
              </li>
            </ul>
          </div>
        </div>
      </SectionCard>

      {/* Pending Experiment Reports */}
      <SectionCard
        title="Pending Experimental Reports"
        description="Slots reserved for completed, reproducible experiments. No placeholder scores or synthetic tables are shown."
      >
        <div className="overflow-x-auto">
          <table className="w-full min-w-[680px] text-left text-xs">
            <thead>
              <tr className="border-b border-border text-[11px] font-semibold uppercase tracking-[0.06em] text-foreground/60">
                <th className="pb-2.5 pr-4">Report ID</th>
                <th className="pb-2.5 pr-4">Title</th>
                <th className="pb-2.5 pr-4">Experiment ID</th>
                <th className="pb-2.5 pr-4">Dataset Prerequisite</th>
                <th className="pb-2.5 pr-4">Status</th>
                <th className="pb-2.5">Module</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border/70">
              {pendingReportSlots.map((slot) => (
                <tr key={slot.reportId} className="align-top">
                  <td className="py-3 pr-4 font-mono text-forest whitespace-nowrap">
                    {slot.reportId}
                  </td>
                  <td className="py-3 pr-4 font-medium text-forest">
                    {slot.title}
                  </td>
                  <td className="py-3 pr-4 text-foreground/65">
                    {slot.experimentId}
                  </td>
                  <td className="py-3 pr-4 text-foreground/75">
                    {slot.datasetVersion}
                  </td>
                  <td className="py-3 pr-4 whitespace-nowrap">
                    <EvidenceTypeBadge type="not_evaluated" />
                  </td>
                  <td className="py-3 whitespace-nowrap">
                    <Link
                      href={slot.href}
                      className="inline-flex items-center gap-1 font-medium text-primary hover:text-forest"
                    >
                      Open
                      <ArrowRight className="h-3 w-3" aria-hidden="true" />
                    </Link>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </SectionCard>
    </div>
  );
}
