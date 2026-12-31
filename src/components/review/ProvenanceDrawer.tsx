"use client";

import { useEffect, useRef, type RefObject } from "react";
import {
  AlertTriangle,
  Ban,
  CheckCircle2,
  FileText,
  Flag,
  Lock,
  ShieldCheck,
  X,
} from "lucide-react";
import { AuditTimeline } from "@/components/review/AuditTimeline";
import { MeasurePolarityBadge } from "@/components/review/MeasurePolarityBadge";
import {
  PublicationBadge,
  ReviewStatusBadge,
} from "@/components/review/ReviewStatusBadge";
import {
  MOCK_AUDIT_EVENTS,
  type MockReviewObservation,
} from "@/lib/mock/auth-preview";

interface ProvenanceDrawerProps {
  observation: MockReviewObservation | null;
  onClose: () => void;
  returnFocusRef: RefObject<HTMLButtonElement | null>;
}

function formatNumber(value: number | null, suffix = ""): string {
  if (value === null) return "—";
  return `${value}${suffix}`;
}

export function ProvenanceDrawer({
  observation,
  onClose,
  returnFocusRef,
}: ProvenanceDrawerProps) {
  const closeButtonRef = useRef<HTMLButtonElement>(null);
  const panelRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!observation) return;

    const triggerEl = returnFocusRef.current;
    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    closeButtonRef.current?.focus();

    function handleKeyDown(event: KeyboardEvent) {
      if (event.key === "Escape") {
        event.preventDefault();
        onClose();
        return;
      }

      if (event.key !== "Tab" || !panelRef.current) return;
      const focusables = Array.from(
        panelRef.current.querySelectorAll<HTMLElement>(
          'a[href], button:not([disabled]), input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])'
        )
      );
      if (focusables.length === 0) return;
      const first = focusables[0];
      const last = focusables[focusables.length - 1];

      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last?.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first?.focus();
      }
    }

    document.addEventListener("keydown", handleKeyDown);
    return () => {
      document.removeEventListener("keydown", handleKeyDown);
      document.body.style.overflow = previousOverflow;
      triggerEl?.focus();
    };
  }, [observation, onClose, returnFocusRef]);

  if (!observation) return null;

  const isNonResistant = observation.reportedMeasureType !== "resistant";

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-labelledby="provenance-drawer-title"
      className="fixed inset-0 z-50 flex justify-end"
    >
      {/* Backdrop */}
      <button
        type="button"
        aria-label="Close provenance drawer"
        onClick={onClose}
        className="fixed inset-0 bg-forest/30"
      />

      {/* Drawer panel */}
      <div
        ref={panelRef}
        className="relative z-10 flex h-full w-full max-w-[520px] flex-col border-l border-border bg-surface shadow-xl"
      >
        {/* Header */}
        <div className="flex shrink-0 items-start justify-between gap-3 border-b border-border px-5 py-4">
          <div className="min-w-0">
            <div className="flex flex-wrap items-center gap-2">
              <span className="rounded bg-background px-1.5 py-0.5 font-mono text-[11px] font-medium text-forest">
                {observation.sourceRowRef}
              </span>
              <span className="rounded-full border border-border bg-background px-2 py-0.5 text-[10px] font-semibold uppercase tracking-[0.06em] text-foreground/65">
                Mock Preview
              </span>
            </div>
            <h2
              id="provenance-drawer-title"
              className="mt-1.5 text-base font-semibold tracking-tight text-forest"
            >
              Provenance &amp; Polarity Inspection
            </h2>
            <p className="mt-0.5 text-xs text-foreground/70">
              <span className="italic">{observation.organismName}</span> ·{" "}
              {observation.antibioticName} ({observation.surveillancePeriod})
            </p>
          </div>
          <button
            ref={closeButtonRef}
            type="button"
            onClick={onClose}
            aria-label="Close provenance drawer"
            className="inline-flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border border-border bg-surface text-forest transition-colors hover:bg-background"
          >
            <X className="h-5 w-5" aria-hidden="true" />
          </button>
        </div>

        {/* Scrollable body */}
        <div className="flex-1 space-y-6 overflow-y-auto px-5 py-5">
          {/* Status badges */}
          <div className="flex flex-wrap items-center gap-2">
            <MeasurePolarityBadge polarity={observation.reportedMeasureType} />
            <ReviewStatusBadge status={observation.dataQualityStatus} />
            <PublicationBadge
              eligible={observation.publicationEligible}
              published={observation.isPublished}
            />
          </div>

          {/* Polarity safety warning */}
          <div className="rounded-lg border border-border bg-background px-3.5 py-3 text-xs leading-relaxed text-foreground/80">
            <div className="flex items-start gap-2">
              <AlertTriangle
                className="mt-0.5 h-4 w-4 shrink-0 text-amber-700"
                aria-hidden="true"
              />
              <div>
                <p className="font-semibold text-forest">
                  {isNonResistant
                    ? "Non-resistance measure — polarity isolated"
                    : "Resistance (R) measure reported directly"}
                </p>
                <p className="mt-0.5">
                  {isNonResistant
                    ? "Never calculate resistance as 100 − S or copy non-resistant values into resistance columns."
                    : "Verify source table header explicitly reports % Resistant before approval."}
                </p>
              </div>
            </div>
          </div>

          {/* Section A: Measurement check */}
          <section aria-labelledby="drawer-measurement-heading" className="space-y-3">
            <h3
              id="drawer-measurement-heading"
              className="text-xs font-semibold uppercase tracking-[0.06em] text-forest"
            >
              Measurement &amp; Polarity Verification
            </h3>
            <dl className="grid grid-cols-2 gap-3 rounded-lg border border-border bg-background/50 p-3.5 text-xs">
              <div>
                <dt className="text-foreground/65">Reported Numerator (n)</dt>
                <dd className="mt-0.5 font-mono text-sm font-semibold text-forest tabular-nums">
                  {formatNumber(observation.reportedNumerator)}
                </dd>
              </div>
              <div>
                <dt className="text-foreground/65">Number Tested (N)</dt>
                <dd className="mt-0.5 font-mono text-sm font-semibold text-forest tabular-nums">
                  {formatNumber(observation.numberTested)}
                </dd>
              </div>
              <div>
                <dt className="text-foreground/65">Reported % (Verbatim)</dt>
                <dd className="mt-0.5 font-mono text-sm font-semibold text-forest tabular-nums">
                  {observation.reportedPercentage === null
                    ? "— (suppressed)"
                    : `${observation.reportedPercentage.toFixed(1)}%`}
                </dd>
              </div>
              <div>
                <dt className="text-foreground/65">Derived % (n / N)</dt>
                <dd className="mt-0.5 font-mono text-sm font-semibold text-forest tabular-nums">
                  {observation.derivedPercentage === null
                    ? "—"
                    : `${observation.derivedPercentage.toFixed(1)}%`}
                </dd>
              </div>
              <div>
                <dt className="text-foreground/65">Rounding Diff (pp)</dt>
                <dd className="mt-0.5 font-mono text-xs font-medium text-forest tabular-nums">
                  {observation.absDiffPp === null
                    ? "—"
                    : `Δ ${observation.absDiffPp.toFixed(3)} pp`}
                </dd>
              </div>
              <div>
                <dt className="text-foreground/65">Resistance Columns</dt>
                <dd className="mt-0.5 font-mono text-xs font-medium text-forest tabular-nums">
                  {observation.numberResistant === null &&
                  observation.reportedResistancePct === null
                    ? "NULL / NULL"
                    : `${formatNumber(observation.numberResistant)} / ${formatNumber(observation.reportedResistancePct, "%")}`}
                </dd>
              </div>
            </dl>
          </section>

          {/* Section B: Source provenance */}
          <section aria-labelledby="drawer-provenance-heading" className="space-y-3">
            <h3
              id="drawer-provenance-heading"
              className="flex items-center gap-1.5 text-xs font-semibold uppercase tracking-[0.06em] text-forest"
            >
              <FileText className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Source Provenance
            </h3>
            <dl className="space-y-2.5 rounded-lg border border-border bg-background/50 p-3.5 text-xs">
              <div className="flex flex-col gap-0.5 sm:flex-row sm:justify-between sm:gap-4">
                <dt className="shrink-0 text-foreground/65">Dataset</dt>
                <dd className="min-w-0 break-all font-mono text-forest sm:text-right">
                  {observation.datasetSlug}
                </dd>
              </div>
              <div className="flex flex-col gap-0.5 sm:flex-row sm:justify-between sm:gap-4">
                <dt className="shrink-0 text-foreground/65">Source Report</dt>
                <dd className="min-w-0 break-words text-forest sm:text-right">
                  {observation.sourceReportName}
                </dd>
              </div>
              <div className="flex flex-col gap-0.5 sm:flex-row sm:justify-between sm:gap-4">
                <dt className="shrink-0 text-foreground/65">Table &amp; Pages</dt>
                <dd className="min-w-0 break-words font-mono text-forest sm:text-right">
                  {observation.sourceTableRef} · PDF p.{observation.pdfPage}{" "}
                  (print p.{observation.printedPage})
                </dd>
              </div>
              <div className="flex flex-col gap-0.5 sm:flex-row sm:justify-between sm:gap-4">
                <dt className="shrink-0 text-foreground/65">Stratum</dt>
                <dd className="min-w-0 break-words text-forest sm:text-right">
                  {observation.stratumLabel}
                </dd>
              </div>
              <div className="border-t border-border pt-2">
                <dt className="text-foreground/65">Footnote (Verbatim)</dt>
                <dd className="mt-1 leading-relaxed text-foreground/85">
                  {observation.sourceFootnote ?? "None recorded."}
                </dd>
              </div>
              <div className="border-t border-border pt-2">
                <dt className="text-foreground/65">Quality Flags</dt>
                <dd className="mt-1.5 flex flex-wrap gap-1.5">
                  {observation.qualityFlags.length > 0 ? (
                    observation.qualityFlags.map((flag) => (
                      <span
                        key={flag}
                        className="rounded border border-amber-300 bg-amber-50 px-2 py-0.5 font-mono text-[11px] text-amber-900"
                      >
                        {flag}
                      </span>
                    ))
                  ) : (
                    <span className="text-foreground/60">None</span>
                  )}
                </dd>
              </div>
            </dl>
          </section>

          {/* Section C: Role-gated workflow controls (disabled preview) */}
          <section aria-labelledby="drawer-actions-heading" className="space-y-3">
            <h3
              id="drawer-actions-heading"
              className="text-xs font-semibold uppercase tracking-[0.06em] text-forest"
            >
              Review Actions (Disabled Preview)
            </h3>
            <p className="text-xs leading-relaxed text-foreground/70">
              Mutations, role enforcement, and publishing remain inactive until
              Gates G2–G4 close. Under D2, curators propose eligibility and only
              admins publish single observations. All transitions require a
              rationale note (&ge; 5 characters) logged to{" "}
              <code className="font-mono text-[11px]">public.audit_events</code>.
            </p>
            <div>
              <label
                htmlFor="drawer-rationale"
                className="mb-1 block text-xs font-medium text-foreground/75"
              >
                Audit rationale note (required in future live flow)
              </label>
              <textarea
                id="drawer-rationale"
                rows={2}
                disabled
                placeholder="Document verification check against original PDF page..."
                className="w-full rounded-lg border border-border bg-background/60 px-3 py-2 text-xs text-foreground/70 placeholder:text-foreground/45 disabled:cursor-not-allowed"
              />
            </div>
            <div className="grid grid-cols-2 gap-2">
              <button
                type="button"
                disabled
                className="inline-flex h-9 cursor-not-allowed items-center justify-center gap-1.5 rounded-lg border border-border bg-background px-3 text-xs font-medium text-foreground/50"
              >
                <CheckCircle2 className="h-3.5 w-3.5" aria-hidden="true" />
                Mark Verified
              </button>
              <button
                type="button"
                disabled
                className="inline-flex h-9 cursor-not-allowed items-center justify-center gap-1.5 rounded-lg border border-border bg-background px-3 text-xs font-medium text-foreground/50"
              >
                <Flag className="h-3.5 w-3.5" aria-hidden="true" />
                Flag for Review
              </button>
              <button
                type="button"
                disabled
                className="inline-flex h-9 cursor-not-allowed items-center justify-center gap-1.5 rounded-lg border border-border bg-background px-3 text-xs font-medium text-foreground/50"
              >
                <Ban className="h-3.5 w-3.5" aria-hidden="true" />
                Exclude
              </button>
              <button
                type="button"
                disabled
                className="inline-flex h-9 cursor-not-allowed items-center justify-center gap-1.5 rounded-lg border border-border bg-background px-3 text-xs font-medium text-foreground/50"
              >
                <ShieldCheck className="h-3.5 w-3.5" aria-hidden="true" />
                Set Eligible
              </button>
            </div>
            <button
              type="button"
              disabled
              className="inline-flex h-9 w-full cursor-not-allowed items-center justify-center gap-1.5 rounded-lg border border-border bg-background px-3 text-xs font-medium text-foreground/50"
            >
              <Lock className="h-3.5 w-3.5" aria-hidden="true" />
              Publish Observation (Admin Only — Disabled)
            </button>
          </section>

          {/* Section D: Audit timeline (empty state) */}
          <section aria-labelledby="drawer-audit-heading" className="space-y-3">
            <h3
              id="drawer-audit-heading"
              className="text-xs font-semibold uppercase tracking-[0.06em] text-forest"
            >
              Audit Timeline
            </h3>
            <AuditTimeline events={MOCK_AUDIT_EVENTS} />
          </section>
        </div>
      </div>
    </div>
  );
}
