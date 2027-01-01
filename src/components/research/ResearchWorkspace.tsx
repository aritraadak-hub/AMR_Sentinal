"use client";

import { useMemo, useState } from "react";
import {
  BookOpen,
  Check,
  ChevronDown,
  ChevronUp,
  Copy,
  ExternalLink,
  Quote,
  Search,
} from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";
import { ErrorState } from "@/components/ui/ErrorState";
import type {
  PublishedDatasetEntry,
  PublishedDataSourceEntry,
  PublishedDataSourcesStatus,
} from "@/lib/surveillance/published-loader";
import { cn } from "@/lib/cn";

type CitationFormat = "apa" | "bibtex" | "plainText";

const FORMAT_LABELS: Record<CitationFormat, string> = {
  apa: "APA",
  bibtex: "BibTeX",
  plainText: "Plain Text",
};

function formatSourceType(raw: string): string {
  return raw
    .split("_")
    .map((p) => p.charAt(0).toUpperCase() + p.slice(1))
    .join(" ");
}

function buildHonestCitation(
  source: PublishedDataSourceEntry,
  datasets: PublishedDatasetEntry[],
  format: CitationFormat
): string {
  const years = datasets
    .flatMap((d) => [d.coverage_start_year, d.coverage_end_year])
    .filter((y): y is number => typeof y === "number");
  const yearLabel =
    years.length > 0
      ? Math.min(...years) === Math.max(...years)
        ? String(Math.min(...years))
        : `${Math.min(...years)}–${Math.max(...years)}`
      : "n.d.";
  const org = source.acronym ? `${source.name} (${source.acronym})` : source.name;
  const url = source.official_url ?? "";

  if (format === "bibtex") {
    const key = source.code.replace(/[^a-z0-9]/gi, "_");
    return [
      `@techreport{amr_sentinel_${key},`,
      `  author = {${source.name}},`,
      `  title  = {Surveillance Reports (${yearLabel})},`,
      `  year   = {${years.length > 0 ? Math.max(...years) : "n.d."}},`,
      ...(url ? [`  url    = {${url}},`] : []),
      `  note   = {Retrieved via AMR Sentinel read-only RLS}`,
      `}`,
    ].join("\n");
  }

  if (format === "plainText") {
    return `${org}. Surveillance Reports (${yearLabel}).${url ? ` ${url}` : ""}`;
  }

  if (source.citation_template && source.citation_template.trim().length > 0) {
    return source.citation_template;
  }
  return `${org}. (${yearLabel}). Antimicrobial resistance surveillance reports.${url ? ` ${url}` : ""}`;
}

function SourceCitationCard({
  source,
  datasets,
}: {
  source: PublishedDataSourceEntry;
  datasets: PublishedDatasetEntry[];
}) {
  const [citeOpen, setCiteOpen] = useState(false);
  const [format, setFormat] = useState<CitationFormat>("apa");
  const [copied, setCopied] = useState(false);
  const [copyNote, setCopyNote] = useState<string | null>(null);

  const citationText = useMemo(
    () => buildHonestCitation(source, datasets, format),
    [source, datasets, format]
  );

  async function handleCopy() {
    try {
      await navigator.clipboard.writeText(citationText);
      setCopied(true);
      setCopyNote(`Copied ${FORMAT_LABELS[format]} citation`);
      setTimeout(() => setCopied(false), 2000);
    } catch {
      setCopyNote("Clipboard unavailable — copy text manually.");
    }
  }

  return (
    <article className="rounded-xl border border-border bg-surface p-5 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]">
      <div className="flex flex-wrap items-start justify-between gap-2">
        <span className="rounded bg-background px-2 py-0.5 font-mono text-[11px] font-medium text-forest">
          {source.code}
        </span>
        <span className="rounded-full border border-primary/25 bg-light-green/60 px-2.5 py-0.5 text-[11px] font-medium text-forest">
          {formatSourceType(source.source_type)}
        </span>
      </div>

      <h3 className="mt-3 text-base font-semibold tracking-tight text-forest">
        {source.name}
        {source.acronym ? ` (${source.acronym})` : ""}
      </h3>

      {source.description ? (
        <p className="mt-2 text-sm leading-relaxed text-foreground/80">
          {source.description}
        </p>
      ) : null}

      {datasets.length > 0 ? (
        <div className="mt-4 space-y-1.5 rounded-lg border border-border bg-background/50 p-3">
          <p className="text-[11px] font-semibold uppercase tracking-[0.06em] text-foreground/60">
            Linked Published Datasets ({datasets.length})
          </p>
          <ul className="space-y-1 text-xs text-foreground/85">
            {datasets.map((ds) => (
              <li
                key={ds.id}
                className="flex flex-wrap items-center justify-between gap-2"
              >
                <span className="font-medium text-forest">{ds.title}</span>
                <span className="font-mono text-[11px] text-foreground/65 tabular-nums">
                  {ds.coverage_start_year && ds.coverage_end_year
                    ? ds.coverage_start_year === ds.coverage_end_year
                      ? ds.coverage_start_year
                      : `${ds.coverage_start_year}–${ds.coverage_end_year}`
                    : "—"}
                </span>
              </li>
            ))}
          </ul>
        </div>
      ) : null}

      <div className="mt-4 flex flex-wrap items-center justify-between gap-2">
        {source.official_url ? (
          <a
            href={source.official_url}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center gap-1.5 text-xs font-medium text-primary underline decoration-primary/35 underline-offset-2 hover:text-forest"
          >
            Official Repository
            <ExternalLink className="h-3.5 w-3.5" aria-hidden="true" />
          </a>
        ) : (
          <span className="text-xs text-foreground/55">
            No repository URL recorded
          </span>
        )}

        <button
          type="button"
          aria-expanded={citeOpen}
          onClick={() => setCiteOpen((prev) => !prev)}
          className="inline-flex h-8 items-center gap-1.5 rounded-lg border border-border bg-surface px-2.5 text-xs font-medium text-forest transition-colors hover:bg-light-green/50"
        >
          <Quote className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
          <span>Cite Source</span>
          {citeOpen ? (
            <ChevronUp className="h-3.5 w-3.5" aria-hidden="true" />
          ) : (
            <ChevronDown className="h-3.5 w-3.5" aria-hidden="true" />
          )}
        </button>
      </div>

      {citeOpen ? (
        <div className="mt-3 space-y-2.5 rounded-lg border border-border bg-background/40 p-3">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div
              className="inline-flex rounded-lg border border-border bg-surface p-0.5"
              role="tablist"
              aria-label="Citation format"
            >
              {(["apa", "bibtex", "plainText"] as CitationFormat[]).map((f) => (
                <button
                  key={f}
                  type="button"
                  role="tab"
                  aria-selected={format === f}
                  onClick={() => {
                    setFormat(f);
                    setCopyNote(null);
                  }}
                  className={cn(
                    "rounded-md px-2.5 py-1 text-[11px] font-medium transition-colors",
                    format === f
                      ? "bg-forest text-white"
                      : "text-foreground/75 hover:text-forest"
                  )}
                >
                  {FORMAT_LABELS[f]}
                </button>
              ))}
            </div>
            <button
              type="button"
              onClick={handleCopy}
              className="inline-flex h-7 items-center gap-1 rounded-md border border-border bg-surface px-2.5 text-[11px] font-medium text-forest hover:bg-light-green/50"
            >
              {copied ? (
                <Check className="h-3 w-3 text-primary" aria-hidden="true" />
              ) : (
                <Copy className="h-3 w-3 text-primary" aria-hidden="true" />
              )}
              {copied ? "Copied" : "Copy"}
            </button>
          </div>
          <pre className="overflow-x-auto whitespace-pre-wrap break-words rounded-md border border-border bg-surface p-2.5 font-mono text-[11px] leading-relaxed text-forest">
            {citationText}
          </pre>
          {copyNote ? (
            <p className="text-[11px] font-medium text-primary" role="status">
              {copyNote}
            </p>
          ) : null}
        </div>
      ) : null}
    </article>
  );
}

