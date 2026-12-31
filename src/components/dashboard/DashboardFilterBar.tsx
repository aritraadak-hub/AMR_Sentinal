"use client";

import { RotateCcw, SlidersHorizontal, X } from "lucide-react";
import { MeasurementModeSelector } from "@/components/dashboard/MeasurementModeSelector";
import {
  DEMO_ANTIBIOTICS,
  DEMO_ORGANISMS,
  DEMO_REGIONS,
  DEMO_YEARS,
  MEASURE_MODE_META,
  type DashboardFilters,
  type FilterOptionCounts,
  type MeasureType,
} from "@/lib/mock/dashboard-demo";
import { cn } from "@/lib/cn";

export type DashboardPreviewMode = "demo" | "loading" | "empty" | "error";

interface DashboardFilterBarProps {
  filters: DashboardFilters;
  onChange: (next: DashboardFilters) => void;
  onMeasureTypeChange: (next: MeasureType) => void;
  modeCounts: Record<MeasureType, number>;
  optionCounts: FilterOptionCounts;
  onReset: () => void;
  previewMode: DashboardPreviewMode;
  onPreviewModeChange: (mode: DashboardPreviewMode) => void;
  matchCount: number;
  modeTotalCount: number;
  options?: {
    years: number[];
    regions: string[];
    organisms: string[];
    antibiotics: string[];
  };
  isSyntheticDemo?: boolean;
}

interface ActiveChip {
  key: string;
  label: string;
  removeLabel: string;
  onRemove: () => void;
}

const PREVIEW_MODES: Array<{ id: DashboardPreviewMode; label: string }> = [
  { id: "demo", label: "Active Data" },
  { id: "loading", label: "Loading" },
  { id: "empty", label: "Empty" },
  { id: "error", label: "Error" },
];

