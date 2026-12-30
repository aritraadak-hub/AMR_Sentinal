"use client";

import { useMemo, useRef, useState } from "react";
import {
  AlertTriangle,
  CheckCircle2,
  Clock,
  Eye,
  Flag,
  Globe,
  Info,
  RotateCcw,
  Search,
} from "lucide-react";
import { MeasurePolarityBadge } from "@/components/review/MeasurePolarityBadge";
import { ProvenanceDrawer } from "@/components/review/ProvenanceDrawer";
import {
  PublicationBadge,
  ReviewStatusBadge,
} from "@/components/review/ReviewStatusBadge";
import { DataTable, type DataTableColumn } from "@/components/ui/DataTable";
import { MetricCard } from "@/components/ui/MetricCard";
import {
  MOCK_REVIEW_OBSERVATIONS,
  type MeasurePolarity,
  type MockReviewObservation,
  type ReviewQualityStatus,
} from "@/lib/mock/auth-preview";
import { cn } from "@/lib/cn";

const REVIEW_COLUMNS: DataTableColumn[] = [
  { key: "ref", label: "Ref" },
  { key: "organism", label: "Organism & Stratum" },
  { key: "antibiotic", label: "Antibiotic" },
  { key: "period", label: "Period", align: "right" },
  { key: "polarity", label: "Measure Polarity" },
  { key: "counts", label: "Reported / N", align: "right" },
  { key: "reportedPct", label: "Reported %", align: "right" },
  { key: "quality", label: "Quality" },
  { key: "eligibility", label: "Eligibility" },
  { key: "action", label: "Inspect", align: "center" },
];

const SOURCE_TABLES = Array.from(
  new Set(MOCK_REVIEW_OBSERVATIONS.map((row) => row.sourceTableRef))
);

