"use client";

import { RotateCcw, SlidersHorizontal } from "lucide-react";
import { MeasurementModeSelector } from "@/components/dashboard/MeasurementModeSelector";
import {
  DEMO_ANTIBIOTICS,
  DEMO_ORGANISMS,
  DEMO_REGIONS,
  DEMO_YEARS,
  MEASURE_MODE_META,
  type DashboardFilters,
  type MeasureType,
} from "@/lib/mock/dashboard-demo";
import { cn } from "@/lib/cn";

export type DashboardPreviewMode = "demo" | "loading" | "empty" | "error";

interface DashboardFilterBarProps {
  filters: DashboardFilters;
  onChange: (next: DashboardFilters) => void;
  onMeasureTypeChange: (next: MeasureType) => void;
  modeCounts: Record<MeasureType, number>;
  onReset: () => void;
  previewMode: DashboardPreviewMode;
  onPreviewModeChange: (mode: DashboardPreviewMode) => void;
  matchCount: number;
  modeTotalCount: number;
}

const PREVIEW_MODES: Array<{ id: DashboardPreviewMode; label: string }> = [
  { id: "demo", label: "Demo Data" },
  { id: "loading", label: "Loading" },
  { id: "empty", label: "Empty" },
  { id: "error", label: "Error" },
];

export function DashboardFilterBar({
  filters,
  onChange,
  onMeasureTypeChange,
  modeCounts,
  onReset,
  previewMode,
  onPreviewModeChange,
  matchCount,
  modeTotalCount,
}: DashboardFilterBarProps) {
  const minYear = DEMO_YEARS[0];
  const maxYear = DEMO_YEARS[4];
  const hasActiveFilters = Boolean(
    filters.region ||
      filters.organism ||
      filters.antibiotic ||
      filters.yearStart !== minYear ||
      filters.yearEnd !== maxYear
  );
  const modeMeta = MEASURE_MODE_META[filters.measureType];

  return (
    <section
      aria-label="Dashboard filters and measurement mode"
      className="space-y-4 rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
    >
      <MeasurementModeSelector
        value={filters.measureType}
        onChange={onMeasureTypeChange}
        counts={modeCounts}
      />

      <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-5">
        <div>
          <label
            htmlFor="dash-region"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Geography (Demo)
          </label>
          <select
            id="dash-region"
            value={filters.region}
            onChange={(event) =>
              onChange({ ...filters, region: event.target.value })
            }
            className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
          >
            <option value="">All regions</option>
            {DEMO_REGIONS.map((region) => (
              <option key={region} value={region}>
                {region}
              </option>
            ))}
          </select>
        </div>

        <div>
          <label
            htmlFor="dash-year-start"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            From Year
          </label>
          <select
            id="dash-year-start"
            value={filters.yearStart}
            onChange={(event) => {
              const nextStart = Number(event.target.value);
              onChange({
                ...filters,
                yearStart: nextStart,
                yearEnd: Math.max(nextStart, filters.yearEnd),
              });
            }}
            className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground tabular-nums"
          >
            {DEMO_YEARS.map((year) => (
              <option key={year} value={year}>
                {year}
              </option>
            ))}
          </select>
        </div>

        <div>
          <label
            htmlFor="dash-year-end"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            To Year
          </label>
          <select
            id="dash-year-end"
            value={filters.yearEnd}
            onChange={(event) => {
              const nextEnd = Number(event.target.value);
              onChange({
                ...filters,
                yearEnd: nextEnd,
                yearStart: Math.min(filters.yearStart, nextEnd),
              });
            }}
            className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground tabular-nums"
          >
            {DEMO_YEARS.map((year) => (
              <option key={year} value={year}>
                {year}
              </option>
            ))}
          </select>
        </div>

        <div>
          <label
            htmlFor="dash-organism"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Organism (Demo)
          </label>
          <select
            id="dash-organism"
            value={filters.organism}
            onChange={(event) =>
              onChange({ ...filters, organism: event.target.value })
            }
            className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
          >
            <option value="">All organisms</option>
            {DEMO_ORGANISMS.map((org) => (
              <option key={org} value={org}>
                {org}
              </option>
            ))}
          </select>
        </div>

        <div>
          <label
            htmlFor="dash-antibiotic"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Antibiotic (Demo)
          </label>
          <select
            id="dash-antibiotic"
            value={filters.antibiotic}
            onChange={(event) =>
              onChange({ ...filters, antibiotic: event.target.value })
            }
            className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
          >
            <option value="">All agents</option>
            {DEMO_ANTIBIOTICS.map((abx) => (
              <option key={abx} value={abx}>
                {abx}
              </option>
            ))}
          </select>
        </div>
      </div>

      <div className="flex flex-col gap-3 border-t border-border pt-3 sm:flex-row sm:items-center sm:justify-between">
        <div className="flex flex-wrap items-center gap-2">
          <span className="inline-flex items-center gap-1.5 text-xs font-medium text-foreground/70">
            <SlidersHorizontal
              className="h-3.5 w-3.5 text-primary"
              aria-hidden="true"
            />
            View state:
          </span>
          <div
            className="inline-flex flex-wrap items-center gap-1 rounded-lg border border-border bg-background p-0.5"
            role="group"
            aria-label="Dashboard UI state preview"
          >
            {PREVIEW_MODES.map((mode) => (
              <button
                key={mode.id}
                type="button"
                aria-pressed={previewMode === mode.id}
                onClick={() => onPreviewModeChange(mode.id)}
                className={cn(
                  "rounded-md px-2.5 py-1 text-xs font-medium transition-colors",
                  previewMode === mode.id
                    ? "bg-surface text-forest shadow-sm"
                    : "text-foreground/70 hover:text-forest"
                )}
              >
                {mode.label}
              </button>
            ))}
          </div>
        </div>

        <div className="flex flex-wrap items-center gap-3">
          {hasActiveFilters ? (
            <button
              type="button"
              onClick={onReset}
              className="inline-flex items-center gap-1 text-xs font-medium text-primary hover:text-forest"
            >
              <RotateCcw className="h-3 w-3" aria-hidden="true" />
              Reset filters
            </button>
          ) : null}
          <p className="text-xs text-foreground/65 tabular-nums" role="status">
            {previewMode === "demo"
              ? `Showing ${matchCount} of ${modeTotalCount} synthetic ${modeMeta.shortCode} records`
              : `Previewing ${previewMode} state`}
          </p>
        </div>
      </div>
    </section>
  );
}
