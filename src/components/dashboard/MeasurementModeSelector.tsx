"use client";

import {
  ALL_MEASURE_TYPES,
  MEASURE_MODE_META,
  type MeasureType,
} from "@/lib/dashboard/aggregation";
import { cn } from "@/lib/cn";

interface MeasurementModeSelectorProps {
  value: MeasureType;
  onChange: (next: MeasureType) => void;
  counts: Record<MeasureType, number>;
}

/**
 * Accessible radiogroup switching between strictly isolated R, S, I, and NS
 * measurement modes. Never pools or converts between modes.
 */
export function MeasurementModeSelector({
  value,
  onChange,
  counts,
}: MeasurementModeSelectorProps) {
  return (
    <div className="space-y-2 border-b border-border pb-3.5">
      <div className="flex flex-col gap-1 sm:flex-row sm:items-center sm:justify-between">
        <span
          id="measurement-mode-label"
          className="text-xs font-semibold uppercase tracking-[0.06em] text-forest"
        >
          Measurement Mode (Strictly Isolated)
        </span>
        <span className="text-[11px] text-foreground/65">
          Never combines R, S, I, or NS · Never computes 100 − % S
        </span>
      </div>

      <div
        role="radiogroup"
        aria-labelledby="measurement-mode-label"
        className="grid grid-cols-1 gap-2 sm:grid-cols-2 lg:grid-cols-4"
      >
        {ALL_MEASURE_TYPES.map((mode) => {
          const meta = MEASURE_MODE_META[mode];
          const isSelected = value === mode;
          const count = counts[mode];

          return (
            <button
              key={mode}
              type="button"
              role="radio"
              aria-checked={isSelected}
              onClick={() => onChange(mode)}
              className={cn(
                "flex items-center justify-between gap-2 rounded-lg border px-3 py-2 text-left text-xs font-medium transition-colors",
                isSelected
                  ? "border-primary bg-light-green/70 text-forest shadow-[0_1px_2px_0_rgba(20,83,45,0.06)]"
                  : "border-border bg-background/50 text-foreground/80 hover:border-primary/40 hover:bg-background hover:text-forest"
              )}
            >
              <span className="flex min-w-0 items-center gap-2">
                <span
                  className={cn(
                    "inline-flex shrink-0 items-center rounded border px-1.5 py-0.5 font-mono text-[10px] font-semibold",
                    meta.badgeClasses
                  )}
                >
                  {meta.shortCode}
                </span>
                <span className="truncate">{meta.label.replace(` (${meta.shortCode})`, "")}</span>
              </span>
              <span
                className="shrink-0 font-mono text-[11px] text-foreground/60 tabular-nums"
                title={`${count} synthetic ${meta.label} observations`}
              >
                {count}
              </span>
            </button>
          );
        })}
      </div>
    </div>
  );
}
