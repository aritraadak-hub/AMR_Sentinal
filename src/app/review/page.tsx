import type { Metadata } from "next";
import Link from "next/link";
import {
  CheckCircle2,
  Database,
  Lock,
  ShieldAlert,
  ShieldCheck,
} from "lucide-react";
import { RoleBadge } from "@/components/auth/RoleBadge";
import { ErrorState } from "@/components/ui/ErrorState";
import { MetricCard } from "@/components/ui/MetricCard";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import { canPublishObservations, canViewStaging } from "@/lib/auth/roles";
import {
  createSupabaseAuthServerClient,
  requireSession,
} from "@/lib/supabase/auth-server";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Curator & Admin Review",
  description:
    "Restricted scientific curation and publication oversight console reading live PostgreSQL state via RLS.",
};

interface LiveDatasetRow {
  id: string;
  slug: string;
  title: string;
  version: string;
  status: string;
  validation_status: string;
  is_published: boolean;
  record_count: number | null;
  coverage_start_year: number | null;
  coverage_end_year: number | null;
}

export default async function ReviewPage() {
  const session = await requireSession("/review", "/admin-login");
  const isStaff = canViewStaging(session.roles);
  const isAdmin = canPublishObservations(session.roles);

  if (!isStaff) {
    return (
      <div className="space-y-6">
        <PageHeader
          eyebrow="Administration"
          badge="Access Restricted"
          title="Curator & Admin Review"
          description="This console is restricted to authorized Curator and Administrator accounts."
        />
        <SectionCard>
          <div className="flex flex-col items-start gap-4 py-4 sm:flex-row sm:items-center">
            <span className="flex h-12 w-12 shrink-0 items-center justify-center rounded-xl border border-amber-300 bg-amber-50 text-amber-800">
              <Lock className="h-5 w-5" aria-hidden="true" />
            </span>
            <div className="space-y-1.5">
              <h2 className="text-base font-semibold text-forest">
                Insufficient permissions ({session.accountLabel} account)
              </h2>
              <p className="max-w-2xl text-sm leading-relaxed text-foreground/75">
                Viewing unpublished staging observations, audit events, and
                dataset publication controls requires an assigned{" "}
                <strong>Curator</strong> or <strong>Admin</strong> role in{" "}
                <code>public.user_roles</code>. Your current account retains
                read-only access to all published surveillance views.
              </p>
              <div className="flex flex-wrap gap-2.5 pt-2">
                <Link
                  href="/dashboard"
                  className="inline-flex h-9 items-center rounded-lg bg-primary px-4 text-xs font-medium text-white transition-colors hover:bg-forest"
                >
                  Return to Dashboard
                </Link>
                <Link
                  href="/admin-login?next=%2Freview"
                  className="inline-flex h-9 items-center rounded-lg border border-border bg-surface px-4 text-xs font-medium text-forest transition-colors hover:bg-background"
                >
                  Sign in with Staff Account
                </Link>
              </div>
            </div>
          </div>
        </SectionCard>
      </div>
    );
  }

  const supabase = await createSupabaseAuthServerClient();
  let loadError: string | null = null;
  let datasets: LiveDatasetRow[] = [];
  let totalObs = 0;
  let publishedObs = 0;
  let pendingObs = 0;
  let resistantObs = 0;
  let susceptibleObs = 0;
  let intermediateObs = 0;
  let nonSusceptibleObs = 0;

  if (!supabase) {
    loadError = "Supabase client could not be initialized.";
  } else {
    const [
      dsRes,
      totalRes,
      pubRes,
      pendRes,
      rRes,
      sRes,
      iRes,
      nsRes,
    ] = await Promise.all([
      supabase
        .from("datasets")
        .select(
          "id, slug, title, version, status, validation_status, is_published, record_count, coverage_start_year, coverage_end_year"
        )
        .order("slug", { ascending: true }),
      supabase
        .from("resistance_observations")
        .select("id", { count: "exact", head: true }),
      supabase
        .from("resistance_observations")
        .select("id", { count: "exact", head: true })
        .eq("is_published", true),
      supabase
        .from("resistance_observations")
        .select("id", { count: "exact", head: true })
        .eq("data_quality_status", "pending"),
      supabase
        .from("resistance_observations")
        .select("id", { count: "exact", head: true })
        .eq("reported_measure_type", "resistant"),
      supabase
        .from("resistance_observations")
        .select("id", { count: "exact", head: true })
        .eq("reported_measure_type", "susceptible"),
      supabase
        .from("resistance_observations")
        .select("id", { count: "exact", head: true })
        .eq("reported_measure_type", "intermediate"),
      supabase
        .from("resistance_observations")
        .select("id", { count: "exact", head: true })
        .eq("reported_measure_type", "non_susceptible"),
    ]);

    if (dsRes.error) {
      loadError = dsRes.error.message;
    } else {
      datasets = dsRes.data ?? [];
      totalObs = totalRes.count ?? 0;
      publishedObs = pubRes.count ?? 0;
      pendingObs = pendRes.count ?? 0;
      resistantObs = rRes.count ?? 0;
      susceptibleObs = sRes.count ?? 0;
      intermediateObs = iRes.count ?? 0;
      nonSusceptibleObs = nsRes.count ?? 0;
    }
  }

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Administration"
        badge={isAdmin ? "Admin Oversight · Live RLS" : "Curator Read · Live RLS"}
        title="Curator & Admin Review"
        description="Live PostgreSQL governance snapshot covering dataset publication state, observation quality totals, and strict measurement polarity counts."
        actions={
          <div className="flex items-center gap-2 rounded-lg border border-border bg-surface px-3 py-1.5 text-xs text-foreground/75">
            <span>Signed in as:</span>
            {session.roles.map((role) => (
              <RoleBadge key={role} role={role} />
            ))}
          </div>
        }
      />

      {loadError ? (
        <ErrorState
          title="Could not load live governance data"
          description={loadError}
        />
      ) : (
        <>
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
            <MetricCard
              label="Total Observations"
              value={totalObs.toLocaleString("en-US")}
              note="All rows in public.resistance_observations"
              icon={<Database className="h-4 w-4" />}
            />
            <MetricCard
              label="Published Live"
              value={publishedObs.toLocaleString("en-US")}
              note="Visible to authenticated users via RLS"
              icon={<CheckCircle2 className="h-4 w-4" />}
            />
            <MetricCard
              label="Pending Review"
              value={pendingObs.toLocaleString("en-US")}
              note="Held outside public views"
              icon={<ShieldAlert className="h-4 w-4" />}
            />
            <MetricCard
              label="Datasets Tracked"
              value={datasets.length.toLocaleString("en-US")}
              note={`${datasets.filter((d) => d.is_published).length} published`}
              icon={<ShieldCheck className="h-4 w-4" />}
            />
          </div>

          <SectionCard
            title="Live Measurement Polarity Breakdown"
            description="Counts remain strictly separated across R, S, I, and NS — zero cross-polarity conversion is ever performed."
          >
            <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
              <div className="rounded-lg border border-rose-200 bg-rose-50/70 p-4">
                <p className="text-xs font-semibold uppercase tracking-[0.06em] text-rose-900">
                  Resistant (% R)
                </p>
                <p className="mt-1 font-mono text-2xl font-semibold text-rose-950 tabular-nums">
                  {resistantObs.toLocaleString("en-US")}
                </p>
              </div>
              <div className="rounded-lg border border-primary/25 bg-light-green/70 p-4">
                <p className="text-xs font-semibold uppercase tracking-[0.06em] text-forest">
                  Susceptible (% S)
                </p>
                <p className="mt-1 font-mono text-2xl font-semibold text-forest tabular-nums">
                  {susceptibleObs.toLocaleString("en-US")}
                </p>
              </div>
              <div className="rounded-lg border border-amber-200 bg-amber-50/70 p-4">
                <p className="text-xs font-semibold uppercase tracking-[0.06em] text-amber-900">
                  Intermediate (% I)
                </p>
                <p className="mt-1 font-mono text-2xl font-semibold text-amber-950 tabular-nums">
                  {intermediateObs.toLocaleString("en-US")}
                </p>
              </div>
              <div className="rounded-lg border border-border bg-background/70 p-4">
                <p className="text-xs font-semibold uppercase tracking-[0.06em] text-foreground/75">
                  Non-Susceptible (% NS)
                </p>
                <p className="mt-1 font-mono text-2xl font-semibold text-forest tabular-nums">
                  {nonSusceptibleObs.toLocaleString("en-US")}
                </p>
              </div>
            </div>
          </SectionCard>

          <SectionCard
            title="Registered Datasets (Live RLS Query)"
            description="Publication mutations execute strictly through audited PostgreSQL RPCs (admin_set_dataset_publication & admin_set_reference_publication)."
          >
            <div className="overflow-x-auto">
              <table className="w-full min-w-[680px] text-left text-xs">
                <thead>
                  <tr className="border-b border-border text-[11px] font-semibold uppercase tracking-[0.06em] text-foreground/60">
                    <th className="pb-2.5 pr-4">Dataset</th>
                    <th className="pb-2.5 pr-4">Version</th>
                    <th className="pb-2.5 pr-4">Coverage</th>
                    <th className="pb-2.5 pr-4">Status</th>
                    <th className="pb-2.5 pr-4">Validation</th>
                    <th className="pb-2.5 pr-4 text-right">Rows</th>
                    <th className="pb-2.5">Public State</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-border/70">
                  {datasets.map((ds) => {
                    const coverage =
                      ds.coverage_start_year && ds.coverage_end_year
                        ? ds.coverage_start_year === ds.coverage_end_year
                          ? String(ds.coverage_start_year)
                          : `${ds.coverage_start_year}–${ds.coverage_end_year}`
                        : "—";
                    return (
                      <tr key={ds.id} className="align-top">
                        <td className="py-3 pr-4">
                          <p className="font-medium text-forest">{ds.title}</p>
                          <p className="mt-0.5 font-mono text-[11px] text-foreground/55">
                            {ds.slug}
                          </p>
                        </td>
                        <td className="py-3 pr-4 font-mono text-foreground/80">
                          {ds.version}
                        </td>
                        <td className="py-3 pr-4 tabular-nums text-foreground/80">
                          {coverage}
                        </td>
                        <td className="py-3 pr-4 font-mono text-foreground/80">
                          {ds.status}
                        </td>
                        <td className="py-3 pr-4 font-mono text-foreground/80">
                          {ds.validation_status}
                        </td>
                        <td className="py-3 pr-4 text-right font-mono tabular-nums text-forest">
                          {ds.record_count !== null
                            ? ds.record_count.toLocaleString("en-US")
                            : "—"}
                        </td>
                        <td className="py-3">
                          {ds.is_published ? (
                            <span className="inline-flex items-center rounded-full border border-primary/30 bg-light-green px-2.5 py-0.5 text-[11px] font-medium text-forest">
                              Published
                            </span>
                          ) : (
                            <span className="inline-flex items-center rounded-full border border-amber-300 bg-amber-50 px-2.5 py-0.5 text-[11px] font-medium text-amber-900">
                              Unpublished
                            </span>
                          )}
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
            <p className="mt-4 rounded-lg border border-border bg-background/70 px-3.5 py-2.5 text-xs leading-relaxed text-foreground/75">
              For safety, destructive schema changes, quarantined row exclusions,
              and bulk publication toggles remain governed through audited SQL
              RPC execution in Supabase rather than one-click browser buttons.
            </p>
          </SectionCard>
        </>
      )}
    </div>
  );
}
