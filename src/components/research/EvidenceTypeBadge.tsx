import { FlaskConical, Gauge, Layers, Microscope, MinusCircle } from "lucide-react";
import type { EvidenceLayerType } from "@/lib/research/scientific-readiness";
import { cn } from "@/lib/cn";

const BADGE_META: Record<
  EvidenceLayerType,
  { label: string; classes: string; icon: typeof Layers }
> = {
  observed: {
    label: "Observed Data",
    classes: "border-primary/30 bg-light-green/80 text-forest",
    icon: Layers,
  },
  assembly_metadata: {
    label: "Assembly Metadata",
    classes: "border-teal-300 bg-teal-50 text-teal-900",
    icon: Microscope,
  },
  model_output: {
    label: "Model Output",
    classes: "border-sky-300 bg-sky-50 text-sky-900",
    icon: Gauge,
  },
  experimental_result: {
    label: "Experimental Result",
    classes: "border-indigo-300 bg-indigo-50 text-indigo-900",
    icon: FlaskConical,
  },
  not_evaluated: {
    label: "Not Yet Evaluated",
    classes: "border-border bg-background text-foreground/75",
    icon: MinusCircle,
  },
};

interface EvidenceTypeBadgeProps {
  type: EvidenceLayerType;
  className?: string;
}

export function EvidenceTypeBadge({ type, className }: EvidenceTypeBadgeProps) {
  const meta = BADGE_META[type];
  const Icon = meta.icon;

  return (
    <span
      className={cn(
        "inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-[11px] font-semibold tracking-[0.02em] whitespace-nowrap",
        meta.classes,
        className
      )}
    >
      <Icon className="h-3 w-3 shrink-0" aria-hidden="true" />
      {meta.label}
    </span>
  );
}
