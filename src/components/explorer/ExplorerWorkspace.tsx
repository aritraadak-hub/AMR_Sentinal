"use client";

import { useMemo, useState } from "react";
import {
  Activity,
  AlertTriangle,
  ArrowDown,
  ArrowUp,
  ArrowUpDown,
  ChevronLeft,
  ChevronRight,
  Database,
  Info,
  RotateCcw,
  Search,
  Table2,
  X,
} from "lucide-react";
import { MeasurementModeSelector } from "@/components/dashboard/MeasurementModeSelector";
import { ResearchExportPanel } from "@/components/export/ResearchExportPanel";
import { MeasurePolarityBadge } from "@/components/review/MeasurePolarityBadge";
import { EmptyState } from "@/components/ui/EmptyState";
import { MetricCard } from "@/components/ui/MetricCard";
import {
  DEMO_ANTIBIOTICS,
  DEMO_OBSERVATIONS,
  DEMO_ORGANISMS,
  DEMO_REGIONS,
  DEMO_YEARS,
  MEASURE_MODE_META,
  SMALL_SAMPLE_THRESHOLD,
  computeWeightedSummary,
  countByMeasureType,
  filterDemoObservations,
  getFilterOptionCounts,
  resetDashboardFilters,
  type DashboardFilters,
  type MeasureType,
} from "@/lib/mock/dashboard-demo";
import {
  paginateItems,
  sortObservations,
  type ObservationSortKey,
  type SortDirection,
} from "@/lib/dashboard/aggregation";
import {
  formatObservationsCsv,
  formatObservationsJson,
  type ExportMetadata,
} from "@/lib/export/research-export";
import { cn } from "@/lib/cn";

const MIN_YEAR = DEMO_YEARS[0];
const MAX_YEAR = DEMO_YEARS[4];
const PAGE_SIZE_OPTIONS = [15, 25, 50] as const;

interface SortableColumn {
  key: ObservationSortKey;
  label: string;
  align?: "left" | "right";
}

const EXPLORER_COLUMNS: SortableColumn[] = [
  { key: "id", label: "Demo ID" },
  { key: "region", label: "Region" },
  { key: "year", label: "Year", align: "right" },
  { key: "organism", label: "Organism" },
  { key: "antibiotic", label: "Antibiotic" },
  { key: "numeratorCount", label: "n (Numerator)", align: "right" },
  { key: "testedCount", label: "N (Tested ASTs)", align: "right" },
  { key: "percentage", label: "% Value", align: "right" },
];

