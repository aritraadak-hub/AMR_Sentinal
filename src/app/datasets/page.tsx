import type { Metadata } from "next";
import { CheckCircle2, Database } from "lucide-react";
import { DatasetsWorkspace } from "@/components/datasets/DatasetsWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import { loadPublishedDatasetsStatus } from "@/lib/surveillance/published-loader";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Dataset Library",
  description:
    "Published dataset status check (read-only RLS) alongside the searchable offline synthetic dataset catalog preview.",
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

export default async function DatasetsPage() {
  const liveCatalog = await loadPublishedDatasetsStatus();

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research"
        badge={
          liveCatalog.status === "ready"
            ? `${liveCatalog.datasets.length} Published Dataset${liveCatalog.datasets.length === 1 ? "" : "s"}`
            : "0 Published · Demo Catalog"
        }
        title="Dataset Library"
        description="Read-only status of published datasets in Supabase (via RLS) alongside the offline synthetic catalog preview."
      />

      <SectionCard
        title="Verified Published Datasets (Live RLS Check)"
        description="Only explicitly approved and published datasets appear here; draft and pending datasets stay private."
      >
        <div className="flex items-start gap-2.5 rounded-lg border border-border bg-background/60 p-3.5 text-xs leading-relaxed text-foreground/85">
          {liveCatalog.status === "ready" ? (
            <CheckCircle2
              className="mt-0.5 h-4 w-4 shrink-0 text-primary"
              aria-hidden="true"
            />
          ) : (
            <Database
              className="mt-0.5 h-4 w-4 shrink-0 text-primary"
              aria-hidden="true"
            />
          )}
          <div className="space-y-2">
            <p className="font-medium text-forest">{liveCatalog.message}</p>
            {liveCatalog.datasets.length > 0 ? (
              <ul className="space-y-1.5">
                {liveCatalog.datasets.map((ds) => (
                  <li
                    key={ds.id}
                    className="flex flex-wrap items-center gap-x-2 gap-y-0.5 rounded border border-border bg-surface px-3 py-2 text-xs"
                  >
                    <span className="font-semibold text-forest">{ds.title}</span>
                    <span className="font-mono text-[11px] text-foreground/65">
                      v{ds.version}
                    </span>
                    {ds.coverage_start_year && ds.coverage_end_year ? (
                      <span className="text-foreground/70 tabular-nums">
                        {ds.coverage_start_year}–{ds.coverage_end_year}
                      </span>
                    ) : null}
                    {ds.record_count !== null ? (
                      <span className="text-foreground/70 tabular-nums">
                        {ds.record_count.toLocaleString()} records
                      </span>
                    ) : null}
                  </li>
                ))}
              </ul>
            ) : null}
          </div>
        </div>
      </SectionCard>

      <DatasetsWorkspace
        liveStatus={liveCatalog.status}
        livePublishedCount={liveCatalog.datasets.length}
      />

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
