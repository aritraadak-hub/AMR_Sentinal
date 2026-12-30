import { AlertTriangle, CheckCircle2, Info, ShieldAlert } from "lucide-react";
import type { MeasurePolarity } from "@/lib/mock/auth-preview";
import { cn } from "@/lib/cn";

interface MeasurePolarityBadgeProps {
  polarity: MeasurePolarity;
  compact?: boolean;
  className?: string;
}

const POLARITY_META: Record<
  MeasurePolarity,
  {
    label: string;
    shortLabel: string;
    classes: string;
    icon: "susceptible" | "intermediate" | "resistant" | "non_susceptible";
  }
> = {
  susceptible: {
    label: "Susceptible (S)",
    shortLabel: "S",
    classes: "border-primary/30 bg-light-green text-forest",
    icon: "susceptible",
  },
  intermediate: {
    label: "Intermediate (I)",
    shortLabel: "I",
    classes: "border-amber-300 bg-amber-50 text-amber-900",
    icon: "intermediate",
  },
  resistant: {
    label: "Resistant (R)",
    shortLabel: "R",
    classes: "border-rose-300 bg-rose-50 text-rose-900",
    icon: "resistant",
  },
  non_susceptible: {
    label: "Non-susceptible (NS)",
    shortLabel: "NS",
    classes: "border-orange-300 bg-orange-50 text-orange-900",
    icon: "non_susceptible",
  },
};

/**
 * Explicit polarity indicator ensuring S, I, and NS values are never
 * visually confused with resistance (R). Always pairs text + icon.
 */
export function MeasurePolarityBadge({
  polarity,
  compact = false,
  className,
}: MeasurePolarityBadgeProps) {
  const meta = POLARITY_META[polarity];

  return (
    <span
      className={cn(
        "inline-flex items-center gap-1 rounded-full border px-2 py-0.5 text-xs font-medium whitespace-nowrap",
        meta.classes,
        className
      )}
      title={meta.label}
    >
      {meta.icon === "susceptible" ? (
        <CheckCircle2 className="h-3 w-3 shrink-0" aria-hidden="true" />
      ) : meta.icon === "intermediate" ? (
        <Info className="h-3 w-3 shrink-0" aria-hidden="true" />
      ) : meta.icon === "resistant" ? (
        <ShieldAlert className="h-3 w-3 shrink-0" aria-hidden="true" />
      ) : (
        <AlertTriangle className="h-3 w-3 shrink-0" aria-hidden="true" />
      )}
      <span>{compact ? meta.shortLabel : meta.label}</span>
    </span>
  );
}
