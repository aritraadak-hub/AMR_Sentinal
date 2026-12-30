import {
  Ban,
  CheckCircle2,
  Clock,
  Flag,
  Globe,
  Lock,
  ShieldCheck,
} from "lucide-react";
import type { ReviewQualityStatus } from "@/lib/mock/auth-preview";
import { cn } from "@/lib/cn";

interface ReviewStatusBadgeProps {
  status: ReviewQualityStatus;
  className?: string;
}

const STATUS_META: Record<
  ReviewQualityStatus,
  { label: string; classes: string; icon: ReviewQualityStatus }
> = {
  pending: {
    label: "Pending",
    classes: "border-border bg-background text-foreground/80",
    icon: "pending",
  },
  verified: {
    label: "Verified",
    classes: "border-primary/30 bg-light-green text-forest",
    icon: "verified",
  },
  flagged: {
    label: "Flagged",
    classes: "border-amber-300 bg-amber-50 text-amber-900",
    icon: "flagged",
  },
  excluded: {
    label: "Excluded",
    classes: "border-rose-300 bg-rose-50 text-rose-900",
    icon: "excluded",
  },
};

export function ReviewStatusBadge({
  status,
  className,
}: ReviewStatusBadgeProps) {
  const meta = STATUS_META[status];

  return (
    <span
      className={cn(
        "inline-flex items-center gap-1 rounded-full border px-2 py-0.5 text-xs font-medium whitespace-nowrap",
        meta.classes,
        className
      )}
    >
      {meta.icon === "pending" ? (
        <Clock className="h-3 w-3 shrink-0" aria-hidden="true" />
      ) : meta.icon === "verified" ? (
        <CheckCircle2 className="h-3 w-3 shrink-0" aria-hidden="true" />
      ) : meta.icon === "flagged" ? (
        <Flag className="h-3 w-3 shrink-0" aria-hidden="true" />
      ) : (
        <Ban className="h-3 w-3 shrink-0" aria-hidden="true" />
      )}
      <span>{meta.label}</span>
    </span>
  );
}

interface PublicationBadgeProps {
  eligible: boolean;
  published: boolean;
  className?: string;
}

export function PublicationBadge({
  eligible,
  published,
  className,
}: PublicationBadgeProps) {
  if (published) {
    return (
      <span
        className={cn(
          "inline-flex items-center gap-1 rounded-full border border-forest/35 bg-forest px-2 py-0.5 text-xs font-medium text-white whitespace-nowrap",
          className
        )}
      >
        <Globe className="h-3 w-3 shrink-0" aria-hidden="true" />
        <span>Published</span>
      </span>
    );
  }

  if (eligible) {
    return (
      <span
        className={cn(
          "inline-flex items-center gap-1 rounded-full border border-primary/30 bg-light-green/70 px-2 py-0.5 text-xs font-medium text-forest whitespace-nowrap",
          className
        )}
      >
        <ShieldCheck className="h-3 w-3 shrink-0" aria-hidden="true" />
        <span>Eligible (Unpublished)</span>
      </span>
    );
  }

  return (
    <span
      className={cn(
        "inline-flex items-center gap-1 rounded-full border border-border bg-background px-2 py-0.5 text-xs font-medium text-foreground/70 whitespace-nowrap",
        className
      )}
    >
      <Lock className="h-3 w-3 shrink-0" aria-hidden="true" />
      <span>Ineligible</span>
    </span>
  );
}
