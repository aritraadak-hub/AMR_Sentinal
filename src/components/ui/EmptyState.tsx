import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

interface EmptyStateProps {
  title: string;
  description: string;
  icon?: ReactNode;
  statusLabel?: string;
  action?: ReactNode;
  className?: string;
  compact?: boolean;
}

export function EmptyState({
  title,
  description,
  icon,
  statusLabel,
  action,
  className,
  compact = false,
}: EmptyStateProps) {
  return (
    <div
      className={cn(
        "flex flex-col items-center justify-center rounded-lg border border-dashed border-border bg-background/60 text-center",
        compact ? "px-5 py-10" : "px-6 py-14 sm:px-10 sm:py-16",
        className
      )}
    >
      {icon ? (
        <div
          className="mb-4 flex h-12 w-12 items-center justify-center rounded-xl border border-border bg-surface text-primary shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
          aria-hidden="true"
        >
          {icon}
        </div>
      ) : null}
      {statusLabel ? (
        <span className="mb-2 inline-flex items-center rounded-full border border-border bg-light-green px-2.5 py-0.5 text-xs font-medium text-forest">
          {statusLabel}
        </span>
      ) : null}
      <h3 className="text-base font-semibold tracking-tight text-forest">
        {title}
      </h3>
      <p className="mt-2 max-w-lg text-sm leading-relaxed text-foreground/75">
        {description}
      </p>
      {action ? (
        <div className="mt-5 flex flex-wrap items-center justify-center gap-2.5">
          {action}
        </div>
      ) : null}
    </div>
  );
}
