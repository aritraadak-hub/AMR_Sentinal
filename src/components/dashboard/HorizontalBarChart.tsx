"use client";

import type { CategoryAggregate } from "@/lib/dashboard/aggregation";

interface HorizontalBarChartProps {
  items: CategoryAggregate[];
  barColorClass?: string;
  caption: string;
  unitLabel: string;
}

/**
 * Accessible horizontal bar chart supporting R, S, I, and NS modes.
 * Renders "—" (never 0.0%) for zero/missing denominators and flags small n (< 30).
 */
export function HorizontalBarChart({
  items,
  barColorClass = "bg-primary",
  caption,
  unitLabel,
}: HorizontalBarChartProps) {
  return (
    <figure className="space-y-4">
      <ul className="space-y-3.5" aria-label={caption}>
        {items.map((item) => {
          const hasValue = item.weightedPct !== null;
          const widthPct = hasValue
            ? Math.max(0, Math.min(100, item.weightedPct ?? 0))
            : 0;

          return (
            <li key={item.label} className="space-y-1.5">
              <div className="flex flex-wrap items-baseline justify-between gap-2 text-xs">
                <span className="inline-flex flex-wrap items-center gap-1.5 font-medium text-forest">
                  <span>{item.label}</span>
                  {item.smallSampleRows > 0 ? (
                    <span
                      className="rounded border border-amber-300 bg-amber-50 px-1 py-0.5 font-sans text-[10px] font-medium text-amber-900"
                      title={`Contains ${item.smallSampleRows} row(s) with denominator n < 30`}
                    >
                      n&lt;30
                    </span>
                  ) : null}
                </span>
                <span className="font-mono text-foreground/80 tabular-nums">
                  {hasValue ? (
                    <>
                      <strong className="font-semibold text-forest">
                        {item.weightedPct?.toFixed(1)}%
                      </strong>{" "}
                      <span className="text-[11px] text-foreground/55">
                        {unitLabel} · {item.numeratorCount.toLocaleString("en-US")}/
                        {item.astCount.toLocaleString("en-US")} ASTs
                      </span>
                    </>
                  ) : (
                    <span className="text-foreground/60">
                      — (zero/missing denominator)
                    </span>
                  )}
                </span>
              </div>
              <div
                className="h-2.5 w-full overflow-hidden rounded-full border border-border bg-background"
                role="progressbar"
                aria-label={
                  hasValue
                    ? `${item.label}: ${item.weightedPct?.toFixed(1)}% ${unitLabel}`
                    : `${item.label}: unavailable`
                }
                aria-valuemin={0}
                aria-valuemax={100}
                aria-valuenow={
                  hasValue ? (item.weightedPct ?? undefined) : undefined
                }
                aria-valuetext={
                  hasValue
                    ? `${item.weightedPct?.toFixed(1)}% ${unitLabel} (${item.numeratorCount} of ${item.astCount} ASTs)`
                    : "Unavailable (zero or missing denominator)"
                }
              >
                {hasValue ? (
                  <div
                    className={`h-full rounded-full transition-[width] duration-300 ${barColorClass}`}
                    style={{ width: `${widthPct}%` }}
                  />
                ) : null}
              </div>
            </li>
          );
        })}
      </ul>

      <figcaption className="border-t border-border pt-3 text-xs leading-relaxed text-foreground/65">
        {caption}
      </figcaption>
    </figure>
  );
}
