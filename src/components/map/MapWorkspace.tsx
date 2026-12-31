"use client";

import { useMemo, useState } from "react";
import Link from "next/link";
import {
  Activity,
  AlertTriangle,
  Database,
  Globe,
  Info,
  MapPin,
  RotateCcw,
} from "lucide-react";
import { MeasurementModeSelector } from "@/components/dashboard/MeasurementModeSelector";
import { EmptyState } from "@/components/ui/EmptyState";
import { MetricCard } from "@/components/ui/MetricCard";
import { SectionCard } from "@/components/ui/SectionCard";
import {
  DEMO_ANTIBIOTICS,
  DEMO_OBSERVATIONS,
  DEMO_ORGANISMS,
  DEMO_REGIONS,
  DEMO_YEARS,
  MEASURE_MODE_META,
  aggregateByRegion,
  computeWeightedSummary,
  countByMeasureType,
  filterDemoObservations,
  getFilterOptionCounts,
  resetDashboardFilters,
  type DashboardFilters,
  type MeasureType,
} from "@/lib/mock/dashboard-demo";
import {
  filterMapRegions,
  getMapBandForPercentage,
  getMapColorBands,
} from "@/lib/map/map-scale";
import { cn } from "@/lib/cn";

type MapDataView = "demo" | "verified";

const MIN_YEAR = DEMO_YEARS[0];
const MAX_YEAR = DEMO_YEARS[4];