export function ExplorerWorkspace() {
  const [filters, setFilters] = useState<DashboardFilters>(() =>
    resetDashboardFilters(MIN_YEAR, MAX_YEAR, "resistant")
  );
  const [searchQuery, setSearchQuery] = useState("");
  const [onlySmallN, setOnlySmallN] = useState(false);
  const [onlyInvalidDenom, setOnlyInvalidDenom] = useState(false);
  const [sortKey, setSortKey] = useState<ObservationSortKey>("year");
  const [sortDir, setSortDir] = useState<SortDirection>("desc");
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState<number>(25);

  const modeCounts = useMemo(() => countByMeasureType(DEMO_OBSERVATIONS), []);
  const modeMeta = MEASURE_MODE_META[filters.measureType];
  const optionCounts = useMemo(
    () => getFilterOptionCounts(DEMO_OBSERVATIONS, filters.measureType),
    [filters.measureType]
  );

  const filteredRows = useMemo(() => {
    const base = filterDemoObservations(DEMO_OBSERVATIONS, filters);
    const q = searchQuery.trim().toLowerCase();

    return base.filter((row) => {
      const t = row.testedCount;
      const n = row.numeratorCount;
      const isInvalid =
        t === null ||
        n === null ||
        !Number.isFinite(t) ||
        !Number.isFinite(n) ||
        t <= 0 ||
        n < 0 ||
        n > t;
      const isSmall = !isInvalid && t < SMALL_SAMPLE_THRESHOLD;

      if (onlySmallN && !isSmall) return false;
      if (onlyInvalidDenom && !isInvalid) return false;

      if (q) {
        const haystack = [
          row.id,
          row.region,
          row.organism,
          row.antibiotic,
          String(row.year),
        ]
          .join(" ")
          .toLowerCase();
        if (!haystack.includes(q)) return false;
      }

      return true;
    });
  }, [filters, onlyInvalidDenom, onlySmallN, searchQuery]);

  const sortedRows = useMemo(
    () => sortObservations(filteredRows, sortKey, sortDir),
    [filteredRows, sortDir, sortKey]
  );

  const paged = useMemo(
    () => paginateItems(sortedRows, page, pageSize),
    [page, pageSize, sortedRows]
  );

  const summary = useMemo(
    () => computeWeightedSummary(filteredRows),
    [filteredRows]
  );

  const exportMetadata = useMemo<ExportMetadata>(
    () => ({
      viewName: "Resistance Explorer",
      syntheticDemo: true,
      measureType: filters.measureType,
      measureCode: modeMeta.shortCode,
      measureLabel: modeMeta.label,
      filters: {
        region: filters.region || undefined,
        organism: filters.organism || undefined,
        antibiotic: filters.antibiotic || undefined,
        yearStart: filters.yearStart,
        yearEnd: filters.yearEnd,
        searchQuery: searchQuery.trim() || undefined,
        extraFilters: [
          ...(onlySmallN ? ["smallNOnly=true"] : []),
          ...(onlyInvalidDenom ? ["nullOrZeroDenomOnly=true"] : []),
        ],
      },
      summary: {
        observationCount: summary.observationCount,
        astCount: summary.astCount,
        numeratorCount: summary.numeratorCount,
        weightedPct: summary.weightedPct,
        smallSampleRows: summary.smallSampleRows,
        nullOrInvalidRows: summary.nullOrInvalidRows,
      },
    }),
    [
      filters,
      modeMeta.label,
      modeMeta.shortCode,
      onlyInvalidDenom,
      onlySmallN,
      searchQuery,
      summary,
    ]
  );

  function updateFilters(patch: Partial<DashboardFilters>) {
    setFilters((prev) => ({ ...prev, ...patch }));
    setPage(1);
  }

  function handleModeChange(nextMode: MeasureType) {
    setFilters((prev) => ({ ...prev, measureType: nextMode }));
    setPage(1);
  }

  function handleSort(columnKey: ObservationSortKey) {
    if (sortKey === columnKey) {
      setSortDir((prev) => (prev === "asc" ? "desc" : "asc"));
    } else {
      setSortKey(columnKey);
      setSortDir(
        columnKey === "year" ||
          columnKey === "percentage" ||
          columnKey === "testedCount" ||
          columnKey === "numeratorCount"
          ? "desc"
          : "asc"
      );
    }
    setPage(1);
  }

  function handleReset() {
    setFilters((prev) =>
      resetDashboardFilters(MIN_YEAR, MAX_YEAR, prev.measureType)
    );
    setSearchQuery("");
    setOnlySmallN(false);
    setOnlyInvalidDenom(false);
    setSortKey("year");
    setSortDir("desc");
    setPage(1);
  }

  const activeChips: Array<{ id: string; label: string; onRemove: () => void }> =
    [];
  if (searchQuery.trim()) {
    activeChips.push({
      id: "search",
      label: `Search: "${searchQuery.trim()}"`,
      onRemove: () => {
        setSearchQuery("");
        setPage(1);
      },
    });
  }
  if (filters.region) {
    activeChips.push({
      id: "region",
      label: `Region: ${filters.region}`,
      onRemove: () => updateFilters({ region: "" }),
    });
  }
  if (filters.organism) {
    activeChips.push({
      id: "organism",
      label: `Organism: ${filters.organism}`,
      onRemove: () => updateFilters({ organism: "" }),
    });
  }
  if (filters.antibiotic) {
    activeChips.push({
      id: "antibiotic",
      label: `Antibiotic: ${filters.antibiotic}`,
      onRemove: () => updateFilters({ antibiotic: "" }),
    });
  }
  if (filters.yearStart !== MIN_YEAR || filters.yearEnd !== MAX_YEAR) {
    activeChips.push({
      id: "years",
      label: `Years: ${filters.yearStart}–${filters.yearEnd}`,
      onRemove: () => updateFilters({ yearStart: MIN_YEAR, yearEnd: MAX_YEAR }),
    });
  }
  if (onlySmallN) {
    activeChips.push({
      id: "small-n",
      label: "Small n (< 30)",
      onRemove: () => {
        setOnlySmallN(false);
        setPage(1);
      },
    });
  }
  if (onlyInvalidDenom) {
    activeChips.push({
      id: "invalid",
      label: "Null / zero N",
      onRemove: () => {
        setOnlyInvalidDenom(false);
        setPage(1);
      },
    });
  }

  return (
    <div className="space-y-6">
      {/* Synthetic data notice */}
      <div
        className="flex items-start gap-2.5 rounded-xl border border-border bg-surface px-4 py-3 text-xs leading-relaxed text-foreground/80 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
        role="note"
      >
        <Info
          className="mt-0.5 h-4 w-4 shrink-0 text-primary"
          aria-hidden="true"
        />
        <p>
          <strong className="font-semibold text-forest">
            Synthetic Demonstration Data Only — Offline Preview.
          </strong>{" "}
          Records below are synthetic placeholders reused from the dashboard
          fixture to verify search, sorting, pagination, and strict polarity
          isolation. Zero connection to Supabase; all 164 live 2023 pilot
          observations remain unpublished.
        </p>
      </div>

      {/* Mode + filters */}
      <section
        aria-label="Explorer filters"
        className="space-y-4 rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
      >
        <MeasurementModeSelector
          value={filters.measureType}
          onChange={handleModeChange}
          counts={modeCounts}
        />

        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-[1.4fr_1fr_1fr_1fr]">
          <div>
            <label
              htmlFor="explorer-search"
              className="mb-1.5 flex items-center gap-1.5 text-xs font-medium text-foreground/75"
            >
              <Search className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Search rows
            </label>
            <input
              id="explorer-search"
              type="search"
              value={searchQuery}
              onChange={(event) => {
                setSearchQuery(event.target.value);
                setPage(1);
              }}
              placeholder="ID, organism, antibiotic, region, year..."
              className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground placeholder:text-foreground/45"
            />
          </div>

          <div>
            <label
              htmlFor="explorer-region"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Region
            </label>
            <select
              id="explorer-region"
              value={filters.region}
              onChange={(event) => updateFilters({ region: event.target.value })}
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All regions</option>
              {DEMO_REGIONS.map((region) => (
                <option key={region} value={region}>
                  {region} ({optionCounts.regions[region] ?? 0})
                </option>
              ))}
            </select>
          </div>

          <div>
            <label
              htmlFor="explorer-organism"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Organism
            </label>
            <select
              id="explorer-organism"
              value={filters.organism}
              onChange={(event) =>
                updateFilters({ organism: event.target.value })
              }
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All organisms</option>
              {DEMO_ORGANISMS.map((org) => (
                <option key={org} value={org}>
                  {org} ({optionCounts.organisms[org] ?? 0})
                </option>
              ))}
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
              value={filters.antibiotic}
              onChange={(event) =>
                updateFilters({ antibiotic: event.target.value })
              }
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All antibiotics</option>
              {DEMO_ANTIBIOTICS.map((abx) => (
                <option key={abx} value={abx}>
                  {abx} ({optionCounts.antibiotics[abx] ?? 0})
                </option>
              ))}
            </select>
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-3 border-t border-border pt-3">
          <div className="flex flex-wrap items-center gap-2">
            <div className="flex items-center gap-1.5">
              <label
                htmlFor="explorer-year-start"
                className="text-xs font-medium text-foreground/75"
              >
                From
              </label>
              <select
                id="explorer-year-start"
                value={filters.yearStart}
                onChange={(event) => {
                  const next = Number(event.target.value);
                  updateFilters({
                    yearStart: next,
                    yearEnd: Math.max(next, filters.yearEnd),
                  });
                }}
                className="h-8 rounded-lg border border-border bg-surface px-2 text-xs text-foreground tabular-nums"
              >
                {DEMO_YEARS.map((y) => (
                  <option key={y} value={y}>
                    {y}
                  </option>
                ))}
              </select>
              <label
                htmlFor="explorer-year-end"
                className="text-xs font-medium text-foreground/75"
              >
                to
              </label>
              <select
                id="explorer-year-end"
                value={filters.yearEnd}
                onChange={(event) => {
                  const next = Number(event.target.value);
                  updateFilters({
                    yearEnd: next,
                    yearStart: Math.min(next, filters.yearStart),
                  });
                }}
                className="h-8 rounded-lg border border-border bg-surface px-2 text-xs text-foreground tabular-nums"
              >
                {DEMO_YEARS.map((y) => (
                  <option key={y} value={y}>
                    {y}
                  </option>
                ))}
              </select>
            </div>

            <button
              type="button"
              aria-pressed={onlySmallN}
              onClick={() => {
                setOnlySmallN((prev) => !prev);
                setPage(1);
              }}
              className={cn(
                "inline-flex h-8 items-center gap-1.5 rounded-full border px-3 text-xs font-medium transition-colors",
                onlySmallN
                  ? "border-primary/40 bg-light-green text-forest"
                  : "border-border bg-background text-foreground/75 hover:text-forest"
              )}
            >
              <AlertTriangle className="h-3 w-3" aria-hidden="true" />
              Small n (&lt; 30)
            </button>

            <button
              type="button"
              aria-pressed={onlyInvalidDenom}
              onClick={() => {
                setOnlyInvalidDenom((prev) => !prev);
                setPage(1);
              }}
              className={cn(
                "inline-flex h-8 items-center gap-1.5 rounded-full border px-3 text-xs font-medium transition-colors",
                onlyInvalidDenom
                  ? "border-primary/40 bg-light-green text-forest"
                  : "border-border bg-background text-foreground/75 hover:text-forest"
              )}
            >
              Null / zero N
            </button>

            {activeChips.length > 0 ? (
              <button
                type="button"
                onClick={handleReset}
                className="inline-flex h-8 items-center gap-1.5 rounded-full px-2.5 text-xs font-medium text-primary hover:bg-background hover:text-forest"
              >
                <RotateCcw className="h-3 w-3" aria-hidden="true" />
                Reset filters
              </button>
            ) : null}
          </div>

          <p className="text-xs text-foreground/65 tabular-nums" role="status">
            {paged.totalItems === 0
              ? `0 matching ${modeMeta.shortCode} synthetic rows`
              : `Showing ${paged.startIndex}–${paged.endIndex} of ${paged.totalItems} ${modeMeta.shortCode} rows`}
          </p>
        </div>

        {activeChips.length > 0 ? (
          <div className="flex flex-wrap items-center gap-1.5">
            {activeChips.map((chip) => (
              <button
                key={chip.id}
                type="button"
                onClick={chip.onRemove}
                aria-label={`Remove filter ${chip.label}`}
                className="inline-flex items-center gap-1 rounded-full border border-primary/25 bg-light-green/60 px-2.5 py-0.5 text-[11px] font-medium text-forest hover:bg-light-green"
              >
                <span>{chip.label}</span>
                <X className="h-3 w-3" aria-hidden="true" />
              </button>
            ))}
          </div>
        ) : null}
      </section>

      {/* Weighted KPI strip */}
      <section aria-label="Filtered observation summary">
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
          <MetricCard
            label={`Matching ${modeMeta.shortCode} Rows`}
            value={summary.observationCount.toLocaleString()}
            icon={<Table2 className="h-4 w-4" />}
            note="Aggregate synthetic rows"
          />
          <MetricCard
            label="Valid Tested ASTs"
            value={summary.astCount > 0 ? summary.astCount.toLocaleString() : "—"}
            icon={<Database className="h-4 w-4" />}
            note="Not unique patient isolates"
          />
          <MetricCard
            label={modeMeta.weightedLabel}
            value={
              summary.weightedPct !== null
                ? `${summary.weightedPct.toFixed(1)}%`
                : "—"
            }
            icon={<Activity className="h-4 w-4" />}
            note="sum(n) / sum(N) × 100 (demo)"
          />
          <MetricCard
            label="Small n / Invalid N"
            value={`${summary.smallSampleRows} / ${summary.nullOrInvalidRows}`}
            icon={<AlertTriangle className="h-4 w-4" />}
            note="n < 30 flagged; null/zero excluded"
          />
        </div>
      </section>

      {/* Export & Citation Tools */}
      <ResearchExportPanel
        viewSlug="explorer"
        metadata={exportMetadata}
        disabled={sortedRows.length === 0}
        onBuildCsv={(meta) => formatObservationsCsv(sortedRows, meta)}
        onBuildJson={(meta) => formatObservationsJson(sortedRows, meta)}
      />

      {/* Sortable, paginated table */}
      <section aria-labelledby="explorer-table-heading" className="space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2
            id="explorer-table-heading"
            className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
          >
            Synthetic Observation Table ({modeMeta.label})
          </h2>
          <div className="flex items-center gap-2 text-xs text-foreground/70">
            <label htmlFor="explorer-page-size">Rows per page</label>
            <select
              id="explorer-page-size"
              value={pageSize}
              onChange={(event) => {
                setPageSize(Number(event.target.value));
                setPage(1);
              }}
              className="h-8 rounded-lg border border-border bg-surface px-2 text-xs text-foreground tabular-nums"
            >
              {PAGE_SIZE_OPTIONS.map((size) => (
                <option key={size} value={size}>
                  {size}
                </option>
              ))}
            </select>
          </div>
        </div>

        <div className="overflow-hidden rounded-xl border border-border bg-surface shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]">
          <div className="w-full overflow-x-auto">
            <table className="w-full min-w-[780px] border-collapse text-left text-sm">
              <caption className="sr-only">
                Sortable synthetic {modeMeta.label} surveillance observations
              </caption>
              <thead className="border-b border-border bg-background/80 text-xs font-semibold uppercase tracking-[0.04em] text-foreground/70">
                <tr>
                  {EXPLORER_COLUMNS.map((col) => {
                    const isActive = sortKey === col.key;
                    const ariaSort = isActive
                      ? sortDir === "asc"
                        ? "ascending"
                        : "descending"
                      : "none";

                    return (
                      <th
                        key={col.key}
                        scope="col"
                        aria-sort={ariaSort}
                        className={cn(
                          "whitespace-nowrap px-4 py-3",
                          col.align === "right" ? "text-right" : "text-left"
                        )}
                      >
                        <button
                          type="button"
                          onClick={() => handleSort(col.key)}
                          className={cn(
                            "inline-flex items-center gap-1 font-semibold uppercase tracking-[0.04em] transition-colors hover:text-forest",
                            isActive ? "text-forest" : "text-foreground/70",
                            col.align === "right" && "flex-row-reverse"
                          )}
                        >
                          <span>{col.label}</span>
                          {isActive ? (
                            sortDir === "asc" ? (
                              <ArrowUp className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
                            ) : (
                              <ArrowDown className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
                            )
                          ) : (
                            <ArrowUpDown className="h-3 w-3 opacity-50" aria-hidden="true" />
                          )}
                        </button>
                      </th>
                    );
                  })}
                  <th scope="col" className="whitespace-nowrap px-4 py-3">
                    Polarity / Flags
                  </th>
                </tr>
              </thead>

              {paged.items.length > 0 ? (
                <tbody className="divide-y divide-border text-sm">
                  {paged.items.map((row) => {
                    const t = row.testedCount;
                    const n = row.numeratorCount;
                    const isInvalid =
                      t === null ||
                      n === null ||
                      !Number.isFinite(t) ||
                      !Number.isFinite(n) ||
                      t <= 0 ||
                      n < 0 ||
                      n > t;
                    const isSmall = !isInvalid && t < SMALL_SAMPLE_THRESHOLD;

                    return (
                      <tr
                        key={row.id}
                        className="transition-colors hover:bg-background/60"
                      >
                        <td className="whitespace-nowrap px-4 py-2.5 font-mono text-xs text-forest">
                          {row.id}
                        </td>
                        <td className="whitespace-nowrap px-4 py-2.5 text-xs text-foreground/85">
                          {row.region}
                        </td>
                        <td className="whitespace-nowrap px-4 py-2.5 text-right font-mono text-xs text-foreground tabular-nums">
                          {row.year}
                        </td>
                        <td className="whitespace-nowrap px-4 py-2.5 text-xs font-medium text-forest">
                          {row.organism}
                        </td>
                        <td className="whitespace-nowrap px-4 py-2.5 text-xs text-foreground/85">
                          {row.antibiotic}
                        </td>
                        <td className="whitespace-nowrap px-4 py-2.5 text-right font-mono text-xs text-foreground tabular-nums">
                          {n === null ? "—" : n.toLocaleString()}
                        </td>
                        <td className="whitespace-nowrap px-4 py-2.5 text-right font-mono text-xs text-foreground tabular-nums">
                          {t === null ? "—" : t.toLocaleString()}
                        </td>
                        <td className="whitespace-nowrap px-4 py-2.5 text-right font-mono text-xs font-semibold tabular-nums">
                          {row.percentage === null || isInvalid ? (
                            <span
                              className="font-normal text-foreground/55"
                              title="Missing or zero denominator (never coerced to 0%)"
                            >
                              —
                            </span>
                          ) : (
                            <span className="text-forest">
                              {row.percentage.toFixed(1)}%
                            </span>
                          )}
                        </td>
                        <td className="whitespace-nowrap px-4 py-2.5">
                          <div className="flex flex-wrap items-center gap-1.5">
                            <MeasurePolarityBadge
                              polarity={row.measureType}
                              compact
                            />
                            {isSmall ? (
                              <span
                                className="rounded border border-amber-300 bg-amber-50 px-1.5 py-0.5 font-sans text-[10px] font-medium text-amber-900"
                                title="Small sample denominator (n < 30)"
                              >
                                n&lt;30
                              </span>
                            ) : null}
                            {isInvalid ? (
                              <span
                                className="rounded border border-border bg-background px-1.5 py-0.5 font-sans text-[10px] font-medium text-foreground/70"
                                title="Null or zero denominator excluded from weighted pooling"
                              >
                                null/zero N
                              </span>
                            ) : null}
                          </div>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              ) : null}
            </table>
          </div>

          {paged.items.length === 0 ? (
            <div className="border-t border-border p-6">
              <EmptyState
                compact
                statusLabel={
                  modeCounts[filters.measureType] === 0
                    ? "Empty Measurement Mode"
                    : "No Matches"
                }
                title={
                  modeCounts[filters.measureType] === 0
                    ? `No synthetic ${modeMeta.label} rows available`
                    : "No synthetic observations match your filters"
                }
                description={
                  modeCounts[filters.measureType] === 0
                    ? "Non-susceptible (NS) is intentionally empty in the demo fixture to verify graceful empty-mode handling without borrowing R, S, or I rows."
                    : "Adjust your search or reset active filters to view synthetic records."
                }
                action={
                  modeCounts[filters.measureType] === 0 ? (
                    <button
                      type="button"
                      onClick={() => handleModeChange("resistant")}
                      className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-xs font-medium text-forest transition-colors hover:bg-background"
                    >
                      Switch to Resistant (R) demo
                    </button>
                  ) : (
                    <button
                      type="button"
                      onClick={handleReset}
                      className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-xs font-medium text-forest transition-colors hover:bg-background"
                    >
                      Reset filters
                    </button>
                  )
                }
              />
            </div>
          ) : (
            <div className="flex flex-wrap items-center justify-between gap-3 border-t border-border bg-background/40 px-4 py-3 text-xs text-foreground/75">
              <span className="tabular-nums">
                Page {paged.page} of {paged.totalPages} · Null denominators always
                sort last
              </span>
              <div className="flex items-center gap-2">
                <button
                  type="button"
                  disabled={paged.page <= 1}
                  onClick={() => setPage((prev) => Math.max(1, prev - 1))}
                  className="inline-flex h-8 items-center gap-1 rounded-lg border border-border bg-surface px-3 font-medium text-forest transition-colors hover:bg-background disabled:cursor-not-allowed disabled:opacity-45"
                >
                  <ChevronLeft className="h-3.5 w-3.5" aria-hidden="true" />
                  Previous
                </button>
                <button
                  type="button"
                  disabled={paged.page >= paged.totalPages}
                  onClick={() =>
                    setPage((prev) => Math.min(paged.totalPages, prev + 1))
                  }
                  className="inline-flex h-8 items-center gap-1 rounded-lg border border-border bg-surface px-3 font-medium text-forest transition-colors hover:bg-background disabled:cursor-not-allowed disabled:opacity-45"
                >
                  Next
                  <ChevronRight className="h-3.5 w-3.5" aria-hidden="true" />
                </button>
              </div>
            </div>
          )}
        </div>
      </section>
    </div>
  );
}
