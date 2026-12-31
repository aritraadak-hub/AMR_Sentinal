"use client";

import { useMemo, useState } from "react";
import {
  Activity,
  AlertTriangle,
  BarChart3,
  BookOpen,
  Database,
  FlaskConical,
  Microscope,
} from "lucide-react";
import {
  DashboardFilterBar,
  type DashboardPreviewMode,
} from "@/components/dashboard/DashboardFilterBar";
import { HorizontalBarChart } from "@/components/dashboard/HorizontalBarChart";
import { ResistanceTrendChart } from "@/components/dashboard/ResistanceTrendChart";
import { ResearchExportPanel } from "@/components/export/ResearchExportPanel";
import { DataSourceBanner } from "@/components/surveillance/DataSourceBanner";
import { DataTable, type DataTableColumn } from "@/components/ui/DataTable";
import { EmptyState } from "@/components/ui/EmptyState";
import { ErrorState } from "@/components/ui/ErrorState";
import { LoadingState } from "@/components/ui/LoadingState";
import { MetricCard } from "@/components/ui/MetricCard";
import { SectionCard } from "@/components/ui/SectionCard";
import {
  DEMO_ANTIBIOTICS,
  DEMO_OBSERVATIONS,
  DEMO_ORGANISMS,
  DEMO_REGIONS,
  DEMO_YEARS,
  MEASURE_MODE_META,
  aggregateByAntibiotic,
  aggregateByOrganism,
  aggregateByRegion,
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
import {
  formatObservationsCsv,
  formatObservationsJson,
  type ExportMetadata,
} from "@/lib/export/research-export";
import {
  deriveFilterOptions,
  getInitialDataSourceMode,
  toSurveillanceRecords,
  type ActiveDataSourceMode,
  type PublishedSurveillancePayload,
} from "@/lib/surveillance/types";

interface DashboardWorkspaceProps {
  liveData: PublishedSurveillancePayload;
}

const DEMO_OPTIONS = {
  years: [...DEMO_YEARS],
  regions: [...DEMO_REGIONS],
  organisms: [...DEMO_ORGANISMS],
  antibiotics: [...DEMO_ANTIBIOTICS],
};

function defaultFiltersForYears(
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

export function DashboardWorkspace({ liveData }: DashboardWorkspaceProps) {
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
  const sourceSuffix = isDemo ? " (Demo)" : "";
  const sourceNoun = isDemo ? "synthetic" : "verified";

  const [filters, setFilters] = useState<DashboardFilters>(() =>
    defaultFiltersForYears(
      getInitialDataSourceMode() === "demo"
        ? DEMO_OPTIONS.years
        : verifiedOptions.years,
      "resistant"
    )
  );
  const [previewMode, setPreviewMode] = useState<DashboardPreviewMode>("demo");
  const [hiddenSeriesIds, setHiddenSeriesIds] = useState<string[]>([]);

  const modeMeta = MEASURE_MODE_META[filters.measureType];
  const modeCounts = useMemo(
    () => countByMeasureType(activeRecords),
    [activeRecords]
  );
  const modeTotalCount = modeCounts[filters.measureType];
  const optionCounts = useMemo(
    () => getFilterOptionCounts(activeRecords, filters.measureType),
    [activeRecords, filters.measureType]
  );

  const filtered = useMemo(
    () => filterDemoObservations(activeRecords, filters),
    [activeRecords, filters]
  );

  const summary = useMemo(() => computeWeightedSummary(filtered), [filtered]);
  const organismAgg = useMemo(() => aggregateByOrganism(filtered), [filtered]);
  const antibioticAgg = useMemo(
    () => aggregateByAntibiotic(filtered),
    [filtered]
  );
  const regionAgg = useMemo(() => aggregateByRegion(filtered), [filtered]);
  const trendSeries = useMemo(
    () => aggregateTrendByOrganism(filtered, filters.measureType),
    [filtered, filters.measureType]
  );

  const effectiveHiddenIds = useMemo(
    () =>
      resolveHiddenSeriesIds(
        trendSeries.map((s) => s.id),
        hiddenSeriesIds
      ),
    [hiddenSeriesIds, trendSeries]
  );

  const regionColumns: DataTableColumn[] = useMemo(
    () => [
      { key: "region", label: isDemo ? "Demo Region" : "Region" },
      { key: "observations", label: isDemo ? "Demo Obs." : "Observations", align: "right" },
      { key: "asts", label: isDemo ? "ASTs (Demo)" : "ASTs Tested", align: "right" },
      {
        key: "numerator",
        label: `${modeMeta.numeratorLabel}${sourceSuffix}`,
        align: "right",
      },
      {
        key: "weightedPct",
        label: `${modeMeta.weightedLabel}${sourceSuffix}`,
        align: "right",
      },
    ],
    [isDemo, modeMeta, sourceSuffix]
  );

  const verifiedNotReady = !isDemo && liveData.status !== "ready";
  const showUnavailableMetrics =
    verifiedNotReady || previewMode !== "demo" || filtered.length === 0;

  const exportMetadata = useMemo<ExportMetadata>(
    () => ({
      viewName: "Global Dashboard",
      syntheticDemo: isDemo,
      measureType: filters.measureType,
      measureCode: modeMeta.shortCode,
      measureLabel: modeMeta.label,
      filters: {
        region: filters.region || undefined,
        organism: filters.organism || undefined,
        antibiotic: filters.antibiotic || undefined,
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
    [filters, isDemo, modeMeta.label, modeMeta.shortCode, summary]
  );

  function handleSourceChange(next: ActiveDataSourceMode) {
    setActiveSource(next);
    const nextYears = next === "demo" ? DEMO_OPTIONS.years : verifiedOptions.years;
    setFilters(defaultFiltersForYears(nextYears, filters.measureType));
    setHiddenSeriesIds([]);
    setPreviewMode("demo");
  }

  function handleMeasureTypeChange(nextMode: MeasureType) {
    setFilters((prev) => ({ ...prev, measureType: nextMode }));
    setHiddenSeriesIds([]);
    if (previewMode === "empty") setPreviewMode("demo");
  }

  function handleFiltersChange(next: DashboardFilters) {
    setFilters(next);
    if (previewMode === "empty") setPreviewMode("demo");
    if (next.organism !== filters.organism) {
      setHiddenSeriesIds([]);
    }
  }

  function handleToggleSeries(id: string) {
    setHiddenSeriesIds((prev) =>
      prev.includes(id) ? prev.filter((item) => item !== id) : [...prev, id]
    );
  }

  function resetAll() {
    setFilters(defaultFiltersForYears(activeOptions.years, filters.measureType));
    setHiddenSeriesIds([]);
    setPreviewMode("demo");
  }

  return (
    <div className="space-y-6">
      <DataSourceBanner
        activeSource={activeSource}
        onSourceChange={handleSourceChange}
        liveData={liveData}
        routeLabel="Global Dashboard"
      />

      {/* Mode selector + Filters */}
      <DashboardFilterBar
        filters={filters}
        onChange={handleFiltersChange}
        onMeasureTypeChange={handleMeasureTypeChange}
        modeCounts={modeCounts}
        optionCounts={optionCounts}
        onReset={resetAll}
        previewMode={previewMode}
        onPreviewModeChange={setPreviewMode}
        matchCount={filtered.length}
        modeTotalCount={modeTotalCount}
        options={activeOptions}
        isSyntheticDemo={isDemo}
      />

      {/* Mode-aware KPI strip */}
      <section aria-labelledby="kpi-heading" className="space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2
            id="kpi-heading"
            className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
          >
            {modeMeta.label} Summary ({isDemo ? "Synthetic Demo" : "Verified Published"})
          </h2>
          {!showUnavailableMetrics &&
          (summary.smallSampleRows > 0 || summary.nullOrInvalidRows > 0) ? (
            <div className="flex flex-wrap items-center gap-2 text-xs">
              {summary.smallSampleRows > 0 ? (
                <span className="inline-flex items-center gap-1 rounded-full border border-amber-300 bg-amber-50 px-2.5 py-0.5 font-medium text-amber-900">
                  <AlertTriangle className="h-3 w-3" aria-hidden="true" />
                  {summary.smallSampleRows} small-sample row
                  {summary.smallSampleRows === 1 ? "" : "s"} (n &lt; 30)
                </span>
              ) : null}
              {summary.nullOrInvalidRows > 0 ? (
                <span className="inline-flex items-center rounded-full border border-border bg-background px-2.5 py-0.5 font-medium text-foreground/75">
                  {summary.nullOrInvalidRows} null/zero-denominator row
                  {summary.nullOrInvalidRows === 1 ? "" : "s"} excluded from %
                </span>
              ) : null}
            </div>
          ) : null}
        </div>

        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
          <MetricCard
            label={`${modeMeta.shortCode} Observations`}
            value={
              showUnavailableMetrics
                ? null
                : summary.observationCount.toLocaleString("en-US")
            }
            icon={<Activity className="h-4 w-4" />}
            note={
              showUnavailableMetrics
                ? "Unavailable in current view state"
                : `${filters.yearStart}–${filters.yearEnd} ${sourceNoun} ${modeMeta.shortCode} rows`
            }
          />
          <MetricCard
            label={`ASTs Tested${sourceSuffix}`}
            value={
              showUnavailableMetrics ? null : summary.astCount.toLocaleString("en-US")
            }
            icon={<FlaskConical className="h-4 w-4" />}
            note={
              showUnavailableMetrics
                ? "Unavailable in current view state"
                : "Valid susceptibility tests — not unique isolates"
            }
          />
          <MetricCard
            label={`${modeMeta.weightedLabel}${sourceSuffix}`}
            value={
              showUnavailableMetrics || summary.weightedPct === null
                ? null
                : `${summary.weightedPct.toFixed(1)}%`
            }
            icon={<BarChart3 className="h-4 w-4" />}
            note={
              showUnavailableMetrics
                ? "Unavailable in current view state"
                : summary.weightedPct === null
                ? "Zero/missing denominator — shown as —"
                : `Pooled Σ ${modeMeta.shortCode} / Σ ASTs × 100`
            }
          />
          <MetricCard
            label="Unique Isolates"
            value={null}
            icon={<Microscope className="h-4 w-4" />}
            note="Unavailable — aggregate data is not deduplicated"
          />
        </div>
      </section>

      {/* Export & Citation Tools */}
      <ResearchExportPanel
        viewSlug="dashboard"
        metadata={exportMetadata}
        disabled={showUnavailableMetrics}
        onBuildCsv={(meta) => formatObservationsCsv(filtered, meta)}
        onBuildJson={(meta) => formatObservationsJson(filtered, meta)}
      />

      {/* Main state-driven visualization area */}
      {!isDemo && liveData.status === "unavailable" && previewMode === "demo" ? (
        <ErrorState
          title="Verified published observations are unavailable"
          description={liveData.message}
          retryLabel="Switch to Synthetic Demo"
          onRetry={() => handleSourceChange("demo")}
        />
      ) : !isDemo && liveData.status === "empty" && previewMode === "demo" ? (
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
      ) : previewMode === "loading" ? (
        <div className="grid grid-cols-1 gap-6">
          <LoadingState
            label={`Loading ${sourceNoun} ${modeMeta.label} preview...`}
            rows={5}
          />
          <div className="grid grid-cols-1 gap-6 xl:grid-cols-2">
            <LoadingState label="Preparing organism summary..." rows={4} />
            <LoadingState label="Preparing antibiotic summary..." rows={4} />
          </div>
        </div>
      ) : previewMode === "error" ? (
        <ErrorState
          title="Dashboard preview error state"
          description="Demonstrates how failed surveillance queries will surface gracefully to researchers without altering underlying data."
          retryLabel="Return to Active Data"
          onRetry={() => setPreviewMode("demo")}
        />
      ) : previewMode === "empty" || filtered.length === 0 ? (
        <EmptyState
          icon={<BarChart3 className="h-6 w-6" />}
          statusLabel={
            modeTotalCount === 0
              ? `No ${modeMeta.label} Data`
              : "Empty State Preview"
          }
          title={
            modeTotalCount === 0
              ? `No ${modeMeta.label} observations available`
              : previewMode === "empty"
              ? "No surveillance data connected"
              : `No ${sourceNoun} ${modeMeta.shortCode} records match your filters`
          }
          description={
            modeTotalCount === 0
              ? `This ${sourceNoun} mode currently contains zero observations. AMR Sentinel never substitutes or derives ${modeMeta.shortCode} values from other measurement modes.`
              : previewMode === "empty"
              ? "This empty state previews how the dashboard appears before verified datasets are published. Staged observations remain unpublished until approved under Gate G4."
              : `Adjust the region, year range, organism, or antibiotic filters to inspect ${sourceNoun} observations.`
          }
          action={
            modeTotalCount === 0 ? (
              <button
                type="button"
                onClick={() => handleMeasureTypeChange("resistant")}
                className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-xs font-medium text-forest transition-colors hover:bg-light-green/50"
              >
                Switch to Resistant (R)
              </button>
            ) : (
              <button
                type="button"
                onClick={resetAll}
                className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-xs font-medium text-forest transition-colors hover:bg-light-green/50"
              >
                Clear filters (keep {modeMeta.shortLabel})
              </button>
            )
          }
        />
      ) : (
        <>
          <SectionCard
            title={`${isDemo ? "Synthetic " : "Verified "}${modeMeta.label} Trend Over Time (${modeMeta.shortLabel}${sourceSuffix})`}
            description={modeMeta.description}
          >
            <ResistanceTrendChart
              measureType={filters.measureType}
              series={trendSeries}
              hiddenSeriesIds={effectiveHiddenIds}
              onToggleSeries={handleToggleSeries}
              caption={`Figure 1 (${isDemo ? "Synthetic Demo" : "Verified Published"}). Pooled weighted ${modeMeta.label} percentage (Σ numerator / Σ ASTs × 100) by organism, ${filters.yearStart}–${filters.yearEnd}. Missing years and zero denominators render as gaps (—).${isDemo ? " Not real surveillance data." : ""}`}
            />
          </SectionCard>

          <div className="grid grid-cols-1 gap-6 xl:grid-cols-2">
            <SectionCard
              title={`Organism Distribution — ${modeMeta.label}${sourceSuffix}`}
              description={`Pooled weighted ${modeMeta.shortLabel} grouped by organism.`}
            >
              <HorizontalBarChart
                items={organismAgg}
                barColorClass={modeMeta.barColorClass}
                unitLabel={isDemo ? modeMeta.unitLabel : modeMeta.shortLabel}
                caption={`Figure 2 (${isDemo ? "Synthetic Demo" : "Verified Published"}). ${modeMeta.weightedLabel} = Σ ${modeMeta.numeratorLabel.toLowerCase()} / Σ ASTs × 100. Denominators reflect susceptibility tests, not unique isolates.`}
              />
            </SectionCard>

            <SectionCard
              title={`Antibiotic Distribution — ${modeMeta.label}${sourceSuffix}`}
              description={`Pooled weighted ${modeMeta.shortLabel} grouped by antimicrobial agent.`}
            >
              <HorizontalBarChart
                items={antibioticAgg}
                barColorClass={modeMeta.barColorClass}
                unitLabel={isDemo ? modeMeta.unitLabel : modeMeta.shortLabel}
                caption={`Figure 3 (${isDemo ? "Synthetic Demo" : "Verified Published"}). ${modeMeta.weightedLabel} across selected regions and years. Zero/missing denominators render as —, never 0.0%.`}
              />
            </SectionCard>
          </div>

          <section aria-labelledby="region-table-heading" className="space-y-3">
            <div className="flex flex-col gap-1 sm:flex-row sm:items-center sm:justify-between">
              <h2
                id="region-table-heading"
                className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
              >
                Geographic Coverage — {modeMeta.label} ({isDemo ? "Synthetic Demo" : "Verified Published"})
              </h2>
              <p className="text-xs text-foreground/65 tabular-nums">
                {regionAgg.length} {isDemo ? "demo " : ""}region{regionAgg.length === 1 ? "" : "s"} shown
              </p>
            </div>
            <DataTable
              caption={`${isDemo ? "Synthetic" : "Verified published"} regional summary of ${modeMeta.label} observations`}
              columns={regionColumns}
            >
              {regionAgg.map((row) => (
                <tr
                  key={row.label}
                  className="transition-colors hover:bg-background/60"
                >
                  <td className="whitespace-nowrap px-4 py-3 font-medium text-forest">
                    <span className="inline-flex items-center gap-1.5">
                      <span>{row.label}</span>
                      {row.smallSampleRows > 0 ? (
                        <span className="rounded border border-amber-300 bg-amber-50 px-1 py-0.5 text-[10px] font-medium text-amber-900">
                          n&lt;30
                        </span>
                      ) : null}
                    </span>
                  </td>
                  <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs text-foreground tabular-nums">
                    {row.observationCount.toLocaleString("en-US")}
                  </td>
                  <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs text-foreground tabular-nums">
                    {row.astCount.toLocaleString("en-US")}
                  </td>
                  <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs text-foreground tabular-nums">
                    {row.astCount > 0
                      ? row.numeratorCount.toLocaleString("en-US")
                      : "—"}
                  </td>
                  <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs font-semibold text-forest tabular-nums">
                    {row.weightedPct === null
                      ? "—"
                      : `${row.weightedPct.toFixed(1)}%`}
                  </td>
                </tr>
              ))}
            </DataTable>
          </section>

          <SectionCard
            title="Scientific Methodology & Metric Definitions"
            description="Calculation rules enforced across all four isolated measurement modes."
          >
            <dl className="grid grid-cols-1 gap-4 text-xs leading-relaxed text-foreground/80 md:grid-cols-2">
              <div className="rounded-lg border border-border bg-background/50 p-3.5">
                <dt className="flex items-center gap-1.5 font-semibold text-forest">
                  <BookOpen className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
                  Weighted Percentage Formula
                </dt>
                <dd className="mt-1.5">
                  Computed strictly within the selected measurement mode as{" "}
                  <code className="rounded bg-surface px-1.5 py-0.5 font-mono text-[11px] text-forest">
                    sum(numerator) / sum(tested) × 100
                  </code>
                  , never an unweighted average of row percentages.
                </dd>
              </div>
              <div className="rounded-lg border border-border bg-background/50 p-3.5">
                <dt className="font-semibold text-forest">
                  Observations vs. ASTs vs. Unique Isolates
                </dt>
                <dd className="mt-1.5">
                  <strong>Observations</strong> count aggregate rows;{" "}
                  <strong>ASTs</strong> sum valid susceptibility test
                  denominators. <strong>Unique Isolates</strong> remains{" "}
                  <span className="font-mono font-semibold text-forest">—</span>{" "}
                  unless deduplicated at source.
                </dd>
              </div>
              <div className="rounded-lg border border-border bg-background/50 p-3.5">
                <dt className="font-semibold text-forest">
                  Zero Denominators &amp; Small Samples
                </dt>
                <dd className="mt-1.5">
                  Missing or zero denominators render as{" "}
                  <span className="font-mono font-semibold text-forest">—</span>{" "}
                  (with broken trend-line gaps), never{" "}
                  <code className="font-mono text-[11px]">0.0%</code>. Rows with{" "}
                  <code className="font-mono text-[11px]">n &lt; 30</code> are
                  preserved and explicitly flagged.
                </dd>
              </div>
              <div className="rounded-lg border border-border bg-background/50 p-3.5">
                <dt className="font-semibold text-forest">
                  Strict Polarity Isolation
                </dt>
                <dd className="mt-1.5">
                  <code className="font-mono text-[11px]">R</code>,{" "}
                  <code className="font-mono text-[11px]">S</code>,{" "}
                  <code className="font-mono text-[11px]">I</code>, and{" "}
                  <code className="font-mono text-[11px]">NS</code> are never
                  combined in one denominator, and resistance is never derived
                  as <code className="font-mono text-[11px]">100 − % S</code>.
                </dd>
              </div>
            </dl>
          </SectionCard>
        </>
      )}
    </div>
  );
}
