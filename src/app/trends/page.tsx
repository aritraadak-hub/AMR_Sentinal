import type { Metadata } from "next";
import { TrendsWorkspace } from "@/components/trends/TrendsWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";
import { requireSession } from "@/lib/supabase/auth-server";
import { loadPublishedSurveillance } from "@/lib/surveillance/published-loader";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Trend Analysis",
  description:
    "Longitudinal comparison of verified published organism and antibiotic trajectories from Supabase via RLS.",
};

export default async function TrendsPage() {
  await requireSession("/trends");
  const liveData = await loadPublishedSurveillance();

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Surveillance"
        badge={
          liveData.status === "ready"
            ? "Verified Published Data"
            : "Verified Empty"
        }
        title="Trend Analysis"
        description="Compare longitudinal trajectories across organisms or antibiotics using weighted percentages, missing-year gaps, and strictly isolated measurement modes."
      />

      <TrendsWorkspace liveData={liveData} />
    </div>
  );
}
