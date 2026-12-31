import type { Metadata } from "next";
import { ExplorerWorkspace } from "@/components/explorer/ExplorerWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";

export const metadata: Metadata = {
  title: "Resistance Explorer (Demo Data)",
  description:
    "Searchable, sortable, and filterable offline surveillance observation table using clearly labelled synthetic demonstration data.",
};

export default function ExplorerPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Surveillance"
        badge="Synthetic Demo Data"
        title="Resistance Explorer"
        description="Search, sort, filter, and paginate standardized aggregate observations across isolated R, S, I, and NS measurement modes."
      />

      <ExplorerWorkspace />
    </div>
  );
}
