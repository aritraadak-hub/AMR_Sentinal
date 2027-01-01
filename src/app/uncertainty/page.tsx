import type { Metadata } from "next";
import { AlertTriangle, CheckCircle2, HelpCircle, Scale } from "lucide-react";
import { EvidenceTypeBadge } from "@/components/research/EvidenceTypeBadge";
import { NotEvaluatedPanel } from "@/components/research/NotEvaluatedPanel";
import { MetricCard } from "@/components/ui/MetricCard";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import { requireSession } from "@/lib/supabase/auth-server";
import { loadPublishedSurveillance } from "@/lib/surveillance/published-loader";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Uncertainty Analysis",
  description:
    "Separates verified observational uncertainty indicators (small-sample n<30 and suppressed PDF cells) from uncomputed model calibration results.",
};

export default async function UncertaintyPage() {
  await requireSession("/uncertainty");
  const liveData = await loadPublishedSurveillance();
  const rows = liveData.observations;

  const totalRows = rows.length;
  const smallSampleRows = rows.filter((r) => r.isSmallSample).length;
  const suppressedPctRows = rows.filter(
    (r) => r.reportedPct === null && r.astCount !== null && r.astCount > 0
  ).length;
  const zeroOrNullDenomRows = rows.filter(
    (r) => r.astCount === null || r.astCount <= 0
  ).length;

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research Workspace · 05"
        badge="Observational Live · Model Calibration Pending"
        title="Uncertainty Analysis"
        description="Distinguishes directly observed denominator/sample-size uncertainty in the published surveillance dataset from model calibration and predictive interval evaluation (not yet evaluated)."
      />

      <SectionCard
        title="Layer A — Observational Data Uncertainty (Live Supabase RLS)"
        description="Directly measured from the currently published aggregate surveillance rows. These indicators reflect sampling precision and reporting suppression — not statistical model error."
        action={<EvidenceTypeBadge type="observed" />}
      >
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          <MetricCard
            label="Published Rows Checked"
            value={
              liveData.status === "ready"
                ? totalRows.toLocaleString("en-US")
                : "—"
            }
            note="Live aggregate observations via RLS"
            icon={<CheckCircle2 className="h-4 w-4" />}
          />
          <MetricCard
            label="Small-Sample (n < 30)"
            value={
              liveData.status === "ready"
                ? smallSampleRows.toLocaleString("en-US")
                : "—"
            }
            note="Retained with explicit n<30 caution flag"
            icon={<AlertTriangle className="h-4 w-4" />}
          />
          <MetricCard
            label="Suppressed PDF %"
            value={
              liveData.status === "ready"
                ? suppressedPctRows.toLocaleString("en-US")
                : "—"
            }
            note="Reported % blank in PDF; valid n/N retained"
            icon={<HelpCircle className="h-4 w-4" />}
          />
          <MetricCard
            label="Null / Zero Denominator"
            value={
              liveData.status === "ready"
                ? zeroOrNullDenomRows.toLocaleString("en-US")
                : "—"
            }
            note="Never converted to 0.0% in summaries"
            icon={<Scale className="h-4 w-4" />}
          />
        </div>
        <p className="mt-4 rounded-lg border border-border bg-background/70 px-3.5 py-2.5 text-xs leading-relaxed text-foreground/75">
          <strong>Scientific note:</strong> Wide binomial uncertainty occurs
          whenever denominator <code>N &lt; 30</code> (for example, `0/1` or
          `0/2` Tigecycline observations in regional centres). Unlinked
          isolate-level deduplication and laboratory assay variance are not
          available in the published institutional PDFs.
        </p>
      </SectionCard>

      <NotEvaluatedPanel
        title="Layer B — Model Calibration & Predictive Uncertainty — Not Yet Evaluated"
        summary="No probabilistic predictive models, reliability diagrams, Expected Calibration Error (ECE), Brier scores, or Bayesian/conformal prediction intervals have been generated or verified yet."
        prerequisites={[
          "Completed out-of-sample probabilistic predictions from a registered model evaluation run.",
          "Prespecified calibration binning protocol and nominal interval coverage targets (e.g., 90% and 95% PICP).",
          "Separated evaluation across R, S, and I polarities so uncertainty never pools opposite measurement types.",
        ]}
        plannedOutputs={[
          "Reliability curves comparing mean predicted probability against empirical held-out frequency",
          "Brier score, ECE, and negative log-likelihood reported with bootstrap confidence bounds",
          "Epistemic vs. aleatoric variance decomposition across under-sampled regions and years",
        ]}
      />
    </div>
  );
}
