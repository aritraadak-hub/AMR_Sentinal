import type { Metadata } from "next";
import { TrendsWorkspace } from "@/components/trends/TrendsWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";

export const metadata: Metadata = {
  title: "Trend Analysis (Demo Data)",
  description:
    "Offline longitudinal comparison of synthetic organism and antibiotic surveillance trajectories with isolated R, S, I, and NS modes.",
};

export default function TrendsPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Surveillance"
        badge="Synthetic Demo Data"
        title="Trend Analysis"
        description="Compare longitudinal trajectories across organisms or antibiotics using weighted percentages, missing-year gaps, and strictly isolated measurement modes."
      />

      <TrendsWorkspace />
    </div>
  );
}