export function MapWorkspace() {
  const [dataView, setDataView] = useState<MapDataView>("demo");
  const [filters, setFilters] = useState<DashboardFilters>(() =>
    resetDashboardFilters(MIN_YEAR, MAX_YEAR, "resistant")
  );
  const [selectedTileRegion, setSelectedTileRegion] = useState<string>("");

  const modeCounts = useMemo(() => countByMeasureType(DEMO_OBSERVATIONS), []);
  const modeMeta = MEASURE_MODE_META[filters.measureType];
  const optionCounts = useMemo(
    () => getFilterOptionCounts(DEMO_OBSERVATIONS, filters.measureType),
    [filters.measureType]
  );

  const legendBands = useMemo(
    () => getMapColorBands(filters.measureType),
    [filters.measureType]
  );

  const filteredRows = useMemo(
    () => filterDemoObservations(DEMO_OBSERVATIONS, filters),
    [filters]
  );

  const regionAggs = useMemo(
    () => filterMapRegions(aggregateByRegion(filteredRows), filters.region),
    [filteredRows, filters.region]
  );

  // Build fixed 4-region schematic slots so missing regions render explicit No-Data tiles
  const schematicSlots = useMemo(() => {
    const byName = new Map(regionAggs.map((item) => [item.label, item]));
    const slotNames = filters.region ? [filters.region] : [...DEMO_REGIONS];

    return slotNames.map((name) => {
      const stats = byName.get(name) ?? null;
      const pct = stats ? stats.weightedPct : null;
      const band = getMapBandForPercentage(pct, filters.measureType);
      return { name, stats, band };
    });
  }, [filters.measureType, filters.region, regionAggs]);

  const summary = useMemo(
    () => computeWeightedSummary(filteredRows),
    [filteredRows]
  );

  const activeRegionDetail = useMemo(() => {
    const target = filters.region || selectedTileRegion;
    if (!target) return null;
    return regionAggs.find((item) => item.label === target) ?? null;
  }, [filters.region, regionAggs, selectedTileRegion]);

  const hasFilters = Boolean(
    filters.region ||
      filters.organism ||
      filters.antibiotic ||
      filters.yearStart !== MIN_YEAR ||
      filters.yearEnd !== MAX_YEAR
  );

  function handleReset() {
    setFilters((prev) =>
      resetDashboardFilters(MIN_YEAR, MAX_YEAR, prev.measureType)
    );
    setSelectedTileRegion("");
  }

  function handleModeChange(nextMode: MeasureType) {
    setFilters((prev) => ({ ...prev, measureType: nextMode }));
    setSelectedTileRegion("");
  }

  const showEmptyVerified = dataView === "verified";
  const showEmptyMode = dataView === "demo" && modeCounts[filters.measureType] === 0;
  const showEmptyFilters =
    dataView === "demo" && !showEmptyMode && filteredRows.length === 0;

  return (
    <div className="space-y-6">
      {/* Synthetic disclaimer & data-view toggle */}
      <div
        role="note"
        className="flex flex-col gap-3 rounded-xl border border-border bg-surface px-4 py-3 text-xs leading-relaxed text-foreground/80 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)] sm:flex-row sm:items-center sm:justify-between"
      >
        <div className="flex items-start gap-2.5">
          <Info
            className="mt-0.5 h-4 w-4 shrink-0 text-primary"
            aria-hidden="true"
          />
          <p>
            <strong className="font-semibold text-forest">
              Offline Schematic Preview — Not Geographic Boundaries or Real Findings.
            </strong>{" "}
            Uses synthetic regional placeholders only. No live mapping library or
            Supabase data is connected; all 164 pilot observations remain
            unpublished.
          </p>
        </div>
        <div
          role="group"
          aria-label="Map data source preview toggle"
          className="inline-flex shrink-0 rounded-lg border border-border bg-background/60 p-0.5"
        >
          {(["demo", "verified"] as const).map((mode) => {
            const active = dataView === mode;
            return (
              <button
                key={mode}
                type="button"
                aria-pressed={active}
                onClick={() => setDataView(mode)}
                className={cn(
                  "rounded-md px-2.5 py-1 text-xs font-medium whitespace-nowrap transition-colors",
                  active
                    ? "bg-surface text-forest shadow-[0_1px_2px_0_rgba(20,83,45,0.08)]"
                    : "text-foreground/65 hover:text-forest"
                )}
              >
                {mode === "demo" ? "Synthetic Demo" : "Verified Data (Empty)"}
              </button>
            );
          })}
        </div>
      </div>

      {/* Mode + geographic filters */}
      <section
        aria-label="Geographic map filters"
        className="space-y-4 rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
      >
        <MeasurementModeSelector
          value={filters.measureType}
          onChange={handleModeChange}
          counts={modeCounts}
        />

        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-[1.2fr_1.1fr_1.1fr_0.95fr]">
          <div>
            <label
              htmlFor="map-region"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Region
            </label>
            <select
              id="map-region"
              value={filters.region}
              onChange={(event) => {
                setFilters((prev) => ({ ...prev, region: event.target.value }));
                setSelectedTileRegion(event.target.value);
              }}
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All demo regions</option>
              {DEMO_REGIONS.map((region) => (
                <option key={region} value={region}>
                  {region} ({optionCounts.regions[region] ?? 0})
                </option>
              ))}
            </select>
          </div>

          <div>
            <label
              htmlFor="map-organism"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Organism
            </label>
            <select
              id="map-organism"
              value={filters.organism}
              onChange={(event) =>
                setFilters((prev) => ({
                  ...prev,
                  organism: event.target.value,
                }))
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
              htmlFor="map-antibiotic"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Antibiotic
            </label>
            <select
              id="map-antibiotic"
              value={filters.antibiotic}
              onChange={(event) =>
                setFilters((prev) => ({
                  ...prev,
                  antibiotic: event.target.value,
                }))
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

          <div>
            <span className="mb-1.5 block text-xs font-medium text-foreground/75">
              Time Window
            </span>
            <div className="flex h-9 items-center gap-1.5">
              <select
                aria-label="Map start year"
                value={filters.yearStart}
                onChange={(event) => {
                  const next = Number(event.target.value);
                  setFilters((prev) => ({
                    ...prev,
                    yearStart: next,
                    yearEnd: Math.max(next, prev.yearEnd),
                  }));
                }}
                className="h-9 w-full rounded-lg border border-border bg-surface px-2 text-xs text-foreground tabular-nums"
              >
                {DEMO_YEARS.map((y) => (
                  <option key={y} value={y}>
                    {y}
                  </option>
                ))}
              </select>
              <span className="text-xs text-foreground/50">–</span>
              <select
                aria-label="Map end year"
                value={filters.yearEnd}
                onChange={(event) => {
                  const next = Number(event.target.value);
                  setFilters((prev) => ({
                    ...prev,
                    yearEnd: next,
                    yearStart: Math.min(next, prev.yearStart),
                  }));
                }}
                className="h-9 w-full rounded-lg border border-border bg-surface px-2 text-xs text-foreground tabular-nums"
              >
                {DEMO_YEARS.map((y) => (
                  <option key={y} value={y}>
                    {y}
                  </option>
                ))}
              </select>
            </div>
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-2 border-t border-border pt-3">
          <p className="text-xs text-foreground/65 tabular-nums" role="status">
            {showEmptyVerified
              ? "Verified data mode: 0 published geographic rows connected"
              : `${regionAggs.length} of ${filters.region ? 1 : DEMO_REGIONS.length} demo regions with matching ${modeMeta.shortCode} rows`}
          </p>
          {hasFilters ? (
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

      {/* Summary KPI strip */}
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <MetricCard
          label="Regions Shown"
          value={showEmptyVerified ? "0" : regionAggs.length.toString()}
          icon={<MapPin className="h-4 w-4" />}
          note={
            showEmptyVerified
              ? "No verified published data connected"
              : "Synthetic placeholder regions"
          }
        />
        <MetricCard
          label="Valid Tested ASTs"
          value={
            showEmptyVerified || summary.astCount === 0
              ? "—"
              : summary.astCount.toLocaleString()
          }
          icon={<Database className="h-4 w-4" />}
          note="Not unique patient isolates"
        />
        <MetricCard
          label={modeMeta.weightedLabel}
          value={
            showEmptyVerified || summary.weightedPct === null
              ? "—"
              : `${summary.weightedPct.toFixed(1)}%`
          }
          icon={<Activity className="h-4 w-4" />}
          note="sum(n) / sum(N) × 100 (demo)"
        />
        <MetricCard
          label="Small n / Invalid N"
          value={
            showEmptyVerified
              ? "—"
              : `${summary.smallSampleRows} / ${summary.nullOrInvalidRows}`
          }
          icon={<AlertTriangle className="h-4 w-4" />}
          note="n < 30 flagged; null/zero excluded"
        />
      </div>

      {/* Colour legend */}
      <section
        aria-label={`Colour legend for ${modeMeta.label}`}
        className="rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
      >
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2 className="text-xs font-semibold uppercase tracking-[0.06em] text-forest">
            Choropleth Scale Legend — {modeMeta.label}
          </h2>
          <span className="text-[11px] text-foreground/65">
            Missing or zero denominators always use the neutral No-Data swatch
          </span>
        </div>
        <ul className="mt-3 grid grid-cols-2 gap-2 sm:grid-cols-3 lg:grid-cols-6">
          {legendBands.map((band) => (
            <li
              key={band.id}
              className="flex items-center gap-2 rounded-lg border border-border bg-background/40 px-2.5 py-2 text-xs"
            >
              <span
                className={cn(
                  "h-4 w-4 shrink-0 rounded border",
                  band.swatchClass,
                  band.id === "no_data" && "border-dashed"
                )}
                aria-hidden="true"
              />
              <span className="truncate font-medium text-forest tabular-nums">
                {band.label}
              </span>
            </li>
          ))}
        </ul>
      </section>

      {/* Spatial canvas / empty state */}
      <SectionCard
        title={
          showEmptyVerified
            ? "Verified Geographic Surveillance Map"
            : `Schematic Regional Grid — ${modeMeta.label} (Synthetic Demo)`
        }
        description={
          showEmptyVerified
            ? "Real published spatial layers are intentionally empty until Gate G2–G4 close and records are verified."
            : "Schematic placeholder tiles illustrating colour-scale encoding, missing-data neutrality, and small-sample warnings — not real geographic boundaries."
        }
      >
        {showEmptyVerified ? (
          <EmptyState
            icon={<Globe className="h-6 w-6" />}
            statusLabel="Verified Data Unavailable"
            title="No verified published geographic data is connected"
            description="All 164 verified 2023 pilot observations remain staged, pending, and unpublished in Supabase (Gate G2 pending). Toggle back to Synthetic Demo to inspect the interactive offline preview."
            action={
              <div className="flex flex-wrap items-center justify-center gap-2">
                <button
                  type="button"
                  onClick={() => setDataView("demo")}
                  className="inline-flex items-center rounded-lg bg-primary px-4 py-2 text-xs font-medium text-white transition-colors hover:bg-forest"
                >
                  View Synthetic Demo Preview
                </button>
                <Link
                  href="/methodology"
                  className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-xs font-medium text-forest transition-colors hover:bg-background"
                >
                  Review Methodology
                </Link>
              </div>
            }
          />
        ) : showEmptyMode ? (
          <EmptyState
            icon={<Globe className="h-6 w-6" />}
            statusLabel="Empty Measurement Mode"
            title={`No synthetic ${modeMeta.label} spatial records available`}
            description="Non-susceptible (NS) is intentionally empty in the demo fixture so missing modes never borrow R, S, or I data."
            action={
              <button
                type="button"
                onClick={() => handleModeChange("resistant")}
                className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-xs font-medium text-forest transition-colors hover:bg-background"
              >
                Switch to Resistant (R) demo
              </button>
            }
          />
        ) : showEmptyFilters ? (
          <EmptyState
            icon={<Globe className="h-6 w-6" />}
            statusLabel="No Matches"
            title="No demo regions match your selected filters"
            description="Adjust your region, organism, antibiotic, or year filters to display schematic tiles."
            action={
              <button
                type="button"
                onClick={handleReset}
                className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-xs font-medium text-forest transition-colors hover:bg-background"
              >
                Reset filters
              </button>
            }
          />
        ) : (
          <div className="space-y-4">
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
              {schematicSlots.map(({ name, stats, band }) => {
                const isSelected = (filters.region || selectedTileRegion) === name;
                return (
                  <button
                    key={name}
                    type="button"
                    aria-pressed={isSelected}
                    onClick={() =>
                      setSelectedTileRegion((prev) =>
                        prev === name ? "" : name
                      )
                    }
                    className={cn(
                      "flex flex-col items-start rounded-xl border-2 p-5 text-left transition-shadow hover:shadow-sm",
                      band.tileClass,
                      isSelected && "ring-2 ring-primary ring-offset-2"
                    )}
                  >
                    <div className="flex w-full items-center justify-between gap-2">
                      <span className="inline-flex items-center gap-1.5 text-sm font-semibold text-forest">
                        <MapPin className="h-4 w-4 text-primary" aria-hidden="true" />
                        {name}
                      </span>
                      <span className="rounded bg-surface/80 px-1.5 py-0.5 font-mono text-[10px] font-medium text-forest">
                        {band.id === "no_data" ? "NO DATA" : band.label}
                      </span>
                    </div>

                    <div className="mt-4 flex w-full items-baseline justify-between gap-2">
                      <span className="font-mono text-2xl font-semibold text-forest tabular-nums">
                        {!stats || stats.weightedPct === null
                          ? "—"
                          : `${stats.weightedPct.toFixed(1)}%`}
                      </span>
                      <span className="text-xs font-medium text-foreground/75">
                        {modeMeta.shortLabel} (demo)
                      </span>
                    </div>

                    <div className="mt-2 flex flex-wrap items-center gap-2 text-xs text-foreground/75 tabular-nums">
                      <span>
                        {stats && stats.astCount > 0
                          ? `${stats.numeratorCount.toLocaleString()} / ${stats.astCount.toLocaleString()} ASTs`
                          : "No valid ASTs"}
                      </span>
                      {stats && stats.smallSampleRows > 0 ? (
                        <span className="rounded border border-amber-300 bg-amber-50 px-1.5 py-0.5 text-[10px] font-medium text-amber-900">
                          n&lt;30 ({stats.smallSampleRows})
                        </span>
                      ) : null}
                      {stats && stats.nullOrInvalidRows > 0 ? (
                        <span className="rounded border border-border bg-surface/80 px-1.5 py-0.5 text-[10px] font-medium text-foreground/75">
                          {stats.nullOrInvalidRows} null N
                        </span>
                      ) : null}
                    </div>
                  </button>
                );
              })}
            </div>

            {activeRegionDetail ? (
              <div className="rounded-lg border border-border bg-background/50 p-4 text-xs">
                <p className="font-semibold text-forest">
                  Selected Region Detail: {activeRegionDetail.label} (Synthetic Demo)
                </p>
                <p className="mt-1 text-foreground/80 tabular-nums">
                  {activeRegionDetail.observationCount} aggregate rows ·{" "}
                  {activeRegionDetail.astCount.toLocaleString()} valid tested ASTs ·{" "}
                  Weighted {modeMeta.shortLabel}:{" "}
                  <strong>
                    {activeRegionDetail.weightedPct === null
                      ? "—"
                      : `${activeRegionDetail.weightedPct.toFixed(1)}%`}
                  </strong>{" "}
                  · Unique isolates: <strong>—</strong> (not deduplicated).
                </p>
              </div>
            ) : null}
          </div>
        )}
      </SectionCard>
    </div>
  );
}
