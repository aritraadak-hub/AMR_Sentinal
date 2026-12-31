"use client";

import { useMemo, useState } from "react";
import {
  Check,
  ChevronDown,
  ChevronUp,
  Copy,
  Download,
  FileJson,
  FileSpreadsheet,
  Quote,
} from "lucide-react";
import {
  buildExportFilename,
  formatCitations,
  type ExportMetadata,
} from "@/lib/export/research-export";
import { triggerBrowserDownload } from "@/lib/export/research-export";
import { cn } from "@/lib/cn";

type CitationFormat = "apa" | "bibtex" | "plainText";

const CITATION_LABELS: Record<CitationFormat, string> = {
  apa: "APA",
  bibtex: "BibTeX",
  plainText: "Plain Text",
};

interface ResearchExportPanelProps {
  metadata: ExportMetadata;
  viewSlug: string;
  disabled?: boolean;
  onBuildCsv: (metaWithTimestamp: ExportMetadata) => string;
  onBuildJson: (metaWithTimestamp: ExportMetadata) => string;
}

/**
 * Reusable offline export & citation panel for Explorer, Trends, and Dashboard.
 * Preserves polarity labels, denominators, methodology notes, and synthetic
 * demo disclosures without inventing authors, journals, or DOIs.
 */
export function ResearchExportPanel({
  metadata,
  viewSlug,
  disabled = false,
  onBuildCsv,
  onBuildJson,
}: ResearchExportPanelProps) {
  const [citationOpen, setCitationOpen] = useState(false);
  const [citationFormat, setCitationFormat] = useState<CitationFormat>("apa");
  const [copied, setCopied] = useState(false);
  const [lastActionNote, setLastActionNote] = useState<string | null>(null);

  const citations = useMemo(() => {
    const stableDate = metadata.generatedAt ?? "2026-12-31";
    return formatCitations({ ...metadata, generatedAt: stableDate });
  }, [metadata]);

  function handleDownload(extension: "csv" | "json") {
    if (disabled) return;
    const generatedAt = new Date().toISOString();
    const metaWithTime: ExportMetadata = { ...metadata, generatedAt };
    const filename = buildExportFilename(
      viewSlug,
      metadata.measureCode,
      extension,
      metadata.syntheticDemo,
      generatedAt
    );

    if (extension === "csv") {
      triggerBrowserDownload(
        onBuildCsv(metaWithTime),
        filename,
        "text/csv;charset=utf-8"
      );
    } else {
      triggerBrowserDownload(
        onBuildJson(metaWithTime),
        filename,
        "application/json;charset=utf-8"
      );
    }

    setLastActionNote(`Downloaded ${filename}`);
  }

  async function handleCopyCitation() {
    const text = citations[citationFormat];
    try {
      await navigator.clipboard.writeText(text);
      setCopied(true);
      setLastActionNote(`Copied ${CITATION_LABELS[citationFormat]} citation`);
      setTimeout(() => setCopied(false), 2000);
    } catch {
      setLastActionNote("Clipboard unavailable — select and copy text manually.");
    }
  }

  return (
    <section
      aria-label="Research export and citation tools"
      className="rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
    >
      <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
        <div className="min-w-0">
          <h2 className="text-xs font-semibold uppercase tracking-[0.06em] text-forest">
            Research Export &amp; Citation ({metadata.measureCode})
          </h2>
          <p className="mt-0.5 text-xs text-foreground/65">
            {disabled
              ? `No ${metadata.measureLabel} records to export — downloads disabled.`
              : `Exports preserve ${metadata.measureLabel}, AST denominators, null gaps, and synthetic-demo notices.`}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <button
            type="button"
            disabled={disabled}
            onClick={() => handleDownload("csv")}
            className="inline-flex h-8 items-center gap-1.5 rounded-lg border border-border bg-surface px-3 text-xs font-medium text-forest transition-colors hover:bg-light-green/50 disabled:cursor-not-allowed disabled:opacity-45"
          >
            <FileSpreadsheet className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
            <span>Export CSV</span>
            <Download className="h-3 w-3 text-foreground/50" aria-hidden="true" />
          </button>

          <button
            type="button"
            disabled={disabled}
            onClick={() => handleDownload("json")}
            className="inline-flex h-8 items-center gap-1.5 rounded-lg border border-border bg-surface px-3 text-xs font-medium text-forest transition-colors hover:bg-light-green/50 disabled:cursor-not-allowed disabled:opacity-45"
          >
            <FileJson className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
            <span>Export JSON</span>
            <Download className="h-3 w-3 text-foreground/50" aria-hidden="true" />
          </button>

          <button
            type="button"
            aria-expanded={citationOpen}
            onClick={() => setCitationOpen((prev) => !prev)}
            className="inline-flex h-8 items-center gap-1.5 rounded-lg border border-primary/30 bg-light-green/60 px-3 text-xs font-medium text-forest transition-colors hover:bg-light-green"
          >
            <Quote className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
            <span>Cite Export</span>
            {citationOpen ? (
              <ChevronUp className="h-3.5 w-3.5" aria-hidden="true" />
            ) : (
              <ChevronDown className="h-3.5 w-3.5" aria-hidden="true" />
            )}
          </button>
        </div>
      </div>

      {lastActionNote ? (
        <p
          role="status"
          aria-live="polite"
          className="mt-2 break-all text-[11px] font-medium text-primary"
        >
          {lastActionNote}
        </p>
      ) : null}

      {citationOpen ? (
        <div className="mt-3 space-y-3 border-t border-border pt-3">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div
              role="tablist"
              aria-label="Citation format"
              className="inline-flex rounded-lg border border-border bg-background/60 p-0.5"
            >
              {(["apa", "bibtex", "plainText"] as const).map((fmt) => {
                const active = citationFormat === fmt;
                return (
                  <button
                    key={fmt}
                    type="button"
                    role="tab"
                    aria-selected={active}
                    onClick={() => {
                      setCitationFormat(fmt);
                      setCopied(false);
                    }}
                    className={cn(
                      "rounded-md px-2.5 py-1 text-xs font-medium transition-colors",
                      active
                        ? "bg-surface text-forest shadow-[0_1px_2px_0_rgba(20,83,45,0.08)]"
                        : "text-foreground/65 hover:text-forest"
                    )}
                  >
                    {CITATION_LABELS[fmt]}
                  </button>
                );
              })}
            </div>

            <button
              type="button"
              onClick={handleCopyCitation}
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
                  Copy {CITATION_LABELS[citationFormat]}
                </>
              )}
            </button>
          </div>

          <pre className="w-full overflow-x-auto whitespace-pre-wrap break-words rounded-lg border border-border bg-background/60 p-3 font-mono text-[11px] leading-relaxed text-forest">
            {citations[citationFormat]}
          </pre>

          <p className="text-[11px] text-foreground/60">
            Generated strictly from available platform metadata — no authors,
            journals, or DOIs are fabricated. Clearly tagged as synthetic
            demonstration data.
          </p>
        </div>
      ) : null}
    </section>
  );
}
