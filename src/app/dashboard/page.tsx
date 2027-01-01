import type { Metadata } from "next";
import Link from "next/link";
import { Database } from "lucide-react";
import { DashboardWorkspace } from "@/components/dashboard/DashboardWorkspace";
import { EvidenceTypeBadge } from "@/components/research/EvidenceTypeBadge";
import { PageHeader } from "@/components/ui/PageHeader";
import { requireSession } from "@/lib/supabase/auth-server";
import { loadPublishedSurveillance } from "@/lib/surveillance/published-loader";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Global Dashboard",
  description:
    "Scientific AMR surveillance dashboard reading verified published observations from Supabase via RLS.",
};

export default async function DashboardPage() {
  await requireSession("/dashboard");
  const liveData = await loadPublishedSurveillance();

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research Workspace · 01"
        badge={
          liveData.status === "ready"
            ? "Observed Data · Live RLS"
            : "Verified Empty"
        }
        title="Research Dashboard"
        description="Interactive scientific dashboard displaying verified published observations only across strictly isolated Resistant (R), Susceptible (S), Intermediate (I), and Non-susceptible (NS) modes. Model outputs are tracked separately."
        actions={
          <div className="flex flex-wrap items-center gap-2">
            <EvidenceTypeBadge type="observed" />
            <Link
              href="/datasets"
              className="inline-flex items-center gap-2 rounded-lg border border-border bg-surface px-4 py-2 text-sm font-medium text-forest transition-colors hover:bg-background"
            >
              <Database className="h-4 w-4 text-primary" aria-hidden="true" />
              Dataset Management
            </Link>
          </div>
        }
      />

      <DashboardWorkspace liveData={liveData} />
    </div>
  );
}
