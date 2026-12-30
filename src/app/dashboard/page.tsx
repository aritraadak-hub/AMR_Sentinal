import type { Metadata } from "next";
import Link from "next/link";
import { Database } from "lucide-react";
import { DashboardWorkspace } from "@/components/dashboard/DashboardWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";

export const metadata: Metadata = {
  title: "Global Dashboard (Synthetic Demo)",
  description:
    "Presentation-only scientific dashboard foundation for AMR Sentinel using clearly labelled synthetic demonstration data.",
};

export default function DashboardPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Surveillance"
        badge="Synthetic Demo Preview"
        title="Global Dashboard"
        description="Interactive scientific dashboard foundation featuring summary indicators, organism and antibiotic distributions, regional filtering, and longitudinal resistance trends."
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

      <DashboardWorkspace />
    </div>
  );
}
