import type { Metadata } from "next";
import { RoleBadge } from "@/components/auth/RoleBadge";
import { ReviewWorkspace } from "@/components/review/ReviewWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";

export const metadata: Metadata = {
  title: "Curator Review Workspace (UI Preview)",
  description:
    "Presentation-only curator review workspace layout with mock preview observations, provenance drawer, and audit timeline empty state.",
};

export default function ReviewPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Curation"
        badge="Mock Preview — Unpublished"
        title="Curator Review Workspace"
        description="Inspect staged surveillance observations, verify original PDF provenance and measure polarity, and prepare audit-logged quality decisions before publication."
        actions={
          <div className="flex items-center gap-2 rounded-lg border border-border bg-surface px-3 py-1.5 text-xs text-foreground/75">
            <span>Role Preview:</span>
            <RoleBadge role="curator" />
          </div>
        }
      />

      <ReviewWorkspace />
    </div>
  );
}
