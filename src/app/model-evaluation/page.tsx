import type { Metadata } from "next";
import { EvidenceTypeBadge } from "@/components/research/EvidenceTypeBadge";
import { NotEvaluatedPanel } from "@/components/research/NotEvaluatedPanel";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import {
  SUITABLE_EVALUATION_METRICS,
  VERIFIED_EXPERIMENTS,
} from "@/lib/research/scientific-readiness";
import { requireSession } from "@/lib/supabase/auth-server";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Model Evaluation",
  description:
    "Reserved workspace for verified predictive model evaluation metrics, baseline comparisons, and spatial/temporal block cross-validation.",
};

export default async function ModelEvaluationPage() {
  await requireSession("/model-evaluation");

  const modelExperiments = VERIFIED_EXPERIMENTS.filter(
    (exp) => exp.category === "model_evaluation" && exp.status === "completed"
  );

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research Workspace · 04"
        badge={
          modelExperiments.length > 0
            ? `${modelExperiments.length} Verified Runs`
            : "Not Yet Evaluated"
        }
        title="Model Evaluation"
        description="Structured scientific interface for out-of-sample discrimination, baseline comparisons, and spatial/temporal block cross-validation. Model outputs are kept strictly separate from observed surveillance data."
        actions={<EvidenceTypeBadge type="model_output" />}
      />

      {modelExperiments.length === 0 ? (
        <NotEvaluatedPanel
          title="Predictive Model Evaluation — Not Yet Evaluated"
          summary="No machine learning, Bayesian hierarchical, or geostatistical AMR models have been trained or evaluated in this repository. All metrics remain unset until reproducible experiments with frozen train/validation splits and documented code commits are archived."
          prerequisites={[
            "Acquire continuous multi-year surveillance coverage (missing 2022 and 2024 ICMR-AMRSN reports block 1,619 rows).",
            "Link verified spatial covariates (unblinded centre coordinates, environmental matrix, AMU, or population density).",
            "Define leak-free evaluation splits (leave-one-centre-out spatial CV and forward-year temporal holdouts).",
            "Archive experiment metadata: experiment ID, dataset version checksum, random seed, git SHA, and serialized predictions.",
          ]}
          plannedOutputs={[
            "Baseline vs. candidate model table reporting AUROC, PR-AUC, weighted MAE/RMSE, and confidence intervals",
            "Per-organism and per-antibiotic stratified error breakdown keeping % R, % S, and % I separate",
            "Spatial and temporal generalization diagnostics highlighting extrapolation failures",
          ]}
        />
      ) : null}

      <SectionCard
        title="Prespecified Evaluation Metrics Protocol"
        description="Metrics appropriate for evaluating future environmental and institutional AMR models once prerequisite data exist. No metric values are fabricated."
      >
        <div className="overflow-x-auto">
          <table className="w-full min-w-[700px] text-left text-xs">
            <thead>
              <tr className="border-b border-border text-[11px] font-semibold uppercase tracking-[0.06em] text-foreground/60">
                <th className="pb-2.5 pr-4">Category</th>
                <th className="pb-2.5 pr-4">Metric</th>
                <th className="pb-2.5 pr-4">Definition</th>
                <th className="pb-2.5 pr-4">Prerequisite</th>
                <th className="pb-2.5">Result</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border/70">
              {SUITABLE_EVALUATION_METRICS.map((item) => (
                <tr key={item.id} className="align-top">
                  <td className="py-3 pr-4 font-semibold text-forest whitespace-nowrap">
                    {item.category}
                  </td>
                  <td className="py-3 pr-4 font-medium text-forest">
                    {item.metric}
                  </td>
                  <td className="py-3 pr-4 leading-relaxed text-foreground/75">
                    {item.formulaOrDefinition}
                  </td>
                  <td className="py-3 pr-4 leading-relaxed text-foreground/75">
                    {item.prerequisite}
                  </td>
                  <td className="py-3 whitespace-nowrap">
                    <EvidenceTypeBadge type="not_evaluated" />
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
