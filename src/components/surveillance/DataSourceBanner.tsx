"use client";

import { AlertTriangle, CheckCircle2, Database, FlaskConical, Info } from "lucide-react";
import { cn } from "@/lib/cn";
import type {
  ActiveDataSourceMode,
  PublishedSurveillancePayload,
} from "@/lib/surveillance/types";

interface DataSourceBannerProps {
  activeSource: ActiveDataSourceMode;
  onSourceChange: (next: ActiveDataSourceMode) => void;
  liveData: PublishedSurveillancePayload;
  routeLabel: string;
}

export function DataSourceBanner({
  activeSource,
  onSourceChange,
  liveData,
  routeLabel,
}: DataSourceBannerProps) {
  const isVerified = activeSource === "verified";
  const isReady = liveData.status === "ready";
  const isUnavailable = liveData.status === "unavailable";

  return (
    <div
      role="region"
      aria-label={`${routeLabel} data source selection`}
      className={cn(
        "flex flex-col gap-3 rounded-xl border p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)] lg:flex-row lg:items-center lg:justify-between",
        isVerified
          ? isReady
            ? "border-primary/40 bg-light-green/35"
            : isUnavailable
              ? "border-amber-300 bg-amber-50/70"
              : "border-border bg-surface"
          : "border-border bg-surface"
      )}
    >
      <div className="flex items-start gap-2.5 text-xs leading-relaxed text-foreground/85">
        {isVerified ? (
          isReady ? (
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
          )
        ) : (
          <Info
            className="mt-0.5 h-4 w-4 shrink-0 text-primary"
            aria-hidden="true"
          />
        )}

        <div className="space-y-0.5">
          {isVerified ? (
            <>
              <p className="font-semibold text-forest">
                {isReady
                  ? `Verified Published Data — ${liveData.observations.length.toLocaleString("en-US")} Observation${liveData.observations.length === 1 ? "" : "s"}`
                  : isUnavailable
                    ? "Verified Published Data — Database Unavailable"
                    : "Verified Published Data — No Published Observations Yet"}
              </p>
              <p>{liveData.message}</p>
            </>
          ) : (
            <>
              <p className="font-semibold text-forest">
                Synthetic Demonstration Data Only — Not Real Scientific Findings.
              </p>
              <p>
                Displaying independent placeholder fixtures for R, S, I, and NS
                modes.{" "}
                {isReady
                  ? `${liveData.observations.length.toLocaleString("en-US")} verified published row(s) are available when you switch to Verified Published.`
                  : "Unpublished records in Supabase remain strictly hidden."}
              </p>
            </>
          )}
        </div>
      </div>

      <div
        role="group"
        aria-label="Active surveillance data source"
        className="inline-flex shrink-0 flex-wrap items-center gap-1 rounded-lg border border-border bg-background p-0.5"
      >
        <button
          type="button"
          aria-pressed={isVerified}
          onClick={() => onSourceChange("verified")}
          className={cn(
            "inline-flex items-center gap-1.5 rounded-md px-3 py-1.5 text-xs font-medium transition-colors",
            isVerified
              ? "bg-forest text-white shadow-sm"
              : "text-foreground/75 hover:bg-surface hover:text-forest"
          )}
        >
          <Database className="h-3.5 w-3.5" aria-hidden="true" />
          Verified Published
          <span
            className={cn(
              "rounded-full px-1.5 py-0.5 text-[10px] font-semibold tabular-nums",
              isVerified
                ? "bg-white/20 text-white"
                : "bg-light-green text-forest"
            )}
          >
            {liveData.observations.length}
          </span>
        </button>

        <button
          type="button"
          aria-pressed={!isVerified}
          onClick={() => onSourceChange("demo")}
          className={cn(
            "inline-flex items-center gap-1.5 rounded-md px-3 py-1.5 text-xs font-medium transition-colors",
            !isVerified
              ? "bg-surface text-forest shadow-sm ring-1 ring-border"
              : "text-foreground/75 hover:bg-surface hover:text-forest"
          )}
        >
          <FlaskConical className="h-3.5 w-3.5" aria-hidden="true" />
          Synthetic Demo
        </button>
      </div>
    </div>
  );
}
