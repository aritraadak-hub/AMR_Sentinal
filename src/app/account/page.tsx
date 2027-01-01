import type { Metadata } from "next";
import Link from "next/link";
import { KeyRound, Shield, ShieldCheck, UserCheck } from "lucide-react";
import { AccountProfileForm } from "@/components/auth/AccountProfileForm";
import { AccountSignOutButton } from "@/components/auth/AccountSignOutButton";
import { RoleBadge } from "@/components/auth/RoleBadge";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import {
  APP_ROLES,
  ROLE_DESCRIPTIONS,
  canViewStaging,
} from "@/lib/auth/roles";
import { requireSession } from "@/lib/supabase/auth-server";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Account Profile",
  description:
    "Manage your AMR Sentinel account profile, view assigned access roles, and inspect session details.",
};

function formatLastSignIn(raw: string | null): string {
  if (!raw) return "Active session";
  const parsed = new Date(raw);
  if (Number.isNaN(parsed.getTime())) return "Active session";
  return `${parsed.toISOString().slice(0, 16).replace("T", " ")} UTC`;
}

export default async function AccountPage() {
  const session = await requireSession("/account");
  const isStaff = canViewStaging(session.roles);

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Account"
        badge={`${session.accountLabel} Account`}
        title="Account Profile"
        description="Manage your profile identity, review your assigned least-privilege roles, and inspect current session security metadata."
        actions={<AccountSignOutButton />}
      />

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
        <div className="lg:col-span-2">
          <SectionCard
            title="Profile Details"
            description="Changes save directly to your personal record in public.user_profiles via Supabase RLS."
          >
            <AccountProfileForm initialSession={session} />
          </SectionCard>
        </div>

        <div className="space-y-6">
          <SectionCard
            title="Access & Assigned Roles"
            description="Read-only permissions enforced by PostgreSQL Row Level Security."
          >
            <div className="space-y-4">
              <div className="flex flex-wrap items-center gap-2">
                {session.roles.length > 0 ? (
                  session.roles.map((role) => (
                    <RoleBadge key={role} role={role} />
                  ))
                ) : (
                  <span className="inline-flex items-center gap-1.5 rounded-full border border-border bg-light-green/70 px-2.5 py-0.5 text-xs font-medium text-forest">
                    <UserCheck className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
                    Viewer (Standard Read-Only)
                  </span>
                )}
              </div>

              {session.roles.length > 0 ? (
                <ul className="space-y-2 border-t border-border pt-3 text-xs leading-relaxed text-foreground/75">
                  {session.roles.map((role) => (
                    <li key={role} className="flex items-start gap-2">
                      <ShieldCheck
                        className="mt-0.5 h-3.5 w-3.5 shrink-0 text-primary"
                        aria-hidden="true"
                      />
                      <span>{ROLE_DESCRIPTIONS[role]}</span>
                    </li>
                  ))}
                </ul>
              ) : (
                <p className="border-t border-border pt-3 text-xs leading-relaxed text-foreground/75">
                  Your account holds read-only access to all published AMR
                  surveillance views, datasets, and citation exports. Contact a
                  platform administrator to request elevated Researcher or
                  Curator permissions.
                </p>
              )}

              <p className="rounded-lg border border-border bg-background/70 px-3 py-2 text-[11px] leading-relaxed text-foreground/70">
                Elevated roles (Researcher, Curator, Admin) are assigned
                exclusively by administrators and cannot be self-granted.
              </p>

              {isStaff ? (
                <Link
                  href="/review"
                  className="inline-flex h-9 w-full items-center justify-center rounded-lg border border-primary/30 bg-light-green/70 px-3 text-xs font-medium text-forest transition-colors hover:bg-light-green"
                >
                  Open Curator &amp; Admin Review
                </Link>
              ) : (
                <Link
                  href="/dashboard"
                  className="inline-flex h-9 w-full items-center justify-center rounded-lg border border-border bg-background px-3 text-xs font-medium text-forest transition-colors hover:bg-light-green/60"
                >
                  Open Surveillance Dashboard
                </Link>
              )}
            </div>
          </SectionCard>
        </div>
      </div>

      <SectionCard
        title="Platform Role Taxonomy"
        description="Standard authenticated access tiers for AMR Sentinel. Public visitors may browse the portal overview, methodology, and about pages."
      >
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-4">
          <div className="rounded-lg border border-border bg-background/50 p-3.5">
            <span className="inline-flex items-center rounded-full border border-border bg-surface px-2.5 py-0.5 text-[11px] font-semibold uppercase tracking-[0.06em] text-forest">
              Viewer
            </span>
            <p className="mt-2 text-xs leading-relaxed text-foreground/75">
              Authenticated read-only access to published surveillance
              dashboards, explorer, trends, maps, and datasets (zero elevated
              database role rows).
            </p>
          </div>
          {APP_ROLES.map((role) => (
            <div
              key={role}
              className="rounded-lg border border-border bg-background/50 p-3.5"
            >
              <RoleBadge role={role} />
              <p className="mt-2 text-xs leading-relaxed text-foreground/75">
                {ROLE_DESCRIPTIONS[role]}
              </p>
            </div>
          ))}
        </div>
      </SectionCard>

      <SectionCard
        title="Session & Security"
        description="Verified details for your active Supabase Auth session."
      >
        <dl className="grid grid-cols-1 gap-4 text-xs sm:grid-cols-3">
          <div className="rounded-lg border border-border bg-background/50 p-3.5">
            <dt className="flex items-center gap-1.5 font-medium text-foreground/65">
              <Shield className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Account Reference
            </dt>
            <dd className="mt-1.5 break-all font-mono text-[11px] text-forest">
              {session.userId}
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/50 p-3.5">
            <dt className="flex items-center gap-1.5 font-medium text-foreground/65">
              <KeyRound className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Authentication Method
            </dt>
            <dd className="mt-1.5 font-medium text-forest">
              {session.authProvider}
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/50 p-3.5">
            <dt className="font-medium text-foreground/65">Last Sign-In</dt>
            <dd className="mt-1.5 font-medium text-forest">
              {formatLastSignIn(session.lastSignInAt)}
            </dd>
          </div>
        </dl>
      </SectionCard>
    </div>
  );
}
