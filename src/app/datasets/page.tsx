import type { Metadata } from "next";
import Link from "next/link";
import { Database } from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";
import { FilterBar } from "@/components/ui/FilterBar";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";

export const metadata: Metadata = {
  title: "Dataset Library",
  description:
    "Catalog of validated antimicrobial resistance surveillance datasets with provenance, licensing, and version metadata.",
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
        badge="No Datasets Integrated"
        title="Dataset Library"
        description="Searchable catalog reserved for verified antimicrobial resistance surveillance datasets, including provenance records, license terms, and validation notes."
      />

      <FilterBar
        searchLabel="Search Datasets"
        searchPlaceholder="Search by title, source, or scope..."
        statusNote="Catalog empty — read-only preview"
        disabled
      >
        <div>
          <label
            htmlFor="datasets-source-type"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Source Type
          </label>
          <select
            id="datasets-source-type"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">All source types</option>
          </select>
        </div>
        <div>
          <label
            htmlFor="datasets-scope"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Geographic Scope
          </label>
          <select
            id="datasets-scope"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">All scopes</option>
          </select>
        </div>
        <div>
          <label
            htmlFor="datasets-status"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Validation Status
          </label>
          <select
            id="datasets-status"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">Any status</option>
          </select>
        </div>
      </FilterBar>

      <SectionCard
        title="Registered Datasets"
        description="Approved surveillance datasets will be listed here with full attribution and version metadata."
      >
        <EmptyState
          icon={<Database className="h-6 w-6" />}
          statusLabel="Catalog Empty"
          title="No datasets have been integrated yet"
          description="AMR Sentinel is currently at Phase 2 (UI shell). Database storage, ingestion pipelines, and dataset curation workflows are planned for subsequent approved phases. No placeholder datasets are listed."
          action={
            <Link
              href="/methodology"
              className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-sm font-medium text-forest transition-colors hover:bg-background"
            >
              View Provenance Standards
            </Link>
          }
        />
      </SectionCard>

      <SectionCard
        title="Planned Dataset Metadata Schema"
        description="Standardized fields intended to accompany every future catalog entry."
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
