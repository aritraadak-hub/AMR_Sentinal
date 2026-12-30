"use client";

import type { CategoryAggregate } from "@/lib/dashboard/aggregation";

interface HorizontalBarChartProps {
  items: CategoryAggregate[];
  barColorClass?: string;
  caption: string;
  unitLabel?: string;
}

/**
 * Accessible horizontal bar chart for organism and antibiotic distributions.
 * Renders "—" (never 0.0%) whenever denominator AST count is zero.
 */
export function HorizontalBarChart({
  items,
  barColorClass = "bg-primary",
  caption,
  unitLabel = "% R (demo)",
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
                <span className="font-medium text-forest">{item.label}</span>
                <span className="font-mono text-foreground/80 tabular-nums">
                  {hasValue ? (
                    <>
                      <strong className="font-semibold text-forest">
                        {item.weightedPct?.toFixed(1)}%
                      </strong>{" "}
                      <span className="text-[11px] text-foreground/55">
                        {unitLabel} · {item.resistantCount.toLocaleString()}/
                        {item.astCount.toLocaleString()} ASTs
                      </span>
                    </>
                  ) : (
                    <span className="text-foreground/60">
                      — (zero denominator)
                    </span>
                  )}
                </span>
              </div>
              <div
                className="h-2.5 w-full overflow-hidden rounded-full border border-border bg-background"
                role="progressbar"
                aria-label={
                  hasValue
                    ? `${item.label}: ${item.weightedPct?.toFixed(1)}%`
                    : `${item.label}: unavailable`
                }
                aria-valuemin={0}
                aria-valuemax={100}
                aria-valuenow={hasValue ? (item.weightedPct ?? undefined) : undefined}
                aria-valuetext={
                  hasValue
                    ? `${item.weightedPct?.toFixed(1)}% (${item.resistantCount} of ${item.astCount} ASTs)`
                    : "Unavailable (zero denominator)"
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
