import type { Metadata } from "next";
import Link from "next/link";
import { TrendingUp } from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";
import { FilterBar } from "@/components/ui/FilterBar";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";

export const metadata: Metadata = {
  title: "Trend Analysis",
  description:
    "Comparative time-series workspace for evaluating longitudinal antimicrobial resistance patterns.",
};

export default function TrendsPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Surveillance"
        badge="Data Not Connected"
        title="Trend Analysis"
        description="Longitudinal analysis workspace prepared for comparing antimicrobial resistance trends across years, organisms, antibiotics, and geographic groups."
      />

      <FilterBar
        searchLabel="Primary Series"
        searchPlaceholder="Select organism or drug..."
        statusNote="Comparison controls inactive"
        disabled
      >
        <div>
          <label
            htmlFor="trends-comparator"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Comparison Group
          </label>
          <select
            id="trends-comparator"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">None selected</option>
          </select>
        </div>
        <div>
          <label
            htmlFor="trends-antibiotic"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Antibiotic Agent
          </label>
          <select
            id="trends-antibiotic"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">All agents</option>
          </select>
        </div>
        <div>
          <label
            htmlFor="trends-range"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Time Window
          </label>
          <select
            id="trends-range"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">Unavailable</option>
          </select>
        </div>
      </FilterBar>

      <SectionCard
        title="Longitudinal Comparison Chart"
        description="Reserved visualization container for multi-series resistance trajectories with uncertainty intervals and denominator notes."
      >
        <div className="flex min-h-[340px] items-center justify-center sm:min-h-[400px]">
          <EmptyState
            className="w-full"
            icon={<TrendingUp className="h-6 w-6" />}
            statusLabel="Awaiting Time-Series Data"
            title="Trend visualization container ready"
            description="No charting library or historical resistance dataset is connected in Phase 2. Placeholder graphs and synthetic trend lines are intentionally omitted."
            action={
              <Link
                href="/dashboard"
                className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-sm font-medium text-forest transition-colors hover:bg-background"
              >
                Return to Global Dashboard
              </Link>
            }
          />
        </div>
      </SectionCard>

      <div className="grid grid-cols-1 gap-6 md:grid-cols-2">
        <SectionCard
          title="Planned Statistical Context"
          description="Metadata elements to accompany future trend plots."
        >
          <ul className="space-y-2 text-sm leading-relaxed text-foreground/80">
            <li>• Isolate denominator counts alongside resistance percentages</li>
            <li>• Breakpoint standard version notes where applicable</li>
            <li>• Clear flags for missing surveillance years or sparse samples</li>
          </ul>
        </SectionCard>

        <SectionCard
          title="Planned Export Formats"
          description="Publication preparation capabilities reserved for later phases."
        >
          <ul className="space-y-2 text-sm leading-relaxed text-foreground/80">
            <li>• High-resolution vector and raster figure exports (SVG / PNG)</li>
            <li>• Accompanying underlying summary tables (CSV / JSON)</li>
            <li>• Generated provenance and citation metadata blocks</li>
          </ul>
        </SectionCard>
      </div>
    </div>
  );
}
