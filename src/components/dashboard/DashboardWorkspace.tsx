"use client";

import { useMemo, useState } from "react";
import {
  Activity,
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
import { DataTable, type DataTableColumn } from "@/components/ui/DataTable";
import { EmptyState } from "@/components/ui/EmptyState";
import { ErrorState } from "@/components/ui/ErrorState";
import { LoadingState } from "@/components/ui/LoadingState";
import { MetricCard } from "@/components/ui/MetricCard";
import { SectionCard } from "@/components/ui/SectionCard";
import {
  DEMO_OBSERVATIONS,
  DEMO_YEARS,
  aggregateByAntibiotic,
  aggregateByOrganism,
  aggregateByRegion,
  aggregateTrendByOrganism,
  computeWeightedSummary,
  filterDemoObservations,
  resetDashboardFilters,
  resolveHiddenSeriesIds,
  type DashboardFilters,
} from "@/lib/mock/dashboard-demo";

const DEFAULT_FILTERS: DashboardFilters = resetDashboardFilters(
  DEMO_YEARS[0],
  DEMO_YEARS[4]
);

const REGION_COLUMNS: DataTableColumn[] = [
  { key: "region", label: "Demo Region" },
  { key: "observations", label: "Demo Obs.", align: "right" },
  { key: "asts", label: "ASTs (Demo)", align: "right" },
  { key: "resistant", label: "Resistant ASTs (Demo)", align: "right" },
  { key: "weightedPct", label: "Weighted % R (Demo)", align: "right" },
];

export function DashboardWorkspace() {
  const [filters, setFilters] = useState<DashboardFilters>(DEFAULT_FILTERS);
  const [previewMode, setPreviewMode] = useState<DashboardPreviewMode>("demo");
  const [hiddenSeriesIds, setHiddenSeriesIds] = useState<string[]>([]);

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
    () => aggregateTrendByOrganism(filtered),
    [filtered]
  );

  // Never leave a filtered single-organism view blank due to stale hidden legend state
  const effectiveHiddenIds = useMemo(
    () =>
      resolveHiddenSeriesIds(
        trendSeries.map((s) => s.id),
        hiddenSeriesIds
      ),
    [hiddenSeriesIds, trendSeries]
  );

  const showUnavailableMetrics = previewMode !== "demo" || filtered.length === 0;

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
    setFilters(resetDashboardFilters(DEMO_YEARS[0], DEMO_YEARS[4]));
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
          All charts, counts, and regional labels below are deterministic
          placeholders for Phase 5.2 validation. No live database queries are
          executed, and all 164 verified 2023 pilot observations remain staged,
          pending, and unpublished in Supabase.
        </p>
      </div>

      {/* Filters & UI state switcher */}
      <DashboardFilterBar
        filters={filters}
        onChange={handleFiltersChange}
        onReset={resetAll}
        previewMode={previewMode}
        onPreviewModeChange={setPreviewMode}
        matchCount={filtered.length}
        totalCount={DEMO_OBSERVATIONS.length}
      />

      {/* Summary KPI strip — explicitly separates observations, ASTs, and unique isolates */}
      <section aria-labelledby="kpi-heading" className="space-y-3">
        <h2
          id="kpi-heading"
          className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
        >
          Surveillance Coverage Summary (Synthetic Demo)
        </h2>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
          <MetricCard
            label="Demo Observations"
            value={
              showUnavailableMetrics
                ? null
                : summary.observationCount.toLocaleString()
            }
            icon={<Activity className="h-4 w-4" />}
            note={
              showUnavailableMetrics
                ? "Unavailable in current view state"
                : `${filters.yearStart}–${filters.yearEnd} aggregate rows (synthetic)`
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
                : "Susceptibility tests — not unique isolates"
            }
          />
          <MetricCard
            label="Weighted % R (Demo)"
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
                ? "Zero denominator — shown as —"
                : "Pooled Σ resistant / Σ ASTs × 100"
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

      {/* Main state-driven visualization area */}
      {previewMode === "loading" ? (
        <div className="grid grid-cols-1 gap-6">
          <LoadingState
            label="Loading synthetic dashboard preview..."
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
          statusLabel="Empty State Preview"
          title={
            previewMode === "empty"
              ? "No surveillance data connected"
              : "No synthetic demo records match your filters"
          }
          description={
            previewMode === "empty"
              ? "This empty state previews how the dashboard appears before verified datasets are published. Real pilot records (164 rows) remain unpublished."
              : "Adjust the region, year range, organism, or antibiotic filters to inspect synthetic demonstration data."
          }
          action={
            <button
              type="button"
              onClick={resetAll}
              className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-xs font-medium text-forest transition-colors hover:bg-light-green/50"
            >
              Reset dashboard preview
            </button>
          }
        />
      ) : (
        <>
          {/* Longitudinal trend chart */}
          <SectionCard
            title="Synthetic Resistance Trend Over Time (% R Demo)"
            description="Weighted trajectory across selected years and filters. Measure polarity is isolated to synthetic resistant (R) values — never derived from susceptibility."
          >
            <ResistanceTrendChart
              series={trendSeries}
              hiddenSeriesIds={effectiveHiddenIds}
              onToggleSeries={handleToggleSeries}
              caption={`Figure 1 (Synthetic Demo). Pooled weighted percentage resistant (Σ resistant / Σ ASTs × 100) by demo organism, ${filters.yearStart}–${filters.yearEnd}. Years with zero denominators render as gaps (—). Not real surveillance data.`}
            />
          </SectionCard>

          {/* Organism & antibiotic breakdowns */}
          <div className="grid grid-cols-1 gap-6 xl:grid-cols-2">
            <SectionCard
              title="Organism Distribution (Synthetic Demo)"
              description="Pooled weighted resistant percentage grouped by placeholder organism."
            >
              <HorizontalBarChart
                items={organismAgg}
                barColorClass="bg-forest"
                caption="Figure 2 (Synthetic Demo). Weighted % resistant = Σ resistant / Σ ASTs × 100. Denominators represent susceptibility tests across included agents, not unique isolates."
              />
            </SectionCard>

            <SectionCard
              title="Antibiotic Distribution (Synthetic Demo)"
              description="Pooled weighted resistant percentage grouped by placeholder antimicrobial agent."
            >
              <HorizontalBarChart
                items={antibioticAgg}
                barColorClass="bg-primary"
                caption="Figure 3 (Synthetic Demo). Weighted % resistant across selected demo regions and years. Zero denominators render as —, never 0.0%."
              />
            </SectionCard>
          </div>

          {/* Regional coverage summary table */}
          <section aria-labelledby="region-table-heading" className="space-y-3">
            <div className="flex flex-col gap-1 sm:flex-row sm:items-center sm:justify-between">
              <h2
                id="region-table-heading"
                className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
              >
                Geographic Coverage Summary (Synthetic Demo)
              </h2>
              <p className="text-xs text-foreground/65 tabular-nums">
                {regionAgg.length} demo region{regionAgg.length === 1 ? "" : "s"} shown
              </p>
            </div>
            <DataTable
              caption="Synthetic regional summary of demonstration resistance observations"
              columns={REGION_COLUMNS}
            >
              {regionAgg.map((row) => (
                <tr
                  key={row.label}
                  className="transition-colors hover:bg-background/60"
                >
                  <td className="whitespace-nowrap px-4 py-3 font-medium text-forest">
                    {row.label}
                  </td>
                  <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs text-foreground tabular-nums">
                    {row.observationCount.toLocaleString()}
                  </td>
                  <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs text-foreground tabular-nums">
                    {row.astCount.toLocaleString()}
                  </td>
                  <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs text-foreground tabular-nums">
                    {row.resistantCount.toLocaleString()}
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

          {/* Scientific methodology & metric definition notes */}
          <SectionCard
            title="Scientific Methodology & Metric Definitions"
            description="Calculation rules enforced across dashboard summaries and future live surveillance queries."
          >
            <dl className="grid grid-cols-1 gap-4 text-xs leading-relaxed text-foreground/80 md:grid-cols-2">
              <div className="rounded-lg border border-border bg-background/50 p-3.5">
                <dt className="flex items-center gap-1.5 font-semibold text-forest">
                  <BookOpen className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
                  Weighted Resistance Percentage
                </dt>
                <dd className="mt-1.5">
                  Always pooled using{" "}
                  <code className="rounded bg-surface px-1.5 py-0.5 font-mono text-[11px] text-forest">
                    sum(resistantCount) / sum(testedCount) × 100
                  </code>
                  , never an unweighted average of row percentages. Rows with
                  zero or invalid denominators are excluded from pooling.
                </dd>
              </div>
              <div className="rounded-lg border border-border bg-background/50 p-3.5">
                <dt className="font-semibold text-forest">
                  Observations vs. ASTs vs. Unique Isolates
                </dt>
                <dd className="mt-1.5">
                  <strong>Observations</strong> count aggregate rows;{" "}
                  <strong>ASTs</strong> sum drug–organism susceptibility test
                  denominators. Because one isolate is often tested against
                  multiple agents, <strong>Unique Isolates</strong> remains{" "}
                  <span className="font-mono font-semibold text-forest">—</span>{" "}
                  unless explicitly deduplicated at source.
                </dd>
              </div>
              <div className="rounded-lg border border-border bg-background/50 p-3.5">
                <dt className="font-semibold text-forest">
                  Zero Denominators &amp; Missing Values
                </dt>
                <dd className="mt-1.5">
                  When <code className="font-mono text-[11px]">testedCount</code>{" "}
                  equals <code className="font-mono text-[11px]">0</code> or is
                  missing, percentages render as{" "}
                  <span className="font-mono font-semibold text-forest">—</span>{" "}
                  (and trend lines break cleanly) rather than displaying a
                  misleading <code className="font-mono text-[11px]">0.0%</code>.
                </dd>
              </div>
              <div className="rounded-lg border border-border bg-background/50 p-3.5">
                <dt className="font-semibold text-forest">
                  Measure Polarity Isolation
                </dt>
                <dd className="mt-1.5">
                  Future live views keep{" "}
                  <code className="font-mono text-[11px]">R</code>,{" "}
                  <code className="font-mono text-[11px]">S</code>,{" "}
                  <code className="font-mono text-[11px]">I</code>, and{" "}
                  <code className="font-mono text-[11px]">non_susceptible</code>{" "}
                  explicitly separated. Resistance is never computed as{" "}
                  <code className="font-mono text-[11px]">100 − % S</code>.
                </dd>
              </div>
            </dl>
          </SectionCard>
        </>
      )}
    </div>
  );
}
