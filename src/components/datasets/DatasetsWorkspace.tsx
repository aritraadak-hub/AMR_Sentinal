"use client";

import { useMemo, useState } from "react";
import {
  CheckCircle2,
  ChevronDown,
  ChevronUp,
  Database,
  ExternalLink,
  FileCheck2,
  RotateCcw,
  Search,
} from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";
import { ErrorState } from "@/components/ui/ErrorState";
import { MetricCard } from "@/components/ui/MetricCard";
import type {
  PublishedDatasetsStatus,
} from "@/lib/surveillance/published-loader";

interface DatasetsWorkspaceProps {
  liveCatalog: PublishedDatasetsStatus;
}

function formatStatusLabel(value: string): string {
  return value
    .split("_")
    .map((part) => part.charAt(0).toUpperCase() + part.slice(1))
    .join(" ");
}

export function DatasetsWorkspace({ liveCatalog }: DatasetsWorkspaceProps) {
  const [query, setQuery] = useState("");
  const [sourceFilter, setSourceFilter] = useState("");
  const [expandedId, setExpandedId] = useState<string | null>(null);

  const sources = useMemo(
    () =>
      Object.values(liveCatalog.sourcesById).sort((a, b) =>
        a.name.localeCompare(b.name)
      ),
    [liveCatalog.sourcesById]
  );

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    return liveCatalog.datasets.filter((ds) => {
      if (sourceFilter && ds.data_source_id !== sourceFilter) return false;
      if (!q) return true;
      const src = liveCatalog.sourcesById[ds.data_source_id];
      const hay = [
        ds.title,
        ds.slug,
        ds.description ?? "",
        ds.version,
        src?.name ?? "",
        src?.acronym ?? "",
      ]
        .join(" ")
        .toLowerCase();
      return hay.includes(q);
    });
  }, [liveCatalog.datasets, liveCatalog.sourcesById, query, sourceFilter]);

  const totalRecordCount = useMemo(
    () =>
      filtered.reduce(
        (sum, ds) => sum + (typeof ds.record_count === "number" ? ds.record_count : 0),
        0
      ),
    [filtered]
  );

  const yearBounds = useMemo(() => {
    const starts = filtered
      .map((d) => d.coverage_start_year)
      .filter((y): y is number => typeof y === "number");
    const ends = filtered
      .map((d) => d.coverage_end_year)
      .filter((y): y is number => typeof y === "number");
    if (starts.length === 0 || ends.length === 0) return "—";
    return `${Math.min(...starts)}–${Math.max(...ends)}`;
  }, [filtered]);

  if (liveCatalog.status === "unavailable") {
    return (
      <ErrorState
        title="Published Dataset Catalog Unavailable"
        description={liveCatalog.message}
      />
    );
  }

  if (liveCatalog.status === "empty") {
    return (
      <EmptyState
        icon={<Database className="h-6 w-6" />}
        statusLabel="0 Published Datasets"
        title="No Verified Datasets Published Yet"
        description={liveCatalog.message}
      />
    );
  }

  return (
    <div className="space-y-6">
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <MetricCard
          label="Published Datasets"
          value={filtered.length.toLocaleString("en-US")}
          icon={<Database className="h-4 w-4" />}
          note="Verified via Supabase RLS"
        />
        <MetricCard
          label="Primary Sources"
          value={sources.length.toLocaleString("en-US")}
          icon={<FileCheck2 className="h-4 w-4" />}
          note="National surveillance networks"
        />
        <MetricCard
          label="Declared Records"
          value={
            totalRecordCount > 0
              ? totalRecordCount.toLocaleString("en-US")
              : "—"
          }
          icon={<CheckCircle2 className="h-4 w-4" />}
          note="Sum of non-null dataset metadata"
        />
        <MetricCard
          label="Coverage Span"
          value={yearBounds}
          icon={<FileCheck2 className="h-4 w-4" />}
          note="Surveillance report years"
        />
      </div>

      {/* Search & source filter */}
      <section
        aria-label="Published dataset filters"
        className="flex flex-col gap-3 rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)] sm:flex-row sm:items-end"
      >
        <div className="flex-1">
          <label
            htmlFor="datasets-search"
            className="mb-1.5 flex items-center gap-1.5 text-xs font-medium text-foreground/75"
          >
            <Search className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
            Search published datasets
          </label>
          <input
            id="datasets-search"
            type="search"
            value={query}
            onChange={(event) => setQuery(event.target.value)}
            placeholder="Title, slug, source network..."
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground placeholder:text-foreground/45"
          />
        </div>

        <div className="sm:w-72">
          <label
            htmlFor="datasets-source"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Primary Source
          </label>
          <select
            id="datasets-source"
            value={sourceFilter}
            onChange={(event) => setSourceFilter(event.target.value)}
            className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
          >
            <option value="">All sources ({sources.length})</option>
            {sources.map((src) => (
              <option key={src.id} value={src.id}>
                {src.acronym ? `${src.acronym} — ${src.name}` : src.name}
              </option>
            ))}
          </select>
        </div>

        {(query.trim() || sourceFilter) ? (
          <button
            type="button"
            onClick={() => {
              setQuery("");
              setSourceFilter("");
            }}
            className="inline-flex h-9 items-center gap-1.5 rounded-lg border border-border bg-surface px-3 text-xs font-medium text-forest hover:bg-background"
          >
            <RotateCcw className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
            Reset
          </button>
        ) : null}
      </section>

      <section aria-labelledby="datasets-list-heading" className="space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2
            id="datasets-list-heading"
            className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
          >
            Verified Published Datasets
          </h2>
          <p className="text-xs text-foreground/65 tabular-nums" role="status">
            Showing {filtered.length} of {liveCatalog.datasets.length} published
            dataset{liveCatalog.datasets.length === 1 ? "" : "s"}
          </p>
        </div>

        {filtered.length === 0 ? (
          <EmptyState
            icon={<Database className="h-6 w-6" />}
            statusLabel="No Matches"
            title="No published datasets match your filters"
            description="Clear your search text or reset the source filter to browse all verified datasets."
          />
        ) : (
          <div className="grid grid-cols-1 gap-4 lg:grid-cols-2">
            {filtered.map((ds) => {
              const source = liveCatalog.sourcesById[ds.data_source_id];
              const expanded = expandedId === ds.id;
              return (
                <article
                  key={ds.id}
                  className="flex flex-col rounded-xl border border-border bg-surface p-5 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
                >
                  <div className="flex flex-wrap items-start justify-between gap-2">
                    <span className="rounded bg-background px-2 py-0.5 font-mono text-[11px] font-medium text-forest">
                      v{ds.version}
                    </span>
                    <span className="inline-flex items-center gap-1 rounded-full border border-primary/30 bg-light-green px-2.5 py-0.5 text-[11px] font-medium text-forest">
                      <CheckCircle2 className="h-3 w-3" aria-hidden="true" />
                      Published · {formatStatusLabel(ds.validation_status)}
                    </span>
                  </div>

                  <h3 className="mt-3 text-base font-semibold tracking-tight text-forest">
                    {ds.title}
                  </h3>
                  <p className="mt-1 text-xs text-foreground/70">
                    {source
                      ? `${source.name}${source.acronym ? ` (${source.acronym})` : ""}`
                      : "Verified surveillance source"}
                  </p>

                  {ds.description ? (
                    <p className="mt-2.5 text-sm leading-relaxed text-foreground/80">
                      {ds.description}
                    </p>
                  ) : null}

                  <dl className="mt-4 grid grid-cols-2 gap-3 rounded-lg border border-border bg-background/50 p-3 text-xs">
                    <div>
                      <dt className="text-foreground/60">Coverage</dt>
                      <dd className="mt-0.5 font-mono font-medium text-forest tabular-nums">
                        {ds.coverage_start_year && ds.coverage_end_year
                          ? ds.coverage_start_year === ds.coverage_end_year
                            ? ds.coverage_start_year
                            : `${ds.coverage_start_year}–${ds.coverage_end_year}`
                          : "—"}
                      </dd>
                    </div>
                    <div>
                      <dt className="text-foreground/60">Record Metadata</dt>
                      <dd className="mt-0.5 font-mono font-medium text-forest tabular-nums">
                        {ds.record_count !== null
                          ? ds.record_count.toLocaleString("en-US")
                          : "—"}
                      </dd>
                    </div>
                  </dl>

                  <div className="mt-4 flex flex-wrap items-center justify-between gap-2">
                    {ds.source_url ? (
                      <a
                        href={ds.source_url}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="inline-flex items-center gap-1.5 text-xs font-medium text-primary underline decoration-primary/35 underline-offset-2 hover:text-forest"
                      >
                        Official Source Report
                        <ExternalLink className="h-3.5 w-3.5" aria-hidden="true" />
                      </a>
                    ) : (
                      <span className="text-xs text-foreground/55">
                        No external URL recorded
                      </span>
                    )}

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
                          {ds.license_name ?? "—"}
                        </dd>
                      </div>
                      <div className="flex flex-col gap-0.5 sm:flex-row sm:justify-between sm:gap-4">
                        <dt className="shrink-0 text-foreground/60">
                          SHA-256
                        </dt>
                        <dd className="break-all font-mono text-[11px] text-forest sm:text-right">
                          {ds.checksum_sha256 ?? "—"}
                        </dd>
                      </div>
                      {ds.citation_text ? (
                        <div className="border-t border-border pt-2">
                          <dt className="text-foreground/60">
                            Source Citation
                          </dt>
                          <dd className="mt-0.5 leading-relaxed text-foreground/80">
                            {ds.citation_text}
                          </dd>
                        </div>
                      ) : null}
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
