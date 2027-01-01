import type { Metadata } from "next";
import { DatasetsWorkspace } from "@/components/datasets/DatasetsWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";
import { requireSession } from "@/lib/supabase/auth-server";
import { loadPublishedDatasetsStatus } from "@/lib/surveillance/published-loader";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Dataset Library",
  description:
    "Verified published AMR surveillance datasets retrieved read-only via Supabase Row Level Security.",
};

export default async function DatasetsPage() {
  await requireSession("/datasets");
  const liveCatalog = await loadPublishedDatasetsStatus();

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research"
        badge={
          liveCatalog.status === "ready"
            ? `${liveCatalog.datasets.length} Published Dataset${liveCatalog.datasets.length === 1 ? "" : "s"}`
            : liveCatalog.status === "unavailable"
              ? "Unavailable"
              : "0 Published"
        }
        title="Dataset Library"
        description="Search verified, publication-approved AMR surveillance datasets with source provenance, versions, coverage spans, and SHA-256 checksums."
      />

      <DatasetsWorkspace liveCatalog={liveCatalog} />
    </div>
  );
}
