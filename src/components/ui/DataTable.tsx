import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

export interface DataTableColumn {
  key: string;
  label: string;
  align?: "left" | "right" | "center";
  className?: string;
}

interface DataTableProps {
  caption: string;
  columns: DataTableColumn[];
  children?: ReactNode;
  emptyTitle?: string;
  emptyDescription?: string;
  emptyAction?: ReactNode;
  className?: string;
}

/**
 * Reusable accessible table shell prepared for structured surveillance records.
 * Renders a scientific empty state row when no data rows are supplied.
 */
export function DataTable({
  caption,
  columns,
  children,
  emptyTitle = "No surveillance records available",
  emptyDescription = "Verified observations will appear here once approved datasets are ingested in a future phase.",
  emptyAction,
  className,
}: DataTableProps) {
  return (
    <div
      className={cn(
        "overflow-hidden rounded-xl border border-border bg-surface shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]",
        className
      )}
    >
      <div className="overflow-x-auto">
        <table className="w-full min-w-[640px] border-collapse text-left text-sm">
          <caption className="sr-only">{caption}</caption>
          <thead>
            <tr className="border-b border-border bg-background/90">
              {columns.map((column) => (
                <th
                  key={column.key}
                  scope="col"
                  className={cn(
                    "whitespace-nowrap px-4 py-3 text-xs font-semibold uppercase tracking-[0.06em] text-forest",
                    column.align === "right" && "text-right",
                    column.align === "center" && "text-center",
                    column.className
                  )}
                >
                  {column.label}
                </th>
              ))}
            </tr>
          </thead>
          <tbody className="divide-y divide-border bg-surface">
            {children ? (
              children
            ) : (
              <tr>
                <td
                  colSpan={columns.length}
                  className="px-6 py-12 text-center"
                >
                  <p className="text-sm font-semibold text-forest">
                    {emptyTitle}
                  </p>
                  <p className="mx-auto mt-1.5 max-w-md text-sm leading-relaxed text-foreground/75">
                    {emptyDescription}
                  </p>
                  {emptyAction ? (
                    <div className="mt-4 flex justify-center">
                      {emptyAction}
                    </div>
                  ) : null}
                </td>
              </tr>
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
