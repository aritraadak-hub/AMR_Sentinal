import type { Metadata } from "next";
import Link from "next/link";
import { ArrowRight, ExternalLink, Pill } from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import { requireSession } from "@/lib/supabase/auth-server";
import { loadPublishedAntibioticsStatus } from "@/lib/surveillance/published-loader";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Antibiotics",
  description:
    "Read-only reference directory of published antimicrobial agents, WHOCC ATC codes, WHO AWaRe categories, and EML status via Supabase RLS.",
};

function getAwareBadgeClasses(category: string | null): string {
  switch (category) {
    case "access":
      return "border-primary/30 bg-light-green text-forest";
    case "watch":
      return "border-amber-300 bg-amber-50 text-amber-900";
    case "reserve":
      return "border-rose-300 bg-rose-50 text-rose-900";
    default:
      return "border-border bg-background text-foreground/70";
  }
}

function formatAwareLabel(category: string | null): string {
  if (!category || category === "not_classified") return "—";
  return category.charAt(0).toUpperCase() + category.slice(1);
}

export default async function AntibioticsPage() {
  await requireSession("/antibiotics");
  const status = await loadPublishedAntibioticsStatus();

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research"
        badge={
          status.status === "ready"
            ? `${status.antibiotics.length} Published`
            : "0 Published · RLS Read-Only"
        }
        title="Antibiotics Reference Directory"
        description="Published antimicrobial agents with WHOCC ATC codes, WHO AWaRe classifications, and Essential Medicines List status retrieved read-only via Supabase Row Level Security."
      />

      <SectionCard
        title="Published Antimicrobial Agents"
        description="Only agents explicitly marked is_published = true appear here; unreviewed or route-ambiguous metadata remains private."
      >
        {status.status === "ready" ? (
          <div className="space-y-4">
            <p className="text-xs font-medium text-forest">{status.message}</p>
            <div className="overflow-x-auto rounded-lg border border-border">
              <table className="min-w-full divide-y divide-border text-left text-sm">
                <caption className="sr-only">
                  Published antimicrobial agents from Supabase
                </caption>
                <thead className="bg-background/80 text-xs font-semibold uppercase tracking-wide text-forest">
                  <tr>
                    <th scope="col" className="px-4 py-3">
                      Agent
                    </th>
                    <th scope="col" className="px-4 py-3">
                      Code
                    </th>
                    <th scope="col" className="px-4 py-3">
                      Class / Subclass
                    </th>
                    <th scope="col" className="px-4 py-3">
                      WHOCC ATC
                    </th>
                    <th scope="col" className="px-4 py-3">
                      WHO AWaRe
                    </th>
                    <th scope="col" className="px-4 py-3">
                      WHO EML
                    </th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-border bg-surface">
                  {status.antibiotics.map((abx) => (
                    <tr key={abx.id} className="align-top hover:bg-background/40">
                      <td className="px-4 py-3 font-medium text-forest">
                        {abx.name}
                      </td>
                      <td className="px-4 py-3 font-mono text-xs text-foreground/75">
                        {abx.code}
                      </td>
                      <td className="px-4 py-3 text-xs text-foreground/80">
                        <div>{abx.antibiotic_class ?? "—"}</div>
                        {abx.subclass ? (
                          <div className="mt-0.5 text-foreground/65">
                            {abx.subclass}
                          </div>
                        ) : null}
                      </td>
                      <td className="px-4 py-3 text-xs tabular-nums">
                        {abx.atc_code ? (
                          <a
                            href={`https://atcddd.fhi.no/atc_ddd_index/?code=${encodeURIComponent(abx.atc_code)}`}
                            target="_blank"
                            rel="noopener noreferrer"
                            className="inline-flex items-center gap-1 font-mono font-medium text-primary underline decoration-primary/40 underline-offset-2 hover:text-forest"
                          >
                            {abx.atc_code}
                            <ExternalLink
                              className="h-3 w-3 shrink-0"
                              aria-hidden="true"
                            />
                          </a>
                        ) : (
                          <span className="text-foreground/55">—</span>
                        )}
                      </td>
                      <td className="px-4 py-3 text-xs">
                        {abx.aware_category &&
                        abx.aware_category !== "not_classified" ? (
                          <span
                            className={`inline-flex items-center rounded-full border px-2 py-0.5 text-[11px] font-medium ${getAwareBadgeClasses(abx.aware_category)}`}
                          >
                            {formatAwareLabel(abx.aware_category)}
                          </span>
                        ) : (
                          <span className="text-foreground/55">—</span>
                        )}
                      </td>
                      <td className="px-4 py-3 text-xs text-foreground/80">
                        {abx.who_essential === true
                          ? "Yes"
                          : abx.who_essential === false
                            ? "No"
                            : "—"}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        ) : (
          <EmptyState
            statusLabel={
              status.status === "unavailable"
                ? "Database Unavailable"
                : "0 Published Antibiotics"
            }
            icon={<Pill className="h-6 w-6" />}
            title={
              status.status === "unavailable"
                ? "Live Antibiotic Directory Unavailable"
                : "No Antibiotics Published Yet"
            }
            description={status.message}
            action={
              <div className="flex flex-wrap items-center justify-center gap-2.5">
                <Link
                  href="/datasets"
                  className="inline-flex items-center gap-2 rounded-lg bg-primary px-4 py-2 text-sm font-medium text-white transition-colors hover:bg-forest"
                >
                  Open Dataset Library
                  <ArrowRight className="h-4 w-4" aria-hidden="true" />
                </Link>
                <Link
                  href="/methodology"
                  className="inline-flex items-center gap-2 rounded-lg border border-border bg-surface px-4 py-2 text-sm font-medium text-forest transition-colors hover:bg-light-green/50"
                >
                  View Reference Rules
                </Link>
              </div>
            }
          />
        )}
      </SectionCard>

      <SectionCard
        title="ATC & AWaRe Verification Standards"
        description="Authoritative source rules applied to antimicrobial metadata prior to publication."
      >
        <dl className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
          <div className="rounded-lg border border-border bg-background/60 p-4">
            <dt className="text-sm font-semibold text-forest">
              WHOCC ATC Codes
            </dt>
            <dd className="mt-1.5 text-sm leading-relaxed text-foreground/75">
              ATC identifiers are assigned strictly from the WHO Collaborating
              Centre index. Missing or unverified codes remain NULL rather than
              guessed.
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/60 p-4">
            <dt className="text-sm font-semibold text-forest">
              Route-Dependent AWaRe Rules
            </dt>
            <dd className="mt-1.5 text-sm leading-relaxed text-foreground/75">
              Agents whose AWaRe or EML status depends on administration route
              (for example oral vs IV fosfomycin) preserve NULL when the source
              report does not specify a route.
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/60 p-4">
            <dt className="text-sm font-semibold text-forest">
              No Cross-Polarity Inference
            </dt>
            <dd className="mt-1.5 text-sm leading-relaxed text-foreground/75">
              Published agent listings never imply missing susceptibility or
              resistance observations and never convert % S into % R.
            </dd>
          </div>
        </dl>
      </SectionCard>
    </div>
  );
}
