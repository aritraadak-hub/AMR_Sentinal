import type { Metadata } from "next";
import { ResearchWorkspace } from "@/components/research/ResearchWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";
import { requireSession } from "@/lib/supabase/auth-server";
import { loadPublishedDataSourcesStatus } from "@/lib/surveillance/published-loader";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Research Library",
  description:
    "Verified primary surveillance sources and copyable APA, BibTeX, and plain-text citations retrieved read-only via Supabase RLS.",
};

export default async function ResearchPage() {
  await requireSession("/research");
  const liveSources = await loadPublishedDataSourcesStatus();

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research"
        badge={
          liveSources.status === "ready"
            ? `${liveSources.sources.length} Verified Source${liveSources.sources.length === 1 ? "" : "s"}`
            : liveSources.status === "unavailable"
              ? "Unavailable"
              : "0 Published"
        }
        title="Research Library"
        description="Primary surveillance sources, linked published reports, and honest APA, BibTeX, and plain-text citations built strictly from verified metadata."
      />

      <ResearchWorkspace liveSources={liveSources} />
    </div>
  );
}
