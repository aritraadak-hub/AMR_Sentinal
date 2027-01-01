"use client";

import { RotateCcw, X } from "lucide-react";
import { MeasurementModeSelector } from "@/components/dashboard/MeasurementModeSelector";
import {
  MEASURE_MODE_META,
  type DashboardFilters,
  type FilterOptionCounts,
  type MeasureType,
} from "@/lib/dashboard/aggregation";

interface DashboardFilterBarProps {
  filters: DashboardFilters;
  onChange: (next: DashboardFilters) => void;
  onMeasureTypeChange: (next: MeasureType) => void;
  modeCounts: Record<MeasureType, number>;
  optionCounts: FilterOptionCounts;
  onReset: () => void;
  matchCount: number;
  modeTotalCount: number;
  options: {
    years: number[];
    regions: string[];
    organisms: string[];
    antibiotics: string[];
  };
}

interface ActiveChip {
  key: string;
  label: string;
  removeLabel: string;
  onRemove: () => void;
}

export function DashboardFilterBar({
  filters,
  onChange,
  onMeasureTypeChange,
  modeCounts,
  optionCounts,
  onReset,
  matchCount,
  modeTotalCount,
  options,
}: DashboardFilterBarProps) {
  const hasYears = options.years.length > 0;
  const minYear = options.years[0] ?? 0;
  const maxYear = options.years[options.years.length - 1] ?? 0;
  const isYearFiltered =
    hasYears && (filters.yearStart !== minYear || filters.yearEnd !== maxYear);
  const yearSpan = hasYears ? filters.yearEnd - filters.yearStart + 1 : 0;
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
            Geography / Centre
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
            {options.regions.map((region) => (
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
              options.years.map((year) => (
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
              options.years.map((year) => (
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
            Organism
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
            {options.organisms.map((org) => (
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
            Antibiotic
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
            {options.antibiotics.map((abx) => (
              <option key={abx} value={abx}>
                {abx} ({optionCounts.antibiotics[abx] ?? 0})
              </option>
            ))}
          </select>
        </div>
      </div>

      <p id="dash-year-summary" className="sr-only">
        {hasYears
          ? `Selected year window: ${filters.yearStart} to ${filters.yearEnd} (${yearSpan} year${yearSpan === 1 ? "" : "s"}).`
          : "No surveillance years available."}
      </p>

      <div className="flex flex-wrap items-center justify-between gap-2 border-t border-border pt-3">
        <div className="flex flex-wrap items-center gap-2">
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
          {activeChips.length > 0 ? (
            <button
              type="button"
              onClick={onReset}
              className="inline-flex items-center gap-1 rounded-md px-2 py-0.5 text-xs font-medium text-primary hover:bg-background hover:text-forest"
            >
              <RotateCcw className="h-3 w-3" aria-hidden="true" />
              Clear filters
            </button>
          ) : (
            <span className="text-xs text-foreground/60">
              Showing full verified {modeMeta.shortLabel} cohort
            </span>
          )}
        </div>

        <p
          className="text-xs text-foreground/70 tabular-nums"
          role="status"
          aria-live="polite"
        >
          Showing {matchCount.toLocaleString("en-US")} of{" "}
          {modeTotalCount.toLocaleString("en-US")} verified{" "}
          {modeMeta.shortCode} records
        </p>
      </div>
    </section>
  );
}
