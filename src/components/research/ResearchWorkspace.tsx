"use client";

import { useMemo, useState } from "react";
import {
  BookOpen,
  Check,
  ChevronDown,
  ChevronUp,
  Copy,
  Info,
  Quote,
  RotateCcw,
  Search,
  X,
} from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";
import {
  DEMO_RESEARCH_RECORDS,
  RESEARCH_CATEGORY_LABELS,
  RESEARCH_DOCUMENT_TYPE_LABELS,
  filterResearchRecords,
  formatLibraryCitation,
  type DemoResearchRecord,
  type ResearchCategory,
  type ResearchCitationFormat,
  type ResearchDocumentType,
  type ResearchFilters,
} from "@/lib/mock/library-demo";
import { cn } from "@/lib/cn";

const EMPTY_FILTERS: ResearchFilters = {
  query: "",
  category: "",
  year: "",
  documentType: "",
};

const FORMAT_LABELS: Record<ResearchCitationFormat, string> = {
  apa: "APA",
  bibtex: "BibTeX",
  plainText: "Plain Text",
};

function ReferenceCard({ record }: { record: DemoResearchRecord }) {
  const [citeOpen, setCiteOpen] = useState(false);
  const [format, setFormat] = useState<ResearchCitationFormat>("apa");
  const [copied, setCopied] = useState(false);
  const [copyNote, setCopyNote] = useState<string | null>(null);

  const citationText = useMemo(
    () => formatLibraryCitation(record, format),
    [format, record]
  );

  async function handleCopy() {
    try {
      await navigator.clipboard.writeText(citationText);
      setCopied(true);
      setCopyNote(`Copied ${FORMAT_LABELS[format]} template citation`);
      setTimeout(() => setCopied(false), 2000);
    } catch {
      setCopyNote("Clipboard unavailable — copy text manually.");
    }
  }

  return (
    <article className="rounded-xl border border-border bg-surface p-5 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]">
      <div className="flex flex-wrap items-start justify-between gap-2">
        <div className="flex flex-wrap items-center gap-1.5">
          <span className="rounded bg-background px-1.5 py-0.5 font-mono text-[11px] font-medium text-forest">
            {record.id}
          </span>
          <span className="rounded-full border border-border bg-background px-2 py-0.5 text-[10px] font-semibold uppercase tracking-[0.05em] text-foreground/65">
            Synthetic Template
          </span>
        </div>
        <span className="rounded-full border border-primary/25 bg-light-green/60 px-2.5 py-0.5 text-[11px] font-medium text-forest">
          {RESEARCH_CATEGORY_LABELS[record.category]}
        </span>
      </div>

      <h3 className="mt-3 text-base font-semibold tracking-tight text-forest">
        {record.title}
      </h3>
      <p className="mt-1 text-xs text-foreground/70">
        {RESEARCH_DOCUMENT_TYPE_LABELS[record.documentType]} · Year:{" "}
        <span className="font-mono tabular-nums">
          {record.year === null ? "—" : record.year}
        </span>
      </p>

      <p className="mt-2.5 text-sm leading-relaxed text-foreground/80">
        {record.scopeNote}
      </p>

      <dl className="mt-3 grid grid-cols-1 gap-2 rounded-lg border border-border bg-background/50 p-3 text-xs sm:grid-cols-3">
        <div>
          <dt className="text-foreground/60">Authors</dt>
          <dd className="mt-0.5 font-medium text-foreground/80">
            {record.authorLabel}
          </dd>
        </div>
        <div>
          <dt className="text-foreground/60">Venue / Body</dt>
          <dd className="mt-0.5 font-medium text-foreground/80">
            {record.venueLabel}
          </dd>
        </div>
        <div>
          <dt className="text-foreground/60">DOI / URL</dt>
          <dd className="mt-0.5 font-medium text-foreground/80">
            {record.identifierLabel}
          </dd>
        </div>
      </dl>

      <div className="mt-3 flex flex-wrap items-center justify-between gap-2">
        <div className="flex flex-wrap items-center gap-1.5">
          {record.tags.map((tag) => (
            <span
              key={tag}
              className="rounded border border-border bg-background px-2 py-0.5 font-mono text-[10px] text-foreground/70"
            >
              {tag}
            </span>
          ))}
        </div>

        <button
          type="button"
          aria-expanded={citeOpen}
          onClick={() => setCiteOpen((prev) => !prev)}
          className="inline-flex h-8 items-center gap-1.5 rounded-lg border border-primary/30 bg-light-green/60 px-3 text-xs font-medium text-forest transition-colors hover:bg-light-green"
        >
          <Quote className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
          <span>Cite Template</span>
          {citeOpen ? (
            <ChevronUp className="h-3.5 w-3.5" aria-hidden="true" />
          ) : (
            <ChevronDown className="h-3.5 w-3.5" aria-hidden="true" />
          )}
        </button>
      </div>

      {citeOpen ? (
        <div className="mt-3 space-y-2.5 border-t border-border pt-3">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div
              role="tablist"
              aria-label={`Citation format for ${record.id}`}
              className="inline-flex rounded-lg border border-border bg-background/60 p-0.5"
            >
              {(["apa", "bibtex", "plainText"] as const).map((fmt) => {
                const active = format === fmt;
                return (
                  <button
                    key={fmt}
                    type="button"
                    role="tab"
                    aria-selected={active}
                    onClick={() => {
                      setFormat(fmt);
                      setCopied(false);
                      setCopyNote(null);
                    }}
                    className={cn(
                      "rounded-md px-2.5 py-1 text-xs font-medium transition-colors",
                      active
                        ? "bg-surface text-forest shadow-[0_1px_2px_0_rgba(20,83,45,0.08)]"
                        : "text-foreground/65 hover:text-forest"
                    )}
                  >
                    {FORMAT_LABELS[fmt]}
                  </button>
                );
              })}
            </div>

            <button
              type="button"
              onClick={handleCopy}
              className="inline-flex h-8 items-center gap-1.5 rounded-lg bg-primary px-3 text-xs font-medium text-white transition-colors hover:bg-forest"
            >
              {copied ? (
                <>
                  <Check className="h-3.5 w-3.5" aria-hidden="true" />
                  Copied
                </>
              ) : (
                <>
                  <Copy className="h-3.5 w-3.5" aria-hidden="true" />
                  Copy {FORMAT_LABELS[format]}
                </>
              )}
            </button>
          </div>

          <pre className="w-full overflow-x-auto whitespace-pre-wrap break-words rounded-lg border border-border bg-background/60 p-3 font-mono text-[11px] leading-relaxed text-forest">
            {citationText}
          </pre>

          {copyNote ? (
            <p role="status" aria-live="polite" className="text-[11px] font-medium text-primary">
              {copyNote}
            </p>
          ) : null}
        </div>
      ) : null}
    </article>
  );
}