export function ReviewWorkspace() {
  const [searchQuery, setSearchQuery] = useState("");
  const [tableFilter, setTableFilter] = useState("");
  const [polarityFilter, setPolarityFilter] = useState<"" | MeasurePolarity>("");
  const [statusFilter, setStatusFilter] = useState<"" | ReviewQualityStatus>("");
  const [onlySmallN, setOnlySmallN] = useState(false);
  const [onlySuppressed, setOnlySuppressed] = useState(false);
  const [selectedRow, setSelectedRow] = useState<MockReviewObservation | null>(
    null
  );
  const [showEmptyPreview, setShowEmptyPreview] = useState(false);
  const lastInspectButtonRef = useRef<HTMLButtonElement | null>(null);

  const filteredRows = useMemo(() => {
    if (showEmptyPreview) return [];
    const q = searchQuery.trim().toLowerCase();

    return MOCK_REVIEW_OBSERVATIONS.filter((row) => {
      if (tableFilter && row.sourceTableRef !== tableFilter) return false;
      if (polarityFilter && row.reportedMeasureType !== polarityFilter) {
        return false;
      }
      if (statusFilter && row.dataQualityStatus !== statusFilter) return false;
      if (onlySmallN && !(row.numberTested !== null && row.numberTested < 30)) {
        return false;
      }
      if (onlySuppressed && row.reportedPercentage !== null) return false;

      if (q) {
        const haystack = [
          row.sourceRowRef,
          row.organismName,
          row.antibioticName,
          row.stratumLabel,
          row.sourceTableRef,
        ]
          .join(" ")
          .toLowerCase();
        if (!haystack.includes(q)) return false;
      }
      return true;
    });
  }, [
    onlySmallN,
    onlySuppressed,
    polarityFilter,
    searchQuery,
    showEmptyPreview,
    statusFilter,
    tableFilter,
  ]);

  const hasFilters = Boolean(
    searchQuery ||
      tableFilter ||
      polarityFilter ||
      statusFilter ||
      onlySmallN ||
      onlySuppressed
  );

  function resetFilters() {
    setSearchQuery("");
    setTableFilter("");
    setPolarityFilter("");
    setStatusFilter("");
    setOnlySmallN(false);
    setOnlySuppressed(false);
    setShowEmptyPreview(false);
  }

  return (
    <div className="space-y-6">
      {/* Prominent mock-data disclaimer */}
      <div
        className="flex flex-col gap-3 rounded-xl border border-border bg-surface px-4 py-3.5 text-xs leading-relaxed text-foreground/80 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)] sm:flex-row sm:items-center sm:justify-between"
        role="note"
      >
        <div className="flex items-start gap-2.5">
          <Info
            className="mt-0.5 h-4 w-4 shrink-0 text-primary"
            aria-hidden="true"
          />
          <p>
            <strong className="font-semibold text-forest">
              UI Preview — Clearly Labelled Mock Data Only.
            </strong>{" "}
            Rows below are synthetic placeholders for layout review, not live
            ICMR-AMRSN records. All 164 verified 2023 pilot observations remain
            live, pending, and unpublished in Supabase.
          </p>
        </div>
        <button
          type="button"
          onClick={() => setShowEmptyPreview((prev) => !prev)}
          className="inline-flex h-8 shrink-0 items-center justify-center rounded-lg border border-border bg-background px-3 text-xs font-medium text-forest transition-colors hover:bg-light-green/60"
        >
          {showEmptyPreview ? "Show mock rows" : "Preview empty state"}
        </button>
      </div>

      {/* KPI summary strip — honest em dash (—) because live staging query is not connected */}
      <section aria-labelledby="review-kpi-heading" className="space-y-3">
        <h2
          id="review-kpi-heading"
          className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
        >
          Live Staging Summary (Not Connected)
        </h2>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
          <MetricCard
            label="Pending Review"
            icon={<Clock className="h-4 w-4" />}
            note="Live staging query inactive in Phase 4.2"
          />
          <MetricCard
            label="Verified"
            icon={<CheckCircle2 className="h-4 w-4" />}
            note="Live staging query inactive in Phase 4.2"
          />
          <MetricCard
            label="Flagged / Excluded"
            icon={<Flag className="h-4 w-4" />}
            note="Live staging query inactive in Phase 4.2"
          />
          <MetricCard
            label="Published"
            icon={<Globe className="h-4 w-4" />}
            note="Pilot records remain unpublished in Supabase"
          />
        </div>
      </section>

      {/* Interactive mock filter toolbar */}
      <section
        aria-label="Review queue filters"
        className="space-y-3 rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
      >
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-4">
          <div>
            <label
              htmlFor="review-search"
              className="mb-1.5 flex items-center gap-1.5 text-xs font-medium text-foreground/75"
            >
              <Search className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Search mock rows
            </label>
            <input
              id="review-search"
              type="search"
              value={searchQuery}
              onChange={(event) => setSearchQuery(event.target.value)}
              placeholder="Ref, organism, agent, stratum..."
              className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground placeholder:text-foreground/45"
            />
          </div>

          <div>
            <label
              htmlFor="review-table"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Source Table
            </label>
            <select
              id="review-table"
              value={tableFilter}
              onChange={(event) => setTableFilter(event.target.value)}
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All mock tables</option>
              {SOURCE_TABLES.map((table) => (
                <option key={table} value={table}>
                  {table}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label
              htmlFor="review-polarity"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Measure Polarity
            </label>
            <select
              id="review-polarity"
              value={polarityFilter}
              onChange={(event) =>
                setPolarityFilter(event.target.value as "" | MeasurePolarity)
              }
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All polarities</option>
              <option value="susceptible">Susceptible (S)</option>
              <option value="intermediate">Intermediate (I)</option>
              <option value="resistant">Resistant (R)</option>
              <option value="non_susceptible">Non-susceptible (NS)</option>
            </select>
          </div>

          <div>
            <label
              htmlFor="review-status"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Quality Status
            </label>
            <select
              id="review-status"
              value={statusFilter}
              onChange={(event) =>
                setStatusFilter(event.target.value as "" | ReviewQualityStatus)
              }
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All statuses</option>
              <option value="pending">Pending</option>
              <option value="verified">Verified</option>
              <option value="flagged">Flagged</option>
              <option value="excluded">Excluded</option>
            </select>
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-3 border-t border-border pt-3">
          <div className="flex flex-wrap items-center gap-2">
            <button
              type="button"
              aria-pressed={onlySmallN}
              onClick={() => setOnlySmallN((prev) => !prev)}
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
              aria-pressed={onlySuppressed}
              onClick={() => setOnlySuppressed((prev) => !prev)}
              className={cn(
                "inline-flex h-8 items-center gap-1.5 rounded-full border px-3 text-xs font-medium transition-colors",
                onlySuppressed
                  ? "border-primary/40 bg-light-green text-forest"
                  : "border-border bg-background text-foreground/75 hover:text-forest"
              )}
            >
              Suppressed % (NULL)
            </button>
            {hasFilters || showEmptyPreview ? (
              <button
                type="button"
                onClick={resetFilters}
                className="inline-flex h-8 items-center gap-1.5 rounded-full px-2.5 text-xs font-medium text-primary hover:bg-background hover:text-forest"
              >
                <RotateCcw className="h-3 w-3" aria-hidden="true" />
                Reset
              </button>
            ) : null}
          </div>

          <p className="text-xs text-foreground/65 tabular-nums" role="status">
            {showEmptyPreview
              ? "Previewing empty state (0 rows)"
              : `Showing ${filteredRows.length} of ${MOCK_REVIEW_OBSERVATIONS.length} mock preview rows`}
          </p>
        </div>
      </section>

      {/* Review queue table */}
      <section aria-labelledby="review-table-heading" className="space-y-3">
        <div className="flex flex-col gap-1 sm:flex-row sm:items-center sm:justify-between">
          <h2
            id="review-table-heading"
            className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
          >
            Staging Review Queue (Mock Preview)
          </h2>
          <p className="text-xs text-foreground/65">
            Select <span className="font-medium text-forest">Inspect</span> on
            any row to open the provenance drawer &amp; audit timeline.
          </p>
        </div>

        <DataTable
          caption="Mock curator review queue for antimicrobial surveillance records"
          columns={REVIEW_COLUMNS}
          emptyTitle={
            showEmptyPreview
              ? "No staged observations loaded"
              : "No mock rows match your filters"
          }
          emptyDescription={
            showEmptyPreview
              ? "This empty state previews how the review queue appears before staging records are fetched or after all filters clear."
              : "Adjust or reset your search and filter selections to view mock preview records."
          }
          emptyAction={
            <button
              type="button"
              onClick={resetFilters}
              className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-xs font-medium text-forest transition-colors hover:bg-background"
            >
              Reset preview filters
            </button>
          }
        >
          {filteredRows.length > 0
            ? filteredRows.map((row) => {
                const isSmallN =
                  row.numberTested !== null && row.numberTested < 30;

                return (
                  <tr
                    key={row.id}
                    className="transition-colors hover:bg-background/60"
                  >
                    <td className="whitespace-nowrap px-4 py-3 font-mono text-xs text-forest">
                      {row.sourceRowRef}
                    </td>
                    <td className="min-w-[210px] px-4 py-3">
                      <div className="font-medium italic text-forest">
                        {row.organismName}
                      </div>
                      <div className="text-xs text-foreground/65">
                        {row.stratumLabel}
                      </div>
                    </td>
                    <td className="whitespace-nowrap px-4 py-3">
                      <div className="text-sm text-foreground">
                        {row.antibioticName}
                      </div>
                      <div className="font-mono text-[11px] text-foreground/55">
                        {row.antibioticCode ?? "Code pending"}
                      </div>
                    </td>
                    <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs text-foreground tabular-nums">
                      {row.surveillancePeriod}
                    </td>
                    <td className="whitespace-nowrap px-4 py-3">
                      <MeasurePolarityBadge polarity={row.reportedMeasureType} />
                    </td>
                    <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs text-foreground tabular-nums">
                      <span>
                        {row.reportedNumerator ?? "—"} /{" "}
                        {row.numberTested ?? "—"}
                      </span>
                      {isSmallN ? (
                        <span
                          className="ml-1.5 inline-flex items-center whitespace-nowrap rounded border border-amber-300 bg-amber-50 px-1 py-0.5 font-sans text-[10px] font-medium text-amber-900"
                          title="Small denominator (n < 30)"
                        >
                          n&lt;30
                        </span>
                      ) : null}
                    </td>
                    <td className="whitespace-nowrap px-4 py-3 text-right font-mono text-xs tabular-nums">
                      {row.reportedPercentage === null ? (
                        <span
                          className="text-foreground/60"
                          title="Suppressed in source (NULL)"
                        >
                          —
                        </span>
                      ) : (
                        <span className="text-forest">
                          {row.reportedPercentage.toFixed(1)}%
                        </span>
                      )}
                    </td>
                    <td className="whitespace-nowrap px-4 py-3">
                      <ReviewStatusBadge status={row.dataQualityStatus} />
                    </td>
                    <td className="whitespace-nowrap px-4 py-3">
                      <PublicationBadge
                        eligible={row.publicationEligible}
                        published={row.isPublished}
                      />
                    </td>
                    <td className="whitespace-nowrap px-4 py-3 text-center">
                      <button
                        type="button"
                        onClick={(event) => {
                          lastInspectButtonRef.current = event.currentTarget;
                          setSelectedRow(row);
                        }}
                        className="inline-flex h-8 items-center gap-1.5 rounded-lg border border-border bg-surface px-2.5 text-xs font-medium text-forest transition-colors hover:border-primary/40 hover:bg-light-green/60"
                      >
                        <Eye className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
                        Inspect
                      </button>
                    </td>
                  </tr>
                );
              })
            : null}
        </DataTable>

        <p className="text-xs leading-relaxed text-foreground/65">
          Quarantined records (18 pilot rows and 9,289 legacy master CSV rows)
          remain excluded from curation workflows. No bulk-publish action is
          provided.
        </p>
      </section>

      <ProvenanceDrawer
        observation={selectedRow}
        onClose={() => setSelectedRow(null)}
        returnFocusRef={lastInspectButtonRef}
      />
    </div>
  );
}
