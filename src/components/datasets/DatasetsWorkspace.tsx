"use client";

import { useMemo, useState } from "react";
import {
  AlertTriangle,
  CheckCircle2,
  ChevronDown,
  ChevronUp,
  Clock,
  Database,
  FileCode2,
  Info,
  Lock,
  RotateCcw,
  Search,
  X,
} from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";
import { MetricCard } from "@/components/ui/MetricCard";
import {
  DATASET_SCOPE_LABELS,
  DATASET_SOURCE_TYPE_LABELS,
  DATASET_VALIDATION_LABELS,
  DEMO_DATASETS,
  filterDatasets,
  type DatasetFilters,
  type DemoDatasetScope,
  type DemoDatasetSourceType,
  type DemoMeasureCode,
  type DemoValidationStatus,
} from "@/lib/mock/library-demo";
import { cn } from "@/lib/cn";

const MEASURE_BADGE_CLASSES: Record<DemoMeasureCode, string> = {
  R: "border-rose-300 bg-rose-50 text-rose-900",
  S: "border-primary/30 bg-light-green text-forest",
  I: "border-amber-300 bg-amber-50 text-amber-900",
  NS: "border-orange-300 bg-orange-50 text-orange-900",
};

const VALIDATION_BADGE_CLASSES: Record<DemoValidationStatus, string> = {
  validated: "border-primary/30 bg-light-green text-forest",
  passed_with_warnings: "border-amber-300 bg-amber-50 text-amber-900",
  pending: "border-border bg-background text-foreground/80",
  draft: "border-border bg-surface text-foreground/70",
};

const EMPTY_FILTERS: DatasetFilters = {
  query: "",
  sourceType: "",
  scope: "",
  validationStatus: "",
  measure: "",
};

interface DatasetsWorkspaceProps {
  liveStatus?: "ready" | "empty" | "unavailable";
  livePublishedCount?: number;
}

