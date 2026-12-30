import { cn } from "@/lib/cn";

interface LoadingStateProps {
  label?: string;
  rows?: number;
  className?: string;
}

export function LoadingState({
  label = "Loading content...",
  rows = 3,
  className,
}: LoadingStateProps) {
  return (
    <div
      role="status"
      aria-live="polite"
      aria-busy="true"
      className={cn(
        "rounded-xl border border-border bg-surface p-6 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]",
        className
      )}
    >
      <div className="flex items-center gap-3">
        <span
          className="h-4 w-4 animate-spin rounded-full border-2 border-border border-t-primary"
          aria-hidden="true"
        />
        <span className="text-sm font-medium text-forest">{label}</span>
      </div>
      <div className="mt-5 space-y-3" aria-hidden="true">
        {Array.from({ length: rows }).map((_, index) => (
          <div
            key={index}
            className={cn(
              "h-4 animate-pulse rounded bg-light-green/70",
              index === rows - 1 ? "w-2/3" : "w-full"
            )}
          />
        ))}
      </div>
      <span className="sr-only">{label}</span>
    </div>
  );
}
