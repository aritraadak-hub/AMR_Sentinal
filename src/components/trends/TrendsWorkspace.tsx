"use client";

import { useMemo, useState } from "react";
import {
  Activity,
  AlertTriangle,
  Database,
  RotateCcw,
  TrendingUp,
} from "lucide-react";
import { MeasurementModeSelector } from "@/components/dashboard/MeasurementModeSelector";
import { ResistanceTrendChart } from "@/components/dashboard/ResistanceTrendChart";
import { ResearchExportPanel } from "@/components/export/ResearchExportPanel";
import { DataSourceBanner } from "@/components/surveillance/DataSourceBanner";
import { EmptyState } from "@/components/ui/EmptyState";
import { ErrorState } from "@/components/ui/ErrorState";
import { MetricCard } from "@/components/ui/MetricCard";
import { SectionCard } from "@/components/ui/SectionCard";
import {
  DEMO_ANTIBIOTICS,
  DEMO_OBSERVATIONS,
  DEMO_ORGANISMS,
  DEMO_REGIONS,
  DEMO_YEARS,
  MEASURE_MODE_META,
  aggregateTrendByOrganism,
  computeWeightedSummary,
  countByMeasureType,
  filterDemoObservations,
  getFilterOptionCounts,
  resetDashboardFilters,
  resolveHiddenSeriesIds,
  type DashboardFilters,
  type MeasureType,
} from "@/lib/mock/dashboard-demo";
import { aggregateTrendByAntibiotic } from "@/lib/dashboard/aggregation";
import {
  formatTrendSeriesCsv,
  formatTrendSeriesJson,
  type ExportMetadata,
} from "@/lib/export/research-export";
import {
  deriveFilterOptions,
  getInitialDataSourceMode,
  toSurveillanceRecords,
  type ActiveDataSourceMode,
  type PublishedSurveillancePayload,
} from "@/lib/surveillance/types";
import { cn } from "@/lib/cn";

type CompareByDimension = "organism" | "antibiotic";

const DEMO_OPTIONS = {
  years: [...DEMO_YEARS],
  regions: [...DEMO_REGIONS],
  organisms: [...DEMO_ORGANISMS],
  antibiotics: [...DEMO_ANTIBIOTICS],
};

interface TrendsWorkspaceProps {
  liveData: PublishedSurveillancePayload;
}

function defaultTrendFilters(
  years: number[],
  measureType: MeasureType = "resistant"
): DashboardFilters {
  if (years.length === 0) {
    return resetDashboardFilters(DEMO_YEARS[0], DEMO_YEARS[4], measureType);
  }
  return resetDashboardFilters(
    years[0] ?? DEMO_YEARS[0],
    years[years.length - 1] ?? DEMO_YEARS[4],
    measureType
  );
}

