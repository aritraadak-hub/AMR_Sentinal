import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

interface SectionCardProps {
  title?: string;
  description?: string;
  action?: ReactNode;
  children: ReactNode;
  className?: string;
  contentClassName?: string;
  headingLevel?: "h2" | "h3";
}

export function SectionCard({
  title,
  description,
  action,
  children,
  className,
  contentClassName,
  headingLevel = "h2",
}: SectionCardProps) {
  const Heading = headingLevel;
  const hasHeader = Boolean(title || description || action);

  return (
    <section
      className={cn(
        "rounded-xl border border-border bg-surface shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]",
        className
      )}
    >
      {hasHeader ? (
        <div className="flex flex-col gap-3 border-b border-border px-5 py-4 sm:flex-row sm:items-start sm:justify-between sm:px-6">
          <div className="min-w-0">
            {title ? (
              <Heading className="text-base font-semibold tracking-tight text-forest">
                {title}
              </Heading>
            ) : null}
            {description ? (
              <p className="mt-1 text-sm leading-relaxed text-foreground/75">
                {description}
              </p>
            ) : null}
          </div>
          {action ? <div className="shrink-0">{action}</div> : null}
        </div>
      ) : null}
      <div className={cn("p-5 sm:p-6", contentClassName)}>{children}</div>
    </section>
  );
}
