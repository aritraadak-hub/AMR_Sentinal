import type { ReactNode } from "react";
import { Search, SlidersHorizontal } from "lucide-react";
import { cn } from "@/lib/cn";

interface FilterBarProps {
  searchLabel?: string;
  searchPlaceholder?: string;
  children?: ReactNode;
  statusNote?: string;
  disabled?: boolean;
  className?: string;
}

/**
 * Reusable filter toolbar shell for surveillance explorer, map, trends,
 * dataset library, and research library routes.
 */
export function FilterBar({
  searchLabel = "Search",
  searchPlaceholder = "Search records...",
  children,
  statusNote,
  disabled = false,
  className,
}: FilterBarProps) {
  return (
    <div
      className={cn(
        "rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]",
        className
      )}
    >
      <div className="flex flex-col gap-3 lg:flex-row lg:items-end lg:justify-between">
        <div className="grid flex-1 grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-4">
          <div className="sm:col-span-2 xl:col-span-1">
            <label
              htmlFor="filter-search-input"
              className="mb-1.5 flex items-center gap-1.5 text-xs font-medium text-foreground/75"
            >
              <Search className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              {searchLabel}
            </label>
            <input
              id="filter-search-input"
              type="search"
              disabled={disabled}
              placeholder={searchPlaceholder}
              className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground placeholder:text-foreground/45 disabled:cursor-not-allowed disabled:opacity-70"
            />
          </div>
          {children}
        </div>
        {statusNote ? (
          <div className="flex shrink-0 items-center gap-1.5 rounded-lg border border-border bg-background px-3 py-2 text-xs text-foreground/70">
            <SlidersHorizontal
              className="h-3.5 w-3.5 text-primary"
              aria-hidden="true"
            />
            <span>{statusNote}</span>
          </div>
        ) : null}
      </div>
    </div>
  );
}
