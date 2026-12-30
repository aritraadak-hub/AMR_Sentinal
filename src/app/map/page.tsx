import type { Metadata } from "next";
import Link from "next/link";
import { Globe, Layers } from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";
import { FilterBar } from "@/components/ui/FilterBar";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";

export const metadata: Metadata = {
  title: "Resistance Map",
  description:
    "Spatial visualization framework for verified global and regional antimicrobial resistance surveillance data.",
};

export default function MapPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Surveillance"
        badge="Data Not Connected"
        title="Resistance Map"
        description="Spatial exploration workspace prepared for country- and region-level antimicrobial resistance observations."
      />

      <FilterBar
        searchLabel="Country or Region"
        searchPlaceholder="Filter by country or region..."
        statusNote="Filters disabled until data is connected"
        disabled
      >
        <div>
          <label
            htmlFor="map-organism-filter"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Organism
          </label>
          <select
            id="map-organism-filter"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">All organisms</option>
          </select>
        </div>
        <div>
          <label
            htmlFor="map-antibiotic-filter"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Antibiotic Class
          </label>
          <select
            id="map-antibiotic-filter"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">All classes</option>
          </select>
        </div>
        <div>
          <label
            htmlFor="map-period-filter"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Surveillance Year
          </label>
          <select
            id="map-period-filter"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">Unavailable</option>
          </select>
        </div>
      </FilterBar>

      <SectionCard
        title="Spatial Surveillance Canvas"
        description="Interactive geographic layer container reserved for a future approved mapping library."
        action={
          <span className="inline-flex items-center gap-1.5 rounded-lg border border-border bg-background px-2.5 py-1 text-xs font-medium text-foreground/70">
            <Layers className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
            Map layer pending
          </span>
        }
      >
        <div className="flex min-h-[380px] items-center justify-center sm:min-h-[440px]">
          <EmptyState
            className="w-full"
            icon={<Globe className="h-6 w-6" />}
            statusLabel="Data Not Connected"
            title="Spatial surveillance map is not yet connected"
            description="No geographic dataset, database table, or mapping library has been connected. Once verified surveillance data is ingested in a future phase, country-level coverage and resistance indicators will render here with full provenance metadata."
            action={
              <Link
                href="/methodology"
                className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-sm font-medium text-forest transition-colors hover:bg-background"
              >
                Review Methodology
              </Link>
            }
          />
        </div>
      </SectionCard>
    </div>
  );
}
