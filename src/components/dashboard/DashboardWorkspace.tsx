"use client";

import { useMemo, useState } from "react";
import {
  Activity,
  BarChart3,
  Globe,
  Info,
  Microscope,
  Pill,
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
  filterDemoObservations,
  type DashboardFilters,
} from "@/lib/mock/dashboard-demo";

const DEFAULT_FILTERS: DashboardFilters = {
  region: "",
  organism: "",
  antibiotic: "",
  yearStart: DEMO_YEARS[0],
  yearEnd: DEMO_YEARS[4],
};

const REGION_COLUMNS: DataTableColumn[] = [
  { key: "region", label: "Demo Region" },
  { key: "observations", label: "Demo Obs.", align: "right" },
  { key: "tested", label: "Tested Isolates (Demo)", align: "right" },
  { key: "resistant", label: "Resistant Count (Demo)", align: "right" },
  { key: "meanPct", label: "Weighted % R (Demo)", align: "right" },
];

export function DashboardWorkspace() {
  const [filters, setFilters] = useState<DashboardFilters>(DEFAULT_FILTERS);
  const [previewMode, setPreviewMode] = useState<DashboardPreviewMode>("demo");

  const filtered = useMemo(
    () => filterDemoObservations(DEMO_OBSERVATIONS, filters),
    [filters]
  );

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

  const uniqueRegions = regionAgg.length;
  const uniqueOrganisms = organismAgg.length;
  const uniqueAntibiotics = antibioticAgg.length;

  const showUnavailableMetrics = previewMode !== "demo" || filtered.length === 0;

  function resetAll() {
    setFilters(DEFAULT_FILTERS);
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
          placeholders for Phase 5.1 layout verification. No live database
          queries are executed, and all 164 verified 2023 pilot observations
          remain staged, pending, and unpublished in Supabase.
        </p>
      </div>

      {/* Filters & UI state switcher */}
      <DashboardFilterBar
        filters={filters}
        onChange={(next) => {
          setFilters(next);
          if (previewMode === "empty") setPreviewMode("demo");
        }}
        onReset={resetAll}
        previewMode={previewMode}
        onPreviewModeChange={setPreviewMode}
        matchCount={filtered.length}
        totalCount={DEMO_OBSERVATIONS.length}
      />

      {/* Summary KPI strip */}
      <section aria-labelledby="kpi-heading" className="space-y-3">
        <h2
          id="kpi-heading"
          className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
        >
          Surveillance Coverage Summary (Synthetic Demo)
        </h2>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
          <MetricCard
            label="Demo Regions"
            value={showUnavailableMetrics ? null : uniqueRegions}
            icon={<Globe className="h-4 w-4" />}
            note={
              showUnavailableMetrics
                ? "Unavailable in current view state"
                : "Synthetic geographic buckets"
            }
          />
          <MetricCard
            label="Demo Organisms"
            value={showUnavailableMetrics ? null : uniqueOrganisms}
            icon={<Microscope className="h-4 w-4" />}
            note={
              showUnavailableMetrics
                ? "Unavailable in current view state"
                : "Placeholder organism series"
            }
          />
          <MetricCard
            label="Demo Antibiotics"
            value={showUnavailableMetrics ? null : uniqueAntibiotics}
            icon={<Pill className="h-4 w-4" />}
            note={
              showUnavailableMetrics
                ? "Unavailable in current view state"
                : "Placeholder antimicrobial agents"
            }
          />
          <MetricCard
            label="Demo Observations"
            value={
              showUnavailableMetrics ? null : filtered.length.toLocaleString()
            }
            icon={<Activity className="h-4 w-4" />}
            note={
              showUnavailableMetrics
                ? "Unavailable in current view state"
                : `${filters.yearStart}–${filters.yearEnd} synthetic R-series only`
            }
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
            description="Illustrative multi-series trajectory across selected years and filters. Measure polarity is isolated to synthetic resistant (R) values — never derived from susceptibility."
          >
            <ResistanceTrendChart
              series={trendSeries}
              caption={`Figure 1 (Synthetic Demo). Weighted synthetic percentage resistant by demo organism, ${filters.yearStart}–${filters.yearEnd}. Not real surveillance data.`}
            />
          </SectionCard>

          {/* Organism & antibiotic breakdowns */}
          <div className="grid grid-cols-1 gap-6 xl:grid-cols-2">
            <SectionCard
              title="Organism Distribution (Synthetic Demo)"
              description="Weighted synthetic resistant percentage grouped by placeholder organism."
            >
              <HorizontalBarChart
                items={organismAgg}
                barColorClass="bg-forest"
                caption="Figure 2 (Synthetic Demo). Ranked by weighted synthetic % resistant. Total denominators reflect placeholder isolate counts only."
              />
            </SectionCard>

            <SectionCard
              title="Antibiotic Distribution (Synthetic Demo)"
              description="Weighted synthetic resistant percentage grouped by placeholder antimicrobial agent."
            >
              <HorizontalBarChart
                items={antibioticAgg}
                barColorClass="bg-primary"
                caption="Figure 3 (Synthetic Demo). Ranked by weighted synthetic % resistant across selected demo regions and years."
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
                    {row.testedTotal.toLocaleString()}
                  </td>
                  <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs text-foreground tabular-nums">
                    {row.resistantTotal.toLocaleString()}
                  </td>
                  <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs font-semibold text-forest tabular-nums">
                    {row.meanPct.toFixed(1)}%
                  </td>
                </tr>
              ))}
            </DataTable>
          </section>
        </>
      )}
    </div>
  );
}