export function ResearchWorkspace() {
  const [filters, setFilters] = useState<ResearchFilters>(EMPTY_FILTERS);

  const filtered = useMemo(
    () => filterResearchRecords(DEMO_RESEARCH_RECORDS, filters),
    [filters]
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
  if (filters.category) {
    activeChips.push({
      id: "category",
      label: `Category: ${RESEARCH_CATEGORY_LABELS[filters.category]}`,
      onRemove: () => setFilters((prev) => ({ ...prev, category: "" })),
    });
  }
  if (filters.year) {
    activeChips.push({
      id: "year",
      label: `Year: ${filters.year === "unspecified" ? "Unspecified" : filters.year}`,
      onRemove: () => setFilters((prev) => ({ ...prev, year: "" })),
    });
  }
  if (filters.documentType) {
    activeChips.push({
      id: "type",
      label: `Type: ${RESEARCH_DOCUMENT_TYPE_LABELS[filters.documentType]}`,
      onRemove: () => setFilters((prev) => ({ ...prev, documentType: "" })),
    });
  }

  return (
    <div className="space-y-6">
      {/* Honest anti-fabrication notice */}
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
            Synthetic Template Records Only — Zero Fabricated References.
          </strong>{" "}
          This offline preview contains structural placeholder slots only — no
          real papers, invented authors, journals, DOIs, or fake URLs. Verified
          bibliographic records will be added only after curation.
        </p>
      </div>

      {/* Search & filters */}
      <section
        aria-label="Research library filters"
        className="space-y-3 rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
      >
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-[1.5fr_1fr_0.8fr_1fr]">
          <div>
            <label
              htmlFor="research-search"
              className="mb-1.5 flex items-center gap-1.5 text-xs font-medium text-foreground/75"
            >
              <Search className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Search templates
            </label>
            <input
              id="research-search"
              type="search"
              value={filters.query}
              onChange={(event) =>
                setFilters((prev) => ({ ...prev, query: event.target.value }))
              }
              placeholder="Title, ID, category, or tag..."
              className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground placeholder:text-foreground/45"
            />
          </div>

          <div>
            <label
              htmlFor="research-category"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Category
            </label>
            <select
              id="research-category"
              value={filters.category}
              onChange={(event) =>
                setFilters((prev) => ({
                  ...prev,
                  category: event.target.value as "" | ResearchCategory,
                }))
              }
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All categories</option>
              {(
                Object.keys(RESEARCH_CATEGORY_LABELS) as ResearchCategory[]
              ).map((key) => (
                <option key={key} value={key}>
                  {RESEARCH_CATEGORY_LABELS[key]}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label
              htmlFor="research-year"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Year
            </label>
            <select
              id="research-year"
              value={filters.year}
              onChange={(event) =>
                setFilters((prev) => ({ ...prev, year: event.target.value }))
              }
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground tabular-nums"
            >
              <option value="">All years</option>
              <option value="2024">2024</option>
              <option value="2023">2023</option>
              <option value="unspecified">Unspecified (—)</option>
            </select>
          </div>

          <div>
            <label
              htmlFor="research-type"
              className="mb-1.5 block text-xs font-medium text-foreground/75"
            >
              Document Type
            </label>
            <select
              id="research-type"
              value={filters.documentType}
              onChange={(event) =>
                setFilters((prev) => ({
                  ...prev,
                  documentType: event.target.value as "" | ResearchDocumentType,
                }))
              }
              className="h-9 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground"
            >
              <option value="">All types</option>
              {(
                Object.keys(
                  RESEARCH_DOCUMENT_TYPE_LABELS
                ) as ResearchDocumentType[]
              ).map((key) => (
                <option key={key} value={key}>
                  {RESEARCH_DOCUMENT_TYPE_LABELS[key]}
                </option>
              ))}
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
            Showing {filtered.length} of {DEMO_RESEARCH_RECORDS.length} synthetic
            template records
          </p>
        </div>
      </section>

      {/* Template cards */}
      <section aria-labelledby="research-templates-heading" className="space-y-3">
        <h2
          id="research-templates-heading"
          className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
        >
          Reference Template Slots
        </h2>
      {filtered.length === 0 ? (
        <div className="rounded-xl border border-border bg-surface p-6">
          <EmptyState
            icon={<BookOpen className="h-6 w-6" />}
            statusLabel="No Matches"
            title="No template records match your filters"
            description="Adjust your search or reset active filters to view placeholder reference slots."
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
        <div className="space-y-4">
          {filtered.map((record) => (
            <ReferenceCard key={record.id} record={record} />
          ))}
        </div>
      )}
      </section>
    </div>
  );
}
