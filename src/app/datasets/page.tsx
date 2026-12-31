import type { Metadata } from "next";
import { DatasetsWorkspace } from "@/components/datasets/DatasetsWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";

export const metadata: Metadata = {
  title: "Dataset Library (Demo Catalog)",
  description:
    "Searchable and filterable offline surveillance dataset catalog using clearly labelled synthetic demonstration fixtures.",
};

const PLANNED_METADATA_FIELDS = [
  {
    field: "Source Attribution",
    detail: "Issuing institution, repository name, and canonical reference URL.",
  },
  {
    field: "Version & Release Date",
    detail: "Dataset version identifier, publication date, and ingestion timestamp.",
  },
  {
    field: "Geographic & Taxonomic Scope",
    detail: "Countries/regions, organisms, antimicrobial agents, and year span covered.",
  },
  {
    field: "License & Terms of Use",
    detail: "Explicit reuse permissions and academic citation requirements.",
  },
  {
    field: "Validation Status",
    detail: "Schema conformance checks, missingness summary, and harmonization notes.",
  },
] as const;

export default function DatasetsPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research"
        badge="Synthetic Demo Catalog"
        title="Dataset Library"
        description="Search and filter dataset metadata, measure coverage, validation status, and provenance cards. Offline preview only — no live datasets are published."
      />

      <DatasetsWorkspace />

      <SectionCard
        title="Planned Dataset Metadata Schema"
        description="Standardized fields intended to accompany every future verified catalog entry."
      >
        <dl className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {PLANNED_METADATA_FIELDS.map((item) => (
            <div
              key={item.field}
              className="rounded-lg border border-border bg-background/60 p-4"
            >
              <dt className="text-sm font-semibold text-forest">{item.field}</dt>
              <dd className="mt-1.5 text-sm leading-relaxed text-foreground/75">
                {item.detail}
              </dd>
            </div>
          ))}
        </dl>
      </SectionCard>
    </div>
  );
}
