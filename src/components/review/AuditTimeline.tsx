import { History } from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";
import { RoleBadge } from "@/components/auth/RoleBadge";
import type { MockAuditEvent } from "@/lib/mock/auth-preview";

interface AuditTimelineProps {
  events: MockAuditEvent[];
}

export function AuditTimeline({ events }: AuditTimelineProps) {
  if (events.length === 0) {
    return (
      <EmptyState
        compact
        icon={<History className="h-5 w-5" />}
        statusLabel="UI Preview"
        title="No audit events recorded yet"
        description="Status transitions, curator verification notes, and publication approvals will appear chronologically here once audited database mutations are enabled in a future phase."
      />
    );
  }

  return (
    <ol className="space-y-3" aria-label="Observation audit history">
      {events.map((event) => (
        <li
          key={event.id}
          className="rounded-lg border border-border bg-background/70 p-3.5"
        >
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div className="flex flex-wrap items-center gap-2">
              <span className="text-xs font-semibold text-forest">
                {event.actorName}
              </span>
              <RoleBadge role={event.actorRole} />
            </div>
            <time className="font-mono text-[11px] text-foreground/60 tabular-nums">
              {event.timestampLabel}
            </time>
          </div>
          <p className="mt-1.5 text-xs font-medium text-forest">
            {event.action}{" "}
            <span className="font-mono font-normal text-foreground/70">
              ({event.transitionLabel})
            </span>
          </p>
          <p className="mt-1 text-xs leading-relaxed text-foreground/75">
            {event.rationale}
          </p>
        </li>
      ))}
    </ol>
  );
}
