import type { Metadata } from "next";
import Link from "next/link";
import { Info, KeyRound, LogOut, Shield, ShieldCheck } from "lucide-react";
import { AccountProfileForm } from "@/components/auth/AccountProfileForm";
import { RoleBadge } from "@/components/auth/RoleBadge";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import {
  MOCK_CURRENT_USER,
  ROLE_DESCRIPTIONS,
  type UserRole,
} from "@/lib/mock/auth-preview";

export const metadata: Metadata = {
  title: "Account Profile (UI Preview)",
  description:
    "Presentation-only researcher account profile and role overview for AMR Sentinel using mock data.",
};

const ALL_ROLES: UserRole[] = ["viewer", "researcher", "curator", "admin"];

export default function AccountPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Account"
        badge="Mock Profile Preview"
        title="Account Profile"
        description="Inspect researcher identity details, read-only role assignments, and session metadata. All fields below use mock preview data."
        actions={
          <button
            type="button"
            disabled
            className="inline-flex h-9 cursor-not-allowed items-center gap-2 rounded-lg border border-border bg-surface px-4 text-xs font-medium text-foreground/50"
          >
            <LogOut className="h-4 w-4" aria-hidden="true" />
            Sign out (auth inactive)
          </button>
        }
      />

      {/* Preview disclaimer */}
      <div
        className="flex items-start gap-2.5 rounded-xl border border-border bg-surface px-4 py-3 text-xs leading-relaxed text-foreground/80 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
        role="note"
      >
        <Info className="mt-0.5 h-4 w-4 shrink-0 text-primary" aria-hidden="true" />
        <p>
          <strong className="font-semibold text-forest">
            Presentation preview only.
          </strong>{" "}
          No live user session exists in Phase 4.2. Profile edits, role
          enforcement, password updates, and sign-out remain disabled until
          authentication is approved and implemented.
        </p>
      </div>

      {/* Main two-column layout */}
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
        <div className="lg:col-span-2">
          <SectionCard
            title="Profile Details"
            description="Basic researcher identity fields displayed alongside read-only verified email."
          >
            <AccountProfileForm initialProfile={MOCK_CURRENT_USER} />
          </SectionCard>
        </div>

        <div className="space-y-6">
          <SectionCard
            title="Access & Assigned Roles"
            description="Read-only role badges previewing future least-privilege access."
          >
            <div className="space-y-4">
              <div className="flex flex-wrap items-center gap-2">
                {MOCK_CURRENT_USER.roles.map((role) => (
                  <RoleBadge key={role} role={role} />
                ))}
              </div>
              <ul className="space-y-2 border-t border-border pt-3 text-xs leading-relaxed text-foreground/75">
                {MOCK_CURRENT_USER.roles.map((role) => (
                  <li key={role} className="flex items-start gap-2">
                    <ShieldCheck
                      className="mt-0.5 h-3.5 w-3.5 shrink-0 text-primary"
                      aria-hidden="true"
                    />
                    <span>{ROLE_DESCRIPTIONS[role]}</span>
                  </li>
                ))}
              </ul>
              <p className="rounded-lg border border-border bg-background/70 px-3 py-2 text-[11px] leading-relaxed text-foreground/70">
                Role assignments are managed strictly by platform administrators
                and cannot be modified from this page.
              </p>
              <Link
                href="/review"
                className="inline-flex h-9 w-full items-center justify-center rounded-lg border border-border bg-background px-3 text-xs font-medium text-forest transition-colors hover:bg-light-green/60"
              >
                Open Review Workspace Preview
              </Link>
            </div>
          </SectionCard>
        </div>
      </div>

      {/* Role taxonomy reference preview */}
      <SectionCard
        title="Platform Role Taxonomy (Preview Reference)"
        description="Illustrative badge states. Per Phase 4.6 decision D8, the mock viewer role will be removed during live auth integration, leaving researcher, curator, and admin (anonymous visitors retain public read-only access)."
      >
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-4">
          {ALL_ROLES.map((role) => (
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

      {/* Session & security metadata */}
      <SectionCard
        title="Session & Security"
        description="Read-only metadata previewing active account session details."
      >
        <dl className="grid grid-cols-1 gap-4 text-xs sm:grid-cols-3">
          <div className="rounded-lg border border-border bg-background/50 p-3.5">
            <dt className="flex items-center gap-1.5 font-medium text-foreground/65">
              <Shield className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              User Identifier (Mock)
            </dt>
            <dd className="mt-1.5 break-all font-mono text-[11px] text-forest">
              {MOCK_CURRENT_USER.id}
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/50 p-3.5">
            <dt className="flex items-center gap-1.5 font-medium text-foreground/65">
              <KeyRound className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Authentication Method
            </dt>
            <dd className="mt-1.5 font-medium text-forest">
              {MOCK_CURRENT_USER.authMethod}
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/50 p-3.5">
            <dt className="font-medium text-foreground/65">Session Status</dt>
            <dd className="mt-1.5 font-medium text-forest">
              {MOCK_CURRENT_USER.lastSignInLabel}
            </dd>
          </div>
        </dl>
      </SectionCard>
    </div>
  );
}
