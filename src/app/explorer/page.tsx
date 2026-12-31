import type { Metadata } from "next";
import { ExplorerWorkspace } from "@/components/explorer/ExplorerWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";
import { loadPublishedSurveillance } from "@/lib/surveillance/published-loader";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Resistance Explorer",
  description:
    "Searchable, sortable, and filterable observation table reading verified published records via RLS, with an isolated synthetic demo mode.",
};

export default async function ExplorerPage() {
  const liveData = await loadPublishedSurveillance();

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Surveillance"
        badge={
          liveData.status === "ready"
            ? "Verified Published Data"
            : "Verified Empty · Demo Available"
        }
        title="Resistance Explorer"
        description="Search, sort, filter, and paginate standardized aggregate observations across isolated R, S, I, and NS measurement modes with source provenance."
      />

      <ExplorerWorkspace liveData={liveData} />
    </div>
  );
}