export function TrendsWorkspace({ liveData }: TrendsWorkspaceProps) {
  const [activeSource, setActiveSource] = useState<ActiveDataSourceMode>(() =>
    getInitialDataSourceMode()
  );
  const verifiedRecords = useMemo(
    () => toSurveillanceRecords(liveData.observations),
    [liveData.observations]
  );
  const verifiedOptions = useMemo(
    () => deriveFilterOptions(verifiedRecords),
    [verifiedRecords]
  );

  const isDemo = activeSource === "demo";
  const activeRecords = isDemo ? DEMO_OBSERVATIONS : verifiedRecords;
  const activeOptions = isDemo ? DEMO_OPTIONS : verifiedOptions;
  const hasYears = activeOptions.years.length > 0;
  const yearList = activeOptions.years;
  const minYear = yearList[0] ?? DEMO_YEARS[0];
  const maxYear = yearList[yearList.length - 1] ?? DEMO_YEARS[4];
  const sourceNoun = isDemo ? "synthetic" : "verified";
  const verifiedNotReady = !isDemo && liveData.status !== "ready";

  const [compareBy, setCompareBy] = useState<CompareByDimension>("organism");
  const [filters, setFilters] = useState<DashboardFilters>(() =>
    defaultTrendFilters(
      getInitialDataSourceMode() === "demo"
        ? DEMO_OPTIONS.years
        : verifiedOptions.years,
      "resistant"
    )
  );
  const [hiddenSeriesIds, setHiddenSeriesIds] = useState<string[]>([]);

  const modeCounts = useMemo(
    () => countByMeasureType(activeRecords),
    [activeRecords]
  );
  const modeMeta = MEASURE_MODE_META[filters.measureType];
  const optionCounts = useMemo(
    () => getFilterOptionCounts(activeRecords, filters.measureType),
    [activeRecords, filters.measureType]
  );

  // Scope filters to the non-compared dimension so multi-series comparison stays meaningful
  const scopedFilters = useMemo<DashboardFilters>(
    () => ({
      ...filters,
      organism: compareBy === "antibiotic" ? filters.organism : "",
      antibiotic: compareBy === "organism" ? filters.antibiotic : "",
    }),
    [compareBy, filters]
  );

  const filteredRows = useMemo(
    () => filterDemoObservations(activeRecords, scopedFilters),
    [activeRecords, scopedFilters]
  );

  const summary = useMemo(
    () => computeWeightedSummary(filteredRows),
    [filteredRows]
  );

  const trendSeries = useMemo(
    () =>
      compareBy === "organism"
        ? aggregateTrendByOrganism(filteredRows, filters.measureType)
        : aggregateTrendByAntibiotic(filteredRows, filters.measureType),
    [compareBy, filteredRows, filters.measureType]
  );

  const years = useMemo(
    () =>
      Array.from(
        new Set(trendSeries.flatMap((s) => s.points.map((p) => p.year)))
      ).sort((a, b) => a - b),
    [trendSeries]
  );

  const resolvedHiddenIds = useMemo(
    () =>
      resolveHiddenSeriesIds(
        trendSeries.map((s) => s.id),
        hiddenSeriesIds
      ),
    [hiddenSeriesIds, trendSeries]
  );

  const visibleSeries = useMemo(
    () => trendSeries.filter((s) => !resolvedHiddenIds.includes(s.id)),
    [resolvedHiddenIds, trendSeries]
  );

  const exportMetadata = useMemo<ExportMetadata>(
    () => ({
      viewName: "Trend Analysis",
      syntheticDemo: isDemo,
      measureType: filters.measureType,
      measureCode: modeMeta.shortCode,
      measureLabel: modeMeta.label,
      filters: {
        compareBy,
        region: filters.region || undefined,
        organism: compareBy === "antibiotic" ? filters.organism || undefined : undefined,
        antibiotic: compareBy === "organism" ? filters.antibiotic || undefined : undefined,
        yearStart: filters.yearStart,
        yearEnd: filters.yearEnd,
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
    [compareBy, filters, isDemo, modeMeta.label, modeMeta.shortCode, summary]
  );

  function handleSourceChange(next: ActiveDataSourceMode) {
    setActiveSource(next);
    const nextYears = next === "demo" ? DEMO_OPTIONS.years : verifiedOptions.years;
    setFilters(defaultTrendFilters(nextYears, filters.measureType));
    setHiddenSeriesIds([]);
  }

  function handleToggleSeries(id: string) {
    setHiddenSeriesIds((prev) => {
      const next = prev.includes(id)
        ? prev.filter((item) => item !== id)
        : [...prev, id];
      return resolveHiddenSeriesIds(
        trendSeries.map((s) => s.id),
        next
      );
    });
  }

  function handleModeChange(nextMode: MeasureType) {
    setFilters((prev) => ({ ...prev, measureType: nextMode }));
    setHiddenSeriesIds([]);
  }

  function handleCompareByChange(next: CompareByDimension) {
    setCompareBy(next);
    setHiddenSeriesIds([]);
  }

  function handleReset() {
    setFilters((prev) =>
      defaultTrendFilters(activeOptions.years, prev.measureType)
    );
    setHiddenSeriesIds([]);
  }

  const hasFilters = Boolean(
    filters.region ||
      (compareBy === "organism" ? filters.antibiotic : filters.organism) ||
      filters.yearStart !== minYear ||
      filters.yearEnd !== maxYear
  );

  const chartCaption = `${isDemo ? "Synthetic" : "Verified published"} longitudinal ${modeMeta.label} comparison by ${compareBy} (${filters.yearStart}–${filters.yearEnd}). Missing or zero-denominator years appear as broken line gaps rather than 0%.`;

  return (
    <div className="space-y-6">
      <DataSourceBanner
        activeSource={activeSource}
        onSourceChange={handleSourceChange}
        liveData={liveData}
        routeLabel="Trend Analysis"
      />

      {/* Controls */}
      <section
        aria-label="Trend comparison controls"
        className="space-y-4 rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
      >
        <MeasurementModeSelector
          value={filters.measureType}
          onChange={handleModeChange}
          counts={modeCounts}
        />

        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-[1.15fr_1fr_1fr_0.9fr]">
          <div>
            <span
              id="trends-compare-label"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Compare Series By
            </span>
            <div
              role="radiogroup"
              aria-labelledby="trends-compare-label"
              className="grid h-9 grid-cols-2 gap-1 rounded-lg border border-border bg-background/60 p-1"
            >
              {(["organism", "antibiotic"] as const).map((dim) => {
                const active = compareBy === dim;
                return (
                  <button
                    key={dim}
                    type="button"
                    role="radio"
                    aria-checked={active}
                    onClick={() => handleCompareByChange(dim)}
                    className={cn(
                      "rounded-md text-xs font-medium transition-colors",
                      active
                        ? "bg-surface text-forest shadow-[0_1px_2px_0_rgba(20,83,45,0.08)]"
                        : "text-foreground/65 hover:text-forest"
                    )}
                  >
                    {dim === "organism" ? "Organisms" : "Antibiotics"}
                  </button>
                );
              })}
            </div>
          </div>

          {compareBy === "organism" ? (
            <div>
              <label
                htmlFor="trends-scope-antibiotic"
                className="mb-1.5 block text-xs font-medium text-foreground/75"
              >
                Scope to Antibiotic
              </label>
              <select
                id="trends-scope-antibiotic"
                value={filters.antibiotic}
                onChange={(event) =>
                  setFilters((prev) => ({
                    ...prev,
                    antibiotic: event.target.value,
                  }))
                }
                className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
              >
                <option value="">All antibiotics (pooled)</option>
                {activeOptions.antibiotics.map((abx) => (
                  <option key={abx} value={abx}>
                    {abx} ({optionCounts.antibiotics[abx] ?? 0})
                  </option>
                ))}
              </select>
            </div>
          ) : (
            <div>
              <label
                htmlFor="trends-scope-organism"
                className="mb-1.5 block text-xs font-medium text-foreground/75"
              >
                Scope to Organism
              </label>
              <select
                id="trends-scope-organism"
                value={filters.organism}
                onChange={(event) =>
                  setFilters((prev) => ({
                    ...prev,
                    organism: event.target.value,
                  }))
                }
                className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
              >
                <option value="">All organisms (pooled)</option>
                {activeOptions.organisms.map((org) => (
                  <option key={org} value={org}>
                    {org} ({optionCounts.organisms[org] ?? 0})
                  </option>
                ))}
              </select>
            </div>
          )}

          <div>
            <label
              htmlFor="trends-region"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Region
            </label>
            <select
              id="trends-region"
              value={filters.region}
              onChange={(event) =>
                setFilters((prev) => ({ ...prev, region: event.target.value }))
              }
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All regions</option>
              {activeOptions.regions.map((region) => (
                <option key={region} value={region}>
                  {region} ({optionCounts.regions[region] ?? 0})
                </option>
              ))}
            </select>
          </div>

          <div>
            <span className="mb-1.5 block text-xs font-medium text-foreground/75">
              Time Window
            </span>
            <div className="flex h-9 items-center gap-1.5">
              <select
                aria-label="Start year"
                disabled={!hasYears}
                value={hasYears ? filters.yearStart : ""}
                onChange={(event) => {
                  const next = Number(event.target.value);
                  setFilters((prev) => ({
                    ...prev,
                    yearStart: next,
                    yearEnd: Math.max(next, prev.yearEnd),
                  }));
                }}
                className="h-9 w-full rounded-lg border border-border bg-surface px-2 text-xs text-foreground tabular-nums disabled:opacity-60"
              >
                {hasYears ? (
                  yearList.map((y) => (
                    <option key={y} value={y}>
                      {y}
                    </option>
                  ))
                ) : (
                  <option value="">—</option>
                )}
              </select>
              <span className="text-xs text-foreground/50">–</span>
              <select
                aria-label="End year"
                disabled={!hasYears}
                value={hasYears ? filters.yearEnd : ""}
                onChange={(event) => {
                  const next = Number(event.target.value);
                  setFilters((prev) => ({
                    ...prev,
                    yearEnd: next,
                    yearStart: Math.min(next, prev.yearStart),
                  }));
                }}
                className="h-9 w-full rounded-lg border border-border bg-surface px-2 text-xs text-foreground tabular-nums disabled:opacity-60"
              >
                {hasYears ? (
                  yearList.map((y) => (
                    <option key={y} value={y}>
                      {y}
                    </option>
                  ))
                ) : (
                  <option value="">—</option>
                )}
              </select>
            </div>
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-3 border-t border-border pt-3">
          <div className="text-xs text-foreground/65">
            {compareBy === "organism"
              ? "Tip: Switch to Susceptible (S) mode to see the intentional 2022 missing-year gap on Demo Organism Gamma."
              : "Tip: Scope to one organism to inspect how each synthetic antibiotic trajectory diverges over time."}
          </div>
          {hasFilters || resolvedHiddenIds.length > 0 ? (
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
      </section>

      {/* Summary KPIs */}
      <section aria-label="Trend comparison summary">
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
          <MetricCard
            label="Compared Series"
            value={verifiedNotReady ? null : trendSeries.length.toString()}
            icon={<TrendingUp className="h-4 w-4" />}
            note={
              compareBy === "organism"
                ? `Distinct ${sourceNoun} organisms`
                : `Distinct ${sourceNoun} antibiotics`
            }
          />
          <MetricCard
            label="Valid Tested ASTs"
            value={
              verifiedNotReady || summary.astCount === 0
                ? "—"
                : summary.astCount.toLocaleString("en-US")
            }
            icon={<Database className="h-4 w-4" />}
            note="Not unique patient isolates"
          />
          <MetricCard
            label={modeMeta.weightedLabel}
            value={
              !verifiedNotReady && summary.weightedPct !== null
                ? `${summary.weightedPct.toFixed(1)}%`
                : "—"
            }
            icon={<Activity className="h-4 w-4" />}
            note={`sum(n) / sum(N) × 100${isDemo ? " (demo)" : ""}`}
          />
          <MetricCard
            label="Small n / Invalid N"
            value={
              verifiedNotReady
                ? "—"
                : `${summary.smallSampleRows} / ${summary.nullOrInvalidRows}`
            }
            icon={<AlertTriangle className="h-4 w-4" />}
            note="n < 30 flagged; null/zero excluded"
          />
        </div>
      </section>

      {/* Export & Citation Tools */}
      <ResearchExportPanel
        viewSlug="trends"
        metadata={exportMetadata}
        disabled={visibleSeries.length === 0}
        onBuildCsv={(meta) => formatTrendSeriesCsv(visibleSeries, meta)}
        onBuildJson={(meta) => formatTrendSeriesJson(visibleSeries, meta)}
      />

      {/* Main comparison chart */}
      {!isDemo && liveData.status === "unavailable" ? (
        <ErrorState
          title="Verified published trend data is unavailable"
          description={liveData.message}
          retryLabel="Switch to Synthetic Demo"
          onRetry={() => handleSourceChange("demo")}
        />
      ) : !isDemo && liveData.status === "empty" ? (
        <EmptyState
          icon={<Database className="h-6 w-6" />}
          statusLabel="0 Published Observations"
          title="No verified published observations exist yet"
          description={liveData.message}
          action={
            <button
              type="button"
              onClick={() => handleSourceChange("demo")}
              className="inline-flex items-center rounded-lg bg-primary px-4 py-2 text-xs font-medium text-white transition-colors hover:bg-forest"
            >
              Switch to Synthetic Demo
            </button>
          }
        />
      ) : (
      <SectionCard
        title={`Longitudinal ${modeMeta.label} Comparison by ${compareBy === "organism" ? "Organism" : "Antibiotic"}`}
        description="Toggle legend pills to isolate trajectories. Missing years and zero denominators emit honest gaps."
      >
        {trendSeries.length === 0 ? (
          <EmptyState
            icon={<TrendingUp className="h-6 w-6" />}
            statusLabel={
              modeCounts[filters.measureType] === 0
                ? "Empty Measurement Mode"
                : "No Matching Data"
            }
            title={
              modeCounts[filters.measureType] === 0
                ? `No ${sourceNoun} ${modeMeta.label} series available`
                : "No observations match the selected trend filters"
            }
            description={
              modeCounts[filters.measureType] === 0
                ? `This ${sourceNoun} mode currently contains zero observations so empty modes never borrow R, S, I, or NS data.`
                : "Adjust the time window, region, or scope filter to display trajectories."
            }
            action={
              modeCounts[filters.measureType] === 0 ? (
                <button
                  type="button"
                  onClick={() => handleModeChange("resistant")}
                  className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-xs font-medium text-forest transition-colors hover:bg-background"
                >
                  Switch to Resistant (R)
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
        ) : (
          <ResistanceTrendChart
            measureType={filters.measureType}
            series={trendSeries}
            hiddenSeriesIds={resolvedHiddenIds}
            onToggleSeries={handleToggleSeries}
            caption={chartCaption}
          />
        )}
      </SectionCard>
      )}

      {/* Year-by-year exact values table */}
      {!verifiedNotReady && trendSeries.length > 0 ? (
        <SectionCard
          title={`Year-by-Year Weighted Values${isDemo ? " (Demo)" : ""}`}
          description={`Exact ${modeMeta.shortLabel} values, AST denominators (n/N), and small-sample indicators backing the chart above.`}
        >
          <div className="w-full overflow-x-auto rounded-lg border border-border">
            <table className="w-full min-w-[580px] border-collapse text-left text-xs">
              <caption className="sr-only">
                Year-by-year weighted {modeMeta.label} values by {compareBy}
              </caption>
              <thead className="border-b border-border bg-background/80 font-semibold uppercase tracking-[0.04em] text-foreground/70">
                <tr>
                  <th scope="col" className="whitespace-nowrap px-4 py-3">
                    {compareBy === "organism" ? "Organism" : "Antibiotic"}
                  </th>
                  {years.map((year) => (
                    <th
                      key={year}
                      scope="col"
                      className="whitespace-nowrap px-3 py-3 text-right tabular-nums"
                    >
                      {year}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody className="divide-y divide-border">
                {trendSeries.map((series) => {
                  const isHidden = resolvedHiddenIds.includes(series.id);
                  return (
                    <tr
                      key={series.id}
                      className={cn(
                        "transition-colors hover:bg-background/50",
                        isHidden && "opacity-45"
                      )}
                    >
                      <th
                        scope="row"
                        className="whitespace-nowrap px-4 py-2.5 font-medium text-forest"
                      >
                        <span className="inline-flex items-center gap-2">
                          <span
                            className="h-2.5 w-2.5 shrink-0 rounded-full"
                            style={{ backgroundColor: series.color }}
                            aria-hidden="true"
                          />
                          <span>{series.label}</span>
                        </span>
                      </th>
                      {years.map((year) => {
                        const pt = series.points.find((p) => p.year === year);
                        return (
                          <td
                            key={year}
                            className="whitespace-nowrap px-3 py-2.5 text-right font-mono tabular-nums"
                          >
                            {!pt || pt.pct === null ? (
                              <span
                                className="text-foreground/50"
                                title="Missing year or zero/null denominator"
                              >
                                —
                              </span>
                            ) : (
                              <div className="inline-flex flex-col items-end">
                                <span className="font-semibold text-forest">
                                  {pt.pct.toFixed(1)}%
                                </span>
                                <span className="text-[10px] font-normal text-foreground/60">
                                  {pt.numeratorCount}/{pt.astCount}
                                  {pt.smallSampleRows > 0 ? " *" : ""}
                                </span>
                              </div>
                            )}
                          </td>
                        );
                      })}
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
          <p className="mt-2.5 text-[11px] text-foreground/60">
            Cells marked with <code className="font-mono">*</code> include one or
            more synthetic rows with denominator n &lt; 30. Dashes (—) indicate
            missing years or zero/null denominators (never coerced to 0%).
          </p>
        </SectionCard>
      ) : null}
    </div>
  );
}
