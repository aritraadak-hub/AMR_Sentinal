"use client";

import { useMemo, useState } from "react";
import {
  Activity,
  AlertTriangle,
  BarChart3,
  BookOpen,
  FlaskConical,
  Info,
  Microscope,
} from "lucide-react";
import {
  DashboardFilterBar,
  type DashboardPreviewMode,
} from "@/components/dashboard/DashboardFilterBar";
import { HorizontalBarChart } from "@/components/dashboard/HorizontalBarChart";
import { ResistanceTrendChart } from "@/components/dashboard/ResistanceTrendChart";
import { ResearchExportPanel } from "@/components/export/ResearchExportPanel";
import { DataTable, type DataTableColumn } from "@/components/ui/DataTable";
import { EmptyState } from "@/components/ui/EmptyState";
import { ErrorState } from "@/components/ui/ErrorState";
import { LoadingState } from "@/components/ui/LoadingState";
import { MetricCard } from "@/components/ui/MetricCard";
import { SectionCard } from "@/components/ui/SectionCard";
import {
  DEMO_OBSERVATIONS,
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

const DEFAULT_FILTERS: DashboardFilters = resetDashboardFilters(
  DEMO_YEARS[0],
  DEMO_YEARS[4],
  "resistant"
);

export function DashboardWorkspace() {
  const [filters, setFilters] = useState<DashboardFilters>(DEFAULT_FILTERS);
  const [previewMode, setPreviewMode] = useState<DashboardPreviewMode>("demo");
  const [hiddenSeriesIds, setHiddenSeriesIds] = useState<string[]>([]);

  const modeMeta = MEASURE_MODE_META[filters.measureType];
  const modeCounts = useMemo(() => countByMeasureType(DEMO_OBSERVATIONS), []);
  const modeTotalCount = modeCounts[filters.measureType];
  const optionCounts = useMemo(
    () => getFilterOptionCounts(DEMO_OBSERVATIONS, filters.measureType),
    [filters.measureType]
  );

  const filtered = useMemo(
    () => filterDemoObservations(DEMO_OBSERVATIONS, filters),
    [filters]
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
      { key: "region", label: "Demo Region" },
      { key: "observations", label: "Demo Obs.", align: "right" },
      { key: "asts", label: "ASTs (Demo)", align: "right" },
      {
        key: "numerator",
        label: `${modeMeta.numeratorLabel} (Demo)`,
        align: "right",
      },
      {
        key: "weightedPct",
        label: `${modeMeta.weightedLabel} (Demo)`,
        align: "right",
      },
    ],
    [modeMeta]
  );

  const showUnavailableMetrics = previewMode !== "demo" || filtered.length === 0;

  const exportMetadata = useMemo<ExportMetadata>(
    () => ({
      viewName: "Global Dashboard",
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
    [filters, modeMeta.label, modeMeta.shortCode, summary]
  );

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
    setFilters(
      resetDashboardFilters(DEMO_YEARS[0], DEMO_YEARS[4], filters.measureType)
    );
    setHiddenSeriesIds([]);
    setPreviewMode("demo");
  }

  return (
    <div className="space-y-6">
      {/* Synthetic demo disclosure banner */}
      <div
        role="note"
        className="flex items-start gap-2.5 rounded-xl border border-border bg-surface px-4 py-3.5 text-xs leading-relaxed text-foreground/80 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
      >
        <Info
          className="mt-0.5 h-4 w-4 shrink-0 text-primary"
          aria-hidden="true"
        />
        <p>
          <strong className="font-semibold text-forest">
            Synthetic Demonstration Data Only — Not Real Scientific Findings.
          </strong>{" "}
          Resistant (R), Susceptible (S), Intermediate (I), and Non-susceptible
          (NS) modes use independent placeholder fixtures. No live database
          queries are executed, and all 164 verified 2023 pilot observations
          remain staged, pending, and unpublished in Supabase.
        </p>
      </div>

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
      />

      {/* Mode-aware KPI strip */}
      <section aria-labelledby="kpi-heading" className="space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2
            id="kpi-heading"
            className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
          >
            {modeMeta.label} Summary (Synthetic Demo)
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
                : summary.observationCount.toLocaleString()
            }
            icon={<Activity className="h-4 w-4" />}
            note={
              showUnavailableMetrics
                ? "Unavailable in current view state"
                : `${filters.yearStart}–${filters.yearEnd} synthetic ${modeMeta.shortCode} rows`
            }
          />
          <MetricCard
            label="ASTs Tested (Demo)"
            value={
              showUnavailableMetrics ? null : summary.astCount.toLocaleString()
            }
            icon={<FlaskConical className="h-4 w-4" />}
            note={
              showUnavailableMetrics
                ? "Unavailable in current view state"
                : "Valid susceptibility tests — not unique isolates"
            }
          />
          <MetricCard
            label={`${modeMeta.weightedLabel} (Demo)`}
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
      {previewMode === "loading" ? (
        <div className="grid grid-cols-1 gap-6">
          <LoadingState
            label={`Loading synthetic ${modeMeta.label} preview...`}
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
          retryLabel="Return to Demo Data"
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
              : `No synthetic ${modeMeta.shortCode} records match your filters`
          }
          description={
            modeTotalCount === 0
              ? `This synthetic mode intentionally contains zero observations to verify graceful empty-mode handling. AMR Sentinel never substitutes or derives ${modeMeta.shortCode} values from other measurement modes.`
              : previewMode === "empty"
              ? "This empty state previews how the dashboard appears before verified datasets are published. Real pilot records (164 rows) remain unpublished."
              : "Adjust the region, year range, organism, or antibiotic filters to inspect synthetic demonstration data."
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
            title={`Synthetic ${modeMeta.label} Trend Over Time (${modeMeta.shortLabel} Demo)`}
            description={modeMeta.description}
          >
            <ResistanceTrendChart
              measureType={filters.measureType}
              series={trendSeries}
              hiddenSeriesIds={effectiveHiddenIds}
              onToggleSeries={handleToggleSeries}
              caption={`Figure 1 (Synthetic Demo). Pooled weighted ${modeMeta.label} percentage (Σ numerator / Σ ASTs × 100) by demo organism, ${filters.yearStart}–${filters.yearEnd}. Missing years and zero denominators render as gaps (—). Not real surveillance data.`}
            />
          </SectionCard>

          <div className="grid grid-cols-1 gap-6 xl:grid-cols-2">
            <SectionCard
              title={`Organism Distribution — ${modeMeta.label} (Demo)`}
              description={`Pooled weighted ${modeMeta.shortLabel} grouped by placeholder organism.`}
            >
              <HorizontalBarChart
                items={organismAgg}
                barColorClass={modeMeta.barColorClass}
                unitLabel={modeMeta.unitLabel}
                caption={`Figure 2 (Synthetic Demo). ${modeMeta.weightedLabel} = Σ ${modeMeta.numeratorLabel.toLowerCase()} / Σ ASTs × 100. Denominators reflect susceptibility tests, not unique isolates.`}
              />
            </SectionCard>

            <SectionCard
              title={`Antibiotic Distribution — ${modeMeta.label} (Demo)`}
              description={`Pooled weighted ${modeMeta.shortLabel} grouped by placeholder antimicrobial agent.`}
            >
              <HorizontalBarChart
                items={antibioticAgg}
                barColorClass={modeMeta.barColorClass}
                unitLabel={modeMeta.unitLabel}
                caption={`Figure 3 (Synthetic Demo). ${modeMeta.weightedLabel} across selected demo regions and years. Zero/missing denominators render as —, never 0.0%.`}
              />
            </SectionCard>
          </div>

          <section aria-labelledby="region-table-heading" className="space-y-3">
            <div className="flex flex-col gap-1 sm:flex-row sm:items-center sm:justify-between">
              <h2
                id="region-table-heading"
                className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
              >
                Geographic Coverage — {modeMeta.label} (Synthetic Demo)
              </h2>
              <p className="text-xs text-foreground/65 tabular-nums">
                {regionAgg.length} demo region{regionAgg.length === 1 ? "" : "s"} shown
              </p>
            </div>
            <DataTable
              caption={`Synthetic regional summary of ${modeMeta.label} demonstration observations`}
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
                    {row.observationCount.toLocaleString()}
                  </td>
                  <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs text-foreground tabular-nums">
                    {row.astCount.toLocaleString()}
                  </td>
                  <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs text-foreground tabular-nums">
                    {row.astCount > 0
                      ? row.numeratorCount.toLocaleString()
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
