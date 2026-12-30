import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

interface MetricCardProps {
  label: string;
  value?: string | number | null;
  note?: string;
  icon?: ReactNode;
  className?: string;
}

/**
 * KPI display card for surveillance summary metrics.
 * Unavailable values render as an em dash ("—"), never zero.
 */
export function MetricCard({
  label,
  value,
  note = "Awaiting dataset integration",
  icon,
  className,
}: MetricCardProps) {
  const hasValue = value !== undefined && value !== null && value !== "";
  const displayValue = hasValue ? String(value) : "—";

  return (
    <div
      className={cn(
        "rounded-xl border border-border bg-surface p-5 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]",
        className
      )}
    >
      <div className="flex items-start justify-between gap-3">
        <span className="text-xs font-semibold uppercase tracking-[0.06em] text-foreground/70">
          {label}
        </span>
        {icon ? (
          <span
            className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg border border-border bg-light-green/60 text-primary"
            aria-hidden="true"
          >
            {icon}
          </span>
        ) : null}
      </div>
      <div
        className="mt-3 text-3xl font-semibold tracking-tight text-forest tabular-nums"
        aria-label={hasValue ? `${label}: ${displayValue}` : `${label}: unavailable`}
      >
        {displayValue}
      </div>
      <p className="mt-2 text-xs leading-relaxed text-foreground/65">{note}</p>
    </div>
  );
}
