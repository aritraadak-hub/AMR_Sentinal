"use client";

import { AlertTriangle, RotateCcw } from "lucide-react";
import { cn } from "@/lib/cn";

interface ErrorStateProps {
  title?: string;
  description?: string;
  onRetry?: () => void;
  retryLabel?: string;
  className?: string;
}

export function ErrorState({
  title = "Unable to load this section",
  description = "An unexpected error occurred while rendering this view. No surveillance data has been modified.",
  onRetry,
  retryLabel = "Try again",
  className,
}: ErrorStateProps) {
  return (
    <div
      role="alert"
      className={cn(
        "flex flex-col items-center justify-center rounded-xl border border-border bg-surface px-6 py-12 text-center shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]",
        className
      )}
    >
      <div
        className="mb-4 flex h-12 w-12 items-center justify-center rounded-xl border border-border bg-light-green/60 text-forest"
        aria-hidden="true"
      >
        <AlertTriangle className="h-6 w-6" />
      </div>
      <h2 className="text-base font-semibold tracking-tight text-forest">
        {title}
      </h2>
      <p className="mt-2 max-w-md text-sm leading-relaxed text-foreground/75">
        {description}
      </p>
      {onRetry ? (
        <button
          type="button"
          onClick={onRetry}
          className="mt-5 inline-flex items-center gap-2 rounded-lg bg-primary px-4 py-2 text-sm font-medium text-white transition-colors hover:bg-forest"
        >
          <RotateCcw className="h-4 w-4" aria-hidden="true" />
          {retryLabel}
        </button>
      ) : null}
    </div>
  );
}
