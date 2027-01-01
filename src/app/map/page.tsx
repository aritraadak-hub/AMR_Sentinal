import type { Metadata } from "next";
import { MapWorkspace } from "@/components/map/MapWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";
import { requireSession } from "@/lib/supabase/auth-server";
import { loadPublishedSurveillance } from "@/lib/surveillance/published-loader";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Resistance Map",
  description:
    "Regional AMR surveillance overview reading verified published observations from Supabase via RLS with colour legend.",
};

export default async function MapPage() {
  await requireSession("/map");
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
        title="Resistance Map"
        description="Filter regional aggregates across isolated R, S, I, and NS modes with an explicit colour legend and honest empty state when verified data is unavailable."
      />

      <MapWorkspace liveData={liveData} />
    </div>
  );
}
