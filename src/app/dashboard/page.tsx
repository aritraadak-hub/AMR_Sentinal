import type { Metadata } from "next";
import Link from "next/link";
import {
  Activity,
  Database,
  Globe,
  Microscope,
  Pill,
  TrendingUp,
} from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";
import { MetricCard } from "@/components/ui/MetricCard";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";

export const metadata: Metadata = {
  title: "Global Dashboard",
  description:
    "Overview workspace for antimicrobial resistance surveillance indicators, longitudinal trends, and geographic distribution.",
};

export default function DashboardPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Surveillance"
        badge="Data Not Connected"
        title="Global Dashboard"
        description="Central summary view for validated antimicrobial resistance surveillance indicators, temporal patterns, and geographic coverage."
        actions={
          <Link
            href="/datasets"
            className="inline-flex items-center gap-2 rounded-lg border border-border bg-surface px-4 py-2 text-sm font-medium text-forest transition-colors hover:bg-background"
          >
            <Database className="h-4 w-4 text-primary" aria-hidden="true" />
            Dataset Library
          </Link>
        }
      />

      {/* Empty KPI cards — unavailable values shown as em dash (—), never zero */}
      <section aria-labelledby="kpi-heading" className="space-y-3">
        <h2
          id="kpi-heading"
          className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
        >
          Surveillance Coverage Summary
        </h2>
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
          <MetricCard
            label="Countries"
            icon={<Globe className="h-4 w-4" />}
            note="Unavailable — awaiting verified dataset"
          />
          <MetricCard
            label="Organisms"
            icon={<Microscope className="h-4 w-4" />}
            note="Unavailable — awaiting verified dataset"
          />
          <MetricCard
            label="Antibiotics"
            icon={<Pill className="h-4 w-4" />}
            note="Unavailable — awaiting verified dataset"
          />
          <MetricCard
            label="Observations"
            icon={<Activity className="h-4 w-4" />}
            note="Unavailable — awaiting verified dataset"
          />
        </div>
      </section>

      {/* Placeholder sections for future trends & geographical distribution */}
      <div className="grid grid-cols-1 gap-6 xl:grid-cols-2">
        <SectionCard
          title="Resistance Trends"
          description="Reserved container for longitudinal resistance curves and comparative time-series visualizations."
          action={
            <Link
              href="/trends"
              className="text-xs font-semibold text-primary hover:text-forest"
            >
              Open Trend Analysis
            </Link>
          }
        >
          <EmptyState
            compact
            icon={<TrendingUp className="h-5 w-5" />}
            statusLabel="Not Yet Connected"
            title="Trend visualizations unavailable"
            description="No charting library or verified longitudinal surveillance dataset is connected in Phase 2. Time-series panels will be populated after data integration."
          />
        </SectionCard>

        <SectionCard
          title="Geographical Distribution"
          description="Reserved container for global and regional spatial distribution of surveillance coverage."
          action={
            <Link
              href="/map"
              className="text-xs font-semibold text-primary hover:text-forest"
            >
              Open Resistance Map
            </Link>
          }
        >
          <EmptyState
            compact
            icon={<Globe className="h-5 w-5" />}
            statusLabel="Not Yet Connected"
            title="Geographic distribution unavailable"
            description="No mapping library or geolocated surveillance dataset is connected in Phase 2. Spatial layers will render once verified country-level data is available."
          />
        </SectionCard>
      </div>
    </div>
  );
}