export function ResearchWorkspace({
  liveSources,
}: {
  liveSources: PublishedDataSourcesStatus;
}) {
  const [query, setQuery] = useState("");

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return liveSources.sources;
    return liveSources.sources.filter((src) => {
      const dsTitles = (liveSources.datasetsBySourceId[src.id] ?? [])
        .map((d) => d.title)
        .join(" ");
      return [src.name, src.acronym ?? "", src.code, src.description ?? "", dsTitles]
        .join(" ")
        .toLowerCase()
        .includes(q);
    });
  }, [liveSources.datasetsBySourceId, liveSources.sources, query]);

  if (liveSources.status === "unavailable") {
    return (
      <ErrorState
        title="Published Source Library Unavailable"
        description={liveSources.message}
      />
    );
  }

  if (liveSources.status === "empty") {
    return (
      <EmptyState
        icon={<BookOpen className="h-6 w-6" />}
        statusLabel="0 Published Sources"
        title="No Primary Surveillance Sources Published Yet"
        description={liveSources.message}
      />
    );
  }

  return (
    <div className="space-y-6">
      <section
        aria-label="Search published sources"
        className="rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
      >
        <label
          htmlFor="research-search"
          className="mb-1.5 flex items-center gap-1.5 text-xs font-medium text-foreground/75"
        >
          <Search className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
          Search primary surveillance sources &amp; reports
        </label>
        <input
          id="research-search"
          type="search"
          value={query}
          onChange={(event) => setQuery(event.target.value)}
          placeholder="ICMR-AMRSN, NARS-Net, report year..."
          className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground placeholder:text-foreground/45"
        />
      </section>

      <section aria-labelledby="sources-heading" className="space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2
            id="sources-heading"
            className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
          >
            Verified Primary Surveillance Sources
          </h2>
          <p className="text-xs text-foreground/65 tabular-nums" role="status">
            Showing {filtered.length} of {liveSources.sources.length} source
            {liveSources.sources.length === 1 ? "" : "s"}
          </p>
        </div>

        {filtered.length === 0 ? (
          <EmptyState
            icon={<BookOpen className="h-6 w-6" />}
            statusLabel="No Matches"
            title="No sources match your search"
            description="Clear the search field to view all verified primary surveillance sources."
          />
        ) : (
          <div className="grid grid-cols-1 gap-4 lg:grid-cols-2">
            {filtered.map((source) => (
              <SourceCitationCard
                key={source.id}
                source={source}
                datasets={liveSources.datasetsBySourceId[source.id] ?? []}
              />
            ))}
          </div>
        )}
      </section>
    </div>
  );
}
