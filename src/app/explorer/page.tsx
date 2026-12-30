import type { Metadata } from "next";
import Link from "next/link";
import { DataTable, type DataTableColumn } from "@/components/ui/DataTable";
import { FilterBar } from "@/components/ui/FilterBar";
import { PageHeader } from "@/components/ui/PageHeader";

export const metadata: Metadata = {
  title: "Resistance Explorer",
  description:
    "Structured observation table and filtering workspace for antimicrobial resistance surveillance records.",
};

const OBSERVATION_COLUMNS: DataTableColumn[] = [
  { key: "country", label: "Country / Region" },
  { key: "year", label: "Year", align: "right" },
  { key: "organism", label: "Organism" },
  { key: "antibiotic", label: "Antibiotic" },
  { key: "specimen", label: "Specimen Type" },
  { key: "resistance", label: "Resistant (%)", align: "right" },
  { key: "isolates", label: "Isolates (n)", align: "right" },
  { key: "source", label: "Dataset Source" },
];

export default function ExplorerPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Surveillance"
        badge="No Records Loaded"
        title="Resistance Explorer"
        description="Structured query interface for inspecting standardized organism–antibiotic surveillance observations alongside source attribution."
      />

      <FilterBar
        searchLabel="Search Observations"
        searchPlaceholder="Organism, antibiotic, or country..."
        statusNote="Read-only preview — no data connected"
        disabled
      >
        <div>
          <label
            htmlFor="explorer-organism"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Organism
          </label>
          <select
            id="explorer-organism"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">All organisms</option>
          </select>
        </div>
        <div>
          <label
            htmlFor="explorer-antibiotic"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Antibiotic
          </label>
          <select
            id="explorer-antibiotic"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">All antibiotics</option>
          </select>
        </div>
        <div>
          <label
            htmlFor="explorer-country"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Country / Region
          </label>
          <select
            id="explorer-country"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">All regions</option>
          </select>
        </div>
      </FilterBar>

      <section aria-labelledby="observations-table-heading" className="space-y-3">
        <div className="flex flex-col gap-1 sm:flex-row sm:items-center sm:justify-between">
          <h2
            id="observations-table-heading"
            className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
          >
            Observation Records
          </h2>
          <p className="text-xs text-foreground/65 tabular-nums">
            Showing — records
          </p>
        </div>

        <DataTable
          caption="Antimicrobial resistance observation records table"
          columns={OBSERVATION_COLUMNS}
          emptyTitle="No surveillance observations connected"
          emptyDescription="This table schema is prepared for standardized, verified surveillance records. No synthetic or mock rows are displayed."
          emptyAction={
            <Link
              href="/datasets"
              className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-sm font-medium text-forest transition-colors hover:bg-background"
            >
              View Dataset Library
            </Link>
          }
        />
      </section>
    </div>
  );
}
