import type { Metadata } from "next";
import { Compass, MapPinOff } from "lucide-react";
import { EvidenceTypeBadge } from "@/components/research/EvidenceTypeBadge";
import { NotEvaluatedPanel } from "@/components/research/NotEvaluatedPanel";
import { MetricCard } from "@/components/ui/MetricCard";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import { requireSession } from "@/lib/supabase/auth-server";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Sampling Strategy Evaluation",
  description:
    "Honest status for active, stratified, and budget-constrained AMR sampling strategy comparisons.",
};

export default async function SamplingPage() {
  await requireSession("/sampling");

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research Workspace · 06"
        badge="Not Yet Evaluated"
        title="Sampling Strategy Evaluation"
        description="Dedicated interface for comparing uniform, stratified, and uncertainty-guided sampling allocations alongside budget–performance frontiers."
        actions={<EvidenceTypeBadge type="not_evaluated" />}
      />

      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <MetricCard
          label="Sampling Strategies Tested"
          value="—"
          note="Not yet evaluated (0 simulation runs)"
          icon={<Compass className="h-4 w-4" />}
        />
        <MetricCard
          label="Linked Spatial Sites"
          value="—"
          note="RC1–RC21 codes are anonymized"
          icon={<MapPinOff className="h-4 w-4" />}
        />
        <MetricCard
          label="Unlinked Hospital Coords"
          value="14"
          note="Raw CSV only; NOT mapped to RC codes"
          icon={<Compass className="h-4 w-4" />}
        />
        <MetricCard
          label="Budget Frontier Runs"
          value="—"
          note="No cost model defined yet"
          icon={<Compass className="h-4 w-4" />}
        />
      </div>

      <NotEvaluatedPanel
        title="Sampling Allocation & Budget–Performance Comparison — Not Yet Evaluated"
        summary="No active learning, optimal experimental design, or budget-constrained sampling comparisons have been executed. Current published data use anonymized regional-centre labels (RC1–RC21) without linked environmental coordinates, travel/assay cost models, or underlying spatial sampling frames."
        prerequisites={[
          "Verified mapping between sampling sites and true coordinates (without violating institutional confidentiality or fabricating RC mappings).",
          "Defined environmental sampling frame (e.g., wastewater catchments, rivers, or hospital effluent sites) and per-site assay/logistics cost vector.",
          "Validated spatial-temporal surrogate model producing calibrated site-level posterior uncertainty.",
          "Fixed random seeds across multiple Monte Carlo repeats comparing uniform, stratified, and adaptive policies.",
        ]}
        plannedOutputs={[
          "Budget–performance frontier curves plotting posterior variance reduction vs. sampling cost K",
          "High-burden hotspot Recall@K with interquartile spread across repeated random seeds",
          "Sensitivity analysis under varying transport costs, lab capacity, and missing-data rates",
        ]}
      />

      <SectionCard
        title="Why Sampling Optimization Cannot Run on Current Inputs Alone"
        description="Honest constraint documentation to avoid misleading simulation claims."
      >
        <ul className="space-y-2 text-xs leading-relaxed text-foreground/80">
          <li>
            • <strong>Anonymized centre identifiers:</strong> Published ICMR-AMRSN
            2023 regional tables use <code>RC1–RC21</code> labels without
            published coordinates. The local <code>data/raw/hospital_locations.csv</code>{" "}
            file lists <code>14</code> institutional coordinates, which are kept
            unlinked rather than guessed.
          </li>
          <li>
            • <strong>Clinical vs. environmental frame:</strong> Hospital
            antibiogram counts do not specify catchment population, sewage flow,
            or environmental sampling accessibility required for environmental
            monitoring budgets.
          </li>
          <li>
            • <strong>Missing cost parameters:</strong> No verified per-sample
            PCR/WGS/culture cost table exists in the repository; fabricating
            arbitrary monetary weights would produce non-reproducible results.
          </li>
        </ul>
      </SectionCard>
    </div>
  );
}