export function DashboardFilterBar({
  filters,
  onChange,
  onMeasureTypeChange,
  modeCounts,
  optionCounts,
  onReset,
  previewMode,
  onPreviewModeChange,
  matchCount,
  modeTotalCount,
  options,
  isSyntheticDemo = true,
}: DashboardFilterBarProps) {
  const hasYears = options ? options.years.length > 0 : true;
  const yearList = options ? options.years : [...DEMO_YEARS];
  const regionList = options ? options.regions : [...DEMO_REGIONS];
  const organismList = options ? options.organisms : [...DEMO_ORGANISMS];
  const antibioticList = options ? options.antibiotics : [...DEMO_ANTIBIOTICS];
  const minYear = yearList[0] ?? DEMO_YEARS[0];
  const maxYear = yearList[yearList.length - 1] ?? DEMO_YEARS[4];
  const sourceNoun = isSyntheticDemo ? "synthetic" : "verified";
  const labelSuffix = isSyntheticDemo ? " (Demo)" : "";
  const isYearFiltered =
    filters.yearStart !== minYear || filters.yearEnd !== maxYear;
  const yearSpan = filters.yearEnd - filters.yearStart + 1;
  const modeMeta = MEASURE_MODE_META[filters.measureType];

  const activeChips: ActiveChip[] = [];
  if (filters.region) {
    activeChips.push({
      key: "region",
      label: `Region: ${filters.region}`,
      removeLabel: `Remove region filter: ${filters.region}`,
      onRemove: () => onChange({ ...filters, region: "" }),
    });
  }
  if (isYearFiltered) {
    const yearLabel =
      filters.yearStart === filters.yearEnd
        ? `Year: ${filters.yearStart}`
        : `Years: ${filters.yearStart}–${filters.yearEnd}`;
    activeChips.push({
      key: "years",
      label: yearLabel,
      removeLabel: `Reset year filter to ${minYear}–${maxYear}`,
      onRemove: () =>
        onChange({ ...filters, yearStart: minYear, yearEnd: maxYear }),
    });
  }
  if (filters.organism) {
    activeChips.push({
      key: "organism",
      label: `Organism: ${filters.organism}`,
      removeLabel: `Remove organism filter: ${filters.organism}`,
      onRemove: () => onChange({ ...filters, organism: "" }),
    });
  }
  if (filters.antibiotic) {
    activeChips.push({
      key: "antibiotic",
      label: `Antibiotic: ${filters.antibiotic}`,
      removeLabel: `Remove antibiotic filter: ${filters.antibiotic}`,
      onRemove: () => onChange({ ...filters, antibiotic: "" }),
    });
  }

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

      <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-[1.35fr_0.8fr_0.8fr_1.45fr_1.1fr]">
        <div>
          <label
            htmlFor="dash-region"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Geography{labelSuffix}
          </label>
          <select
            id="dash-region"
            value={filters.region}
            onChange={(event) =>
              onChange({ ...filters, region: event.target.value })
            }
            className="h-9 w-full rounded-lg border border-border bg-surface px-2.5 text-sm text-foreground"
          >
            <option value="">All regions ({modeTotalCount})</option>
            {regionList.map((region) => (
              <option key={region} value={region}>
                {region} ({optionCounts.regions[region] ?? 0})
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
            aria-describedby="dash-year-summary"
            disabled={!hasYears}
            value={hasYears ? filters.yearStart : ""}
            onChange={(event) => {
              const nextStart = Number(event.target.value);
              onChange({
                ...filters,
                yearStart: nextStart,
                yearEnd: Math.max(nextStart, filters.yearEnd),
              });
            }}
            className="h-9 w-full rounded-lg border border-border bg-surface px-2.5 text-sm text-foreground tabular-nums disabled:opacity-60"
          >
            {hasYears ? (
              yearList.map((year) => (
                <option key={year} value={year}>
                  {year} ({optionCounts.years[year] ?? 0})
                </option>
              ))
            ) : (
              <option value="">—</option>
            )}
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
            aria-describedby="dash-year-summary"
            disabled={!hasYears}
            value={hasYears ? filters.yearEnd : ""}
            onChange={(event) => {
              const nextEnd = Number(event.target.value);
              onChange({
                ...filters,
                yearEnd: nextEnd,
                yearStart: Math.min(filters.yearStart, nextEnd),
              });
            }}
            className="h-9 w-full rounded-lg border border-border bg-surface px-2.5 text-sm text-foreground tabular-nums disabled:opacity-60"
          >
            {hasYears ? (
              yearList.map((year) => (
                <option key={year} value={year}>
                  {year} ({optionCounts.years[year] ?? 0})
                </option>
              ))
            ) : (
              <option value="">—</option>
            )}
          </select>
        </div>

        <div>
          <label
            htmlFor="dash-organism"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Organism{labelSuffix}
          </label>
          <select
            id="dash-organism"
            value={filters.organism}
            onChange={(event) =>
              onChange({ ...filters, organism: event.target.value })
            }
            className="h-9 w-full rounded-lg border border-border bg-surface px-2.5 text-sm text-foreground"
          >
            <option value="">All organisms ({modeTotalCount})</option>
            {organismList.map((org) => (
              <option key={org} value={org}>
                {org} ({optionCounts.organisms[org] ?? 0})
              </option>
            ))}
          </select>
        </div>

        <div>
          <label
            htmlFor="dash-antibiotic"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Antibiotic{labelSuffix}
          </label>
          <select
            id="dash-antibiotic"
            value={filters.antibiotic}
            onChange={(event) =>
              onChange({ ...filters, antibiotic: event.target.value })
            }
            className="h-9 w-full rounded-lg border border-border bg-surface px-2.5 text-sm text-foreground"
          >
            <option value="">All agents ({modeTotalCount})</option>
            {antibioticList.map((abx) => (
              <option key={abx} value={abx}>
                {abx} ({optionCounts.antibiotics[abx] ?? 0})
              </option>
            ))}
          </select>
        </div>
      </div>

      {/* Screen-reader & compact year range context */}
      <p id="dash-year-summary" className="sr-only">
        Selected year window: {filters.yearStart} to {filters.yearEnd} (
        {yearSpan} year{yearSpan === 1 ? "" : "s"}).
      </p>

      {/* Active filter indicator chips */}
      {activeChips.length > 0 ? (
        <div
          className="flex flex-wrap items-center gap-2 rounded-lg border border-border bg-background/60 px-3 py-2"
          aria-label="Active filters"
        >
          <span className="text-[11px] font-semibold uppercase tracking-[0.06em] text-forest">
            Active ({activeChips.length}):
          </span>
          {activeChips.map((chip) => (
            <button
              key={chip.key}
              type="button"
              onClick={chip.onRemove}
              aria-label={chip.removeLabel}
              className="inline-flex items-center gap-1 rounded-full border border-primary/30 bg-light-green/70 px-2.5 py-0.5 text-xs font-medium text-forest transition-colors hover:border-primary/60 hover:bg-light-green"
            >
              <span>{chip.label}</span>
              <X className="h-3 w-3 shrink-0" aria-hidden="true" />
            </button>
          ))}
          <button
            type="button"
            onClick={onReset}
            className="ml-auto inline-flex items-center gap-1 rounded-md px-2 py-0.5 text-xs font-medium text-primary hover:bg-surface hover:text-forest"
          >
            <RotateCcw className="h-3 w-3" aria-hidden="true" />
            Clear all (keep {modeMeta.shortLabel})
          </button>
        </div>
      ) : null}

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

        <p
          className="text-xs text-foreground/65 tabular-nums"
          role="status"
          aria-live="polite"
        >
          {previewMode === "demo"
            ? `${
                activeChips.length > 0
                  ? `${activeChips.length} active filter${
                      activeChips.length === 1 ? "" : "s"
                    } · `
                  : ""
              }Showing ${matchCount} of ${modeTotalCount} ${sourceNoun} ${modeMeta.shortCode} records`
            : `Previewing ${previewMode} state`}
        </p>
      </div>
    </section>
  );
}
