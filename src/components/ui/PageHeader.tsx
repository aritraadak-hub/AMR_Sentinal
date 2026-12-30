import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

interface PageHeaderProps {
  title: string;
  description: string;
  eyebrow?: string;
  badge?: string;
  actions?: ReactNode;
  className?: string;
}

export function PageHeader({
  title,
  description,
  eyebrow,
  badge,
  actions,
  className,
}: PageHeaderProps) {
  return (
    <div
      className={cn(
        "flex flex-col gap-4 border-b border-border pb-6 sm:flex-row sm:items-end sm:justify-between",
        className
      )}
    >
      <div className="min-w-0 max-w-3xl">
        {(eyebrow || badge) ? (
          <div className="mb-2.5 flex flex-wrap items-center gap-2">
            {eyebrow ? (
              <span className="text-xs font-semibold uppercase tracking-[0.08em] text-primary">
                {eyebrow}
              </span>
            ) : null}
            {badge ? (
              <span className="inline-flex items-center gap-1.5 rounded-full border border-border bg-light-green px-2.5 py-0.5 text-xs font-medium text-forest">
                <span
                  className="h-1.5 w-1.5 rounded-full bg-emerald"
                  aria-hidden="true"
                />
                {badge}
              </span>
            ) : null}
          </div>
        ) : null}
        <h1 className="text-2xl font-semibold tracking-tight text-forest sm:text-3xl">
          {title}
        </h1>
        <p className="mt-2 text-sm leading-relaxed text-foreground/80 sm:text-base">
          {description}
        </p>
      </div>
      {actions ? (
        <div className="flex shrink-0 flex-wrap items-center gap-2.5">
          {actions}
        </div>
      ) : null}
    </div>
  );
}
