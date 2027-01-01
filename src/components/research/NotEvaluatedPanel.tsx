import Link from "next/link";
import { AlertCircle, ArrowRight, ClipboardList } from "lucide-react";
import { EvidenceTypeBadge } from "@/components/research/EvidenceTypeBadge";

interface NotEvaluatedPanelProps {
  title: string;
  summary: string;
  prerequisites: readonly string[];
  plannedOutputs: readonly string[];
  primaryLink?: { label: string; href: string };
}

/**
 * Honest empty-experiment panel for unexecuted modeling, calibration,
 * uncertainty, sampling, and ARG profiling modules. Never displays
 * fabricated metrics or placeholder scientific charts.
 */
export function NotEvaluatedPanel({
  title,
  summary,
  prerequisites,
  plannedOutputs,
  primaryLink = { label: "Review Methodology & Limitations", href: "/methodology" },
}: NotEvaluatedPanelProps) {
  return (
    <div className="rounded-xl border border-border bg-surface p-6 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div className="space-y-1.5">
          <div className="flex flex-wrap items-center gap-2">
            <EvidenceTypeBadge type="not_evaluated" />
            <span className="rounded-full border border-amber-300 bg-amber-50 px-2.5 py-0.5 text-[11px] font-semibold text-amber-900">
              0 Verified Runs Archived
            </span>
          </div>
          <h2 className="text-lg font-semibold tracking-tight text-forest">
            {title}
          </h2>
          <p className="max-w-3xl text-sm leading-relaxed text-foreground/80">
            {summary}
          </p>
        </div>
      </div>

      <div className="mt-5 grid grid-cols-1 gap-4 md:grid-cols-2">
        <div className="rounded-lg border border-border bg-background/60 p-4">
          <h3 className="flex items-center gap-1.5 text-xs font-semibold uppercase tracking-[0.06em] text-forest">
            <AlertCircle className="h-3.5 w-3.5 text-amber-700" aria-hidden="true" />
            Prerequisites Before Running
          </h3>
          <ul className="mt-2.5 space-y-2 text-xs leading-relaxed text-foreground/75">
            {prerequisites.map((item) => (
              <li key={item}>• {item}</li>
            ))}
          </ul>
        </div>

        <div className="rounded-lg border border-border bg-background/60 p-4">
          <h3 className="flex items-center gap-1.5 text-xs font-semibold uppercase tracking-[0.06em] text-forest">
            <ClipboardList className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
            Outputs Reserved for Verified Runs
          </h3>
          <ul className="mt-2.5 space-y-2 text-xs leading-relaxed text-foreground/75">
            {plannedOutputs.map((item) => (
              <li key={item}>• {item}</li>
            ))}
          </ul>
        </div>
      </div>

      <div className="mt-5 flex flex-wrap items-center justify-between gap-3 border-t border-border pt-4 text-xs text-foreground/70">
        <span>
          To preserve scientific integrity, no placeholder curves, mock scores,
          or simulated results are rendered here.
        </span>
        <Link
          href={primaryLink.href}
          className="inline-flex items-center gap-1.5 font-medium text-primary hover:text-forest"
        >
          {primaryLink.label}
          <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
        </Link>
      </div>
    </div>
  );
}
