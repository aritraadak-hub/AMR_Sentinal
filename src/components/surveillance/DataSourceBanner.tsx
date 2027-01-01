"use client";

import { AlertTriangle, CheckCircle2, Database } from "lucide-react";
import { cn } from "@/lib/cn";
import type { PublishedSurveillancePayload } from "@/lib/surveillance/types";

interface DataSourceBannerProps {
  liveData: PublishedSurveillancePayload;
  routeLabel: string;
}

/**
 * Clean read-only provenance banner showing verified live Supabase RLS status.
 * Contains zero synthetic demo toggles or fallback data controls.
 */
export function DataSourceBanner({
  liveData,
  routeLabel,
}: DataSourceBannerProps) {
  const isReady = liveData.status === "ready";
  const isUnavailable = liveData.status === "unavailable";

  return (
    <div
      role="status"
      aria-label={`${routeLabel} verified data status`}
      className={cn(
        "flex flex-col gap-2 rounded-xl border px-4 py-3 text-xs leading-relaxed shadow-[0_1px_2px_0_rgba(20,83,45,0.04)] sm:flex-row sm:items-center sm:justify-between",
        isReady
          ? "border-primary/35 bg-light-green/35 text-foreground/85"
          : isUnavailable
            ? "border-amber-300 bg-amber-50/70 text-amber-950"
            : "border-border bg-surface text-foreground/80"
      )}
    >
      <div className="flex items-start gap-2.5">
        {isReady ? (
          <CheckCircle2
            className="mt-0.5 h-4 w-4 shrink-0 text-primary"
            aria-hidden="true"
          />
        ) : isUnavailable ? (
          <AlertTriangle
            className="mt-0.5 h-4 w-4 shrink-0 text-amber-700"
            aria-hidden="true"
          />
        ) : (
          <Database
            className="mt-0.5 h-4 w-4 shrink-0 text-primary"
            aria-hidden="true"
          />
        )}

        <div className="space-y-0.5">
          <p className="font-semibold text-forest">
            {isReady
              ? `Verified Published Data — ${liveData.observations.length.toLocaleString("en-US")} Observation${liveData.observations.length === 1 ? "" : "s"}`
              : isUnavailable
                ? "Verified Surveillance Data Temporarily Unavailable"
                : "No Verified Observations Published"}
          </p>
          <p>{liveData.message}</p>
        </div>
      </div>

      <span className="inline-flex w-fit shrink-0 items-center gap-1.5 rounded-full border border-primary/25 bg-surface px-2.5 py-1 text-[11px] font-medium text-forest">
        <span
          className={cn(
            "h-1.5 w-1.5 rounded-full",
            isReady
              ? "bg-emerald"
              : isUnavailable
                ? "bg-amber-500"
                : "bg-foreground/40"
          )}
          aria-hidden="true"
        />
        {isReady
          ? "Read-Only RLS · Live"
          : isUnavailable
            ? "Connection Issue"
            : "Empty"}
      </span>
    </div>
  );
}