export function DatasetsWorkspace({
  liveStatus = "empty",
  livePublishedCount = 0,
}: DatasetsWorkspaceProps) {
  const [filters, setFilters] = useState<DatasetFilters>(EMPTY_FILTERS);
  const [expandedId, setExpandedId] = useState<string | null>(null);

  const filtered = useMemo(
    () => filterDatasets(DEMO_DATASETS, filters),
    [filters]
  );

  const totalKnownRows = useMemo(
    () =>
      filtered.reduce((sum, entry) => sum + (entry.recordCount ?? 0), 0),
    [filtered]
  );

  const pendingOrWarningCount = useMemo(
    () =>
      filtered.filter(
        (entry) =>
          entry.validationStatus === "pending" ||
          entry.validationStatus === "passed_with_warnings"
      ).length,
    [filtered]
  );

  const activeChips: Array<{ id: string; label: string; onRemove: () => void }> =
    [];
  if (filters.query.trim()) {
    activeChips.push({
      id: "q",
      label: `Search: "${filters.query.trim()}"`,
      onRemove: () => setFilters((prev) => ({ ...prev, query: "" })),
    });
  }
  if (filters.sourceType) {
    activeChips.push({
      id: "sourceType",
      label: `Source: ${DATASET_SOURCE_TYPE_LABELS[filters.sourceType]}`,
      onRemove: () => setFilters((prev) => ({ ...prev, sourceType: "" })),
    });
  }
  if (filters.scope) {
    activeChips.push({
      id: "scope",
      label: `Scope: ${DATASET_SCOPE_LABELS[filters.scope]}`,
      onRemove: () => setFilters((prev) => ({ ...prev, scope: "" })),
    });
  }
  if (filters.validationStatus) {
    activeChips.push({
      id: "status",
      label: `Status: ${DATASET_VALIDATION_LABELS[filters.validationStatus]}`,
      onRemove: () =>
        setFilters((prev) => ({ ...prev, validationStatus: "" })),
    });
  }
  if (filters.measure) {
    activeChips.push({
      id: "measure",
      label: `Measure: ${filters.measure}`,
      onRemove: () => setFilters((prev) => ({ ...prev, measure: "" })),
    });
  }

  return (
    <div className="space-y-6">
      {/* Synthetic data disclaimer */}
      <div
        role="note"
        className="flex items-start gap-2.5 rounded-xl border border-border bg-surface px-4 py-3 text-xs leading-relaxed text-foreground/80 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
      >
        <Info
          className="mt-0.5 h-4 w-4 shrink-0 text-primary"
          aria-hidden="true"
        />
        <p>
          <strong className="font-semibold text-forest">
            Synthetic Demo Catalog Only — Clearly Separated from Live Data.
          </strong>{" "}
          Entries below are placeholder fixtures illustrating dataset metadata,
          measure tags, validation states, and provenance cards.{" "}
          {liveStatus === "ready"
            ? `${livePublishedCount.toLocaleString()} verified dataset${livePublishedCount === 1 ? "" : "s"} currently published above via RLS.`
            : liveStatus === "unavailable"
              ? "Live published dataset count is currently unavailable; unpublished observations remain hidden."
              : "No datasets are currently published in Supabase; unpublished staged observations remain strictly hidden."}
        </p>
      </div>

      {/* Search & filters */}
      <section
        aria-label="Dataset library filters"
        className="space-y-3 rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
      >
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-[1.4fr_1fr_0.9fr_1fr_0.75fr]">
          <div>
            <label
              htmlFor="datasets-search"
              className="mb-1.5 flex items-center gap-1.5 text-xs font-medium text-foreground/75"
            >
              <Search className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Search datasets
            </label>
            <input
              id="datasets-search"
              type="search"
              value={filters.query}
              onChange={(event) =>
                setFilters((prev) => ({ ...prev, query: event.target.value }))
              }
              placeholder="Title, ID, source, scope..."
              className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground placeholder:text-foreground/45"
            />
          </div>

          <div>
            <label
              htmlFor="datasets-source-type"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Source Type
            </label>
            <select
              id="datasets-source-type"
              value={filters.sourceType}
              onChange={(event) =>
                setFilters((prev) => ({
                  ...prev,
                  sourceType: event.target.value as "" | DemoDatasetSourceType,
                }))
              }
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All source types</option>
              {(
                Object.keys(
                  DATASET_SOURCE_TYPE_LABELS
                ) as DemoDatasetSourceType[]
              ).map((key) => (
                <option key={key} value={key}>
                  {DATASET_SOURCE_TYPE_LABELS[key]}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label
              htmlFor="datasets-scope"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Geographic Scope
            </label>
            <select
              id="datasets-scope"
              value={filters.scope}
              onChange={(event) =>
                setFilters((prev) => ({
                  ...prev,
                  scope: event.target.value as "" | DemoDatasetScope,
                }))
              }
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All scopes</option>
              {(Object.keys(DATASET_SCOPE_LABELS) as DemoDatasetScope[]).map(
                (key) => (
                  <option key={key} value={key}>
                    {DATASET_SCOPE_LABELS[key]}
                  </option>
                )
              )}
            </select>
          </div>

          <div>
            <label
              htmlFor="datasets-status"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Validation Status
            </label>
            <select
              id="datasets-status"
              value={filters.validationStatus}
              onChange={(event) =>
                setFilters((prev) => ({
                  ...prev,
                  validationStatus: event.target
                    .value as "" | DemoValidationStatus,
                }))
              }
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All statuses</option>
              {(
                Object.keys(DATASET_VALIDATION_LABELS) as DemoValidationStatus[]
              ).map((key) => (
                <option key={key} value={key}>
                  {DATASET_VALIDATION_LABELS[key]}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label
              htmlFor="datasets-measure"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Measure
            </label>
            <select
              id="datasets-measure"
              value={filters.measure}
              onChange={(event) =>
                setFilters((prev) => ({
                  ...prev,
                  measure: event.target.value as "" | DemoMeasureCode,
                }))
              }
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All</option>
              <option value="R">R</option>
              <option value="S">S</option>
              <option value="I">I</option>
              <option value="NS">NS</option>
            </select>
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-2 border-t border-border pt-3">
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
            {activeChips.length > 0 ? (
              <button
                type="button"
                onClick={() => setFilters(EMPTY_FILTERS)}
                className="inline-flex items-center gap-1 rounded-full px-2.5 py-0.5 text-xs font-medium text-primary hover:bg-background hover:text-forest"
              >
                <RotateCcw className="h-3 w-3" aria-hidden="true" />
                Reset
              </button>
            ) : null}
          </div>

          <p className="text-xs text-foreground/65 tabular-nums" role="status">
            Showing {filtered.length} of {DEMO_DATASETS.length} synthetic
            dataset fixtures
          </p>
        </div>
      </section>

      {/* Summary KPI strip */}
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <MetricCard
          label="Matching Fixtures"
          value={filtered.length.toString()}
          icon={<Database className="h-4 w-4" />}
          note="Synthetic catalog entries"
        />
        <MetricCard
          label="Synthetic Records"
          value={totalKnownRows.toLocaleString()}
          icon={<FileCode2 className="h-4 w-4" />}
          note="Excludes null/un-ingested counts"
        />
        <MetricCard
          label="Warnings / Pending"
          value={pendingOrWarningCount.toString()}
          icon={<AlertTriangle className="h-4 w-4" />}
          note="Require review before release"
        />
        <MetricCard
          label="Published (Live)"
          value={
            liveStatus === "unavailable"
              ? "—"
              : livePublishedCount.toLocaleString()
          }
          icon={<Lock className="h-4 w-4" />}
          note={
            liveStatus === "ready"
              ? "Verified datasets via RLS"
              : liveStatus === "unavailable"
                ? "Live RLS check unavailable"
                : "Unpublished rows stay hidden"
          }
        />
      </div>

      {/* Metadata & provenance cards */}
      <section aria-labelledby="datasets-catalog-heading" className="space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2
            id="datasets-catalog-heading"
            className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
          >
            Synthetic Dataset Catalog
          </h2>
        </div>
      {filtered.length === 0 ? (
        <div className="rounded-xl border border-border bg-surface p-6">
          <EmptyState
            icon={<Database className="h-6 w-6" />}
            statusLabel="No Matches"
            title="No synthetic datasets match your filters"
            description="Adjust your search query or reset active filters to inspect placeholder dataset fixtures."
            action={
              <button
                type="button"
                onClick={() => setFilters(EMPTY_FILTERS)}
                className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-xs font-medium text-forest transition-colors hover:bg-background"
              >
                Reset filters
              </button>
            }
          />
        </div>
      ) : (
        <div className="grid grid-cols-1 gap-4 lg:grid-cols-2">
          {filtered.map((ds) => {
            const expanded = expandedId === ds.id;
            return (
              <article
                key={ds.id}
                className="flex flex-col rounded-xl border border-border bg-surface p-5 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
              >
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div className="flex flex-wrap items-center gap-1.5">
                    <span className="rounded bg-background px-1.5 py-0.5 font-mono text-[11px] font-medium text-forest">
                      {ds.id}
                    </span>
                    <span className="rounded-full border border-border bg-background px-2 py-0.5 text-[10px] font-semibold uppercase tracking-[0.05em] text-foreground/65">
                      Synthetic Demo
                    </span>
                  </div>
                  <span
                    className={cn(
                      "inline-flex items-center gap-1 rounded-full border px-2 py-0.5 text-[11px] font-medium",
                      VALIDATION_BADGE_CLASSES[ds.validationStatus]
                    )}
                  >
                    {ds.validationStatus === "validated" ? (
                      <CheckCircle2 className="h-3 w-3" aria-hidden="true" />
                    ) : ds.validationStatus === "passed_with_warnings" ? (
                      <AlertTriangle className="h-3 w-3" aria-hidden="true" />
                    ) : (
                      <Clock className="h-3 w-3" aria-hidden="true" />
                    )}
                    {DATASET_VALIDATION_LABELS[ds.validationStatus]}
                  </span>
                </div>

                <h3 className="mt-3 text-base font-semibold tracking-tight text-forest">
                  {ds.title}
                </h3>
                <p className="mt-1 text-xs text-foreground/70">
                  {ds.sourceLabel} · {DATASET_SOURCE_TYPE_LABELS[ds.sourceType]}
                </p>

                <p className="mt-2.5 text-sm leading-relaxed text-foreground/80">
                  {ds.provenanceSummary}
                </p>

                <dl className="mt-4 grid grid-cols-2 gap-3 rounded-lg border border-border bg-background/50 p-3 text-xs">
                  <div>
                    <dt className="text-foreground/60">Coverage</dt>
                    <dd className="mt-0.5 font-mono font-medium text-forest tabular-nums">
                      {ds.yearStart}–{ds.yearEnd}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-foreground/60">Records</dt>
                    <dd className="mt-0.5 font-mono font-medium text-forest tabular-nums">
                      {ds.recordCount === null
                        ? "— (null)"
                        : ds.recordCount.toLocaleString()}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-foreground/60">Scope</dt>
                    <dd className="mt-0.5 font-medium text-forest">
                      {DATASET_SCOPE_LABELS[ds.scope]}
                    </dd>
                  </div>
                  <div>
                    <dt className="text-foreground/60">Version</dt>
                    <dd className="mt-0.5 font-mono font-medium text-forest">
                      {ds.version}
                    </dd>
                  </div>
                </dl>

                <div className="mt-3 flex flex-wrap items-center justify-between gap-2">
                  <div className="flex flex-wrap items-center gap-1.5">
                    {ds.measures.map((code) => (
                      <span
                        key={code}
                        className={cn(
                          "inline-flex items-center rounded border px-1.5 py-0.5 font-mono text-[10px] font-semibold",
                          MEASURE_BADGE_CLASSES[code]
                        )}
                      >
                        {code}
                      </span>
                    ))}
                    <span className="inline-flex items-center gap-1 rounded-full border border-border bg-background px-2 py-0.5 text-[10px] font-medium text-foreground/70">
                      <Lock className="h-2.5 w-2.5" aria-hidden="true" />
                      Unpublished
                    </span>
                  </div>

                  <button
                    type="button"
                    aria-expanded={expanded}
                    onClick={() => setExpandedId(expanded ? null : ds.id)}
                    className="inline-flex h-8 items-center gap-1 rounded-lg border border-border bg-surface px-2.5 text-xs font-medium text-forest transition-colors hover:bg-light-green/50"
                  >
                    <span>Provenance</span>
                    {expanded ? (
                      <ChevronUp className="h-3.5 w-3.5" aria-hidden="true" />
                    ) : (
                      <ChevronDown className="h-3.5 w-3.5" aria-hidden="true" />
                    )}
                  </button>
                </div>

                {expanded ? (
                  <dl className="mt-3 space-y-2 rounded-lg border border-border bg-background/40 p-3 text-xs">
                    <div className="flex flex-col gap-0.5 sm:flex-row sm:justify-between sm:gap-4">
                      <dt className="shrink-0 text-foreground/60">Slug</dt>
                      <dd className="break-all font-mono text-forest sm:text-right">
                        {ds.slug}
                      </dd>
                    </div>
                    <div className="flex flex-col gap-0.5 sm:flex-row sm:justify-between sm:gap-4">
                      <dt className="shrink-0 text-foreground/60">License</dt>
                      <dd className="text-forest sm:text-right">
                        {ds.licenseLabel}
                      </dd>
                    </div>
                    <div className="flex flex-col gap-0.5 sm:flex-row sm:justify-between sm:gap-4">
                      <dt className="shrink-0 text-foreground/60">Checksum</dt>
                      <dd className="font-mono text-forest sm:text-right">
                        {ds.checksumLabel}
                      </dd>
                    </div>
                    <div className="flex flex-col gap-0.5 sm:flex-row sm:justify-between sm:gap-4">
                      <dt className="shrink-0 text-foreground/60">Method</dt>
                      <dd className="text-forest sm:text-right">
                        {ds.extractionMethod}
                      </dd>
                    </div>
                    <div className="border-t border-border pt-2">
                      <dt className="text-foreground/60">Quality Notes</dt>
                      <dd className="mt-0.5 leading-relaxed text-foreground/80">
                        {ds.qualityNotes}
                      </dd>
                    </div>
                  </dl>
                ) : null}
              </article>
            );
          })}
        </div>
      )}
      </section>
    </div>
  );
}
