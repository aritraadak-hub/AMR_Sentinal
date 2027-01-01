import type { Metadata } from "next";
import Link from "next/link";
import { ArrowRight, ExternalLink, Microscope } from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import { requireSession } from "@/lib/supabase/auth-server";
import { loadPublishedOrganismsStatus } from "@/lib/surveillance/published-loader";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "Organisms",
  description:
    "Read-only reference directory of published bacterial organisms, NCBI Taxonomy identifiers, and phenotype subset hierarchies via Supabase RLS.",
};

function formatEnumLabel(value: string | null): string {
  if (!value) return "—";
  return value
    .split("_")
    .map((part) => part.charAt(0).toUpperCase() + part.slice(1))
    .join(" ");
}

export default async function OrganismsPage() {
  await requireSession("/organisms");
  const status = await loadPublishedOrganismsStatus();
  const byId = new Map(status.organisms.map((org) => [org.id, org]));

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research"
        badge={
          status.status === "ready"
            ? `${status.organisms.length} Published`
            : "0 Published · RLS Read-Only"
        }
        title="Organisms Reference Directory"
        description="Published surveillance organisms, Gram status, NCBI Taxonomy links, and phenotype subset hierarchies retrieved read-only via Supabase Row Level Security."
      />

      <SectionCard
        title="Published Organism Records"
        description="Only reference rows explicitly marked is_published = true appear here; staged and unreviewed taxonomy rows remain private."
      >
        {status.status === "ready" ? (
          <div className="space-y-4">
            <p className="text-xs font-medium text-forest">{status.message}</p>
            <div className="overflow-x-auto rounded-lg border border-border">
              <table className="min-w-full divide-y divide-border text-left text-sm">
                <caption className="sr-only">
                  Published AMR surveillance organisms from Supabase
                </caption>
                <thead className="bg-background/80 text-xs font-semibold uppercase tracking-wide text-forest">
                  <tr>
                    <th scope="col" className="px-4 py-3">
                      Scientific Name
                    </th>
                    <th scope="col" className="px-4 py-3">
                      Code
                    </th>
                    <th scope="col" className="px-4 py-3">
                      Rank / Subset
                    </th>
                    <th scope="col" className="px-4 py-3">
                      Gram Status
                    </th>
                    <th scope="col" className="px-4 py-3">
                      WHO Priority
                    </th>
                    <th scope="col" className="px-4 py-3">
                      NCBI Taxon ID
                    </th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-border bg-surface">
                  {status.organisms.map((org) => {
                    const parent = org.parent_organism_id
                      ? byId.get(org.parent_organism_id)
                      : undefined;
                    return (
                      <tr key={org.id} className="align-top hover:bg-background/40">
                        <td className="px-4 py-3">
                          <div className="font-medium italic text-forest">
                            {org.scientific_name}
                          </div>
                          {org.common_name ? (
                            <div className="mt-0.5 text-xs text-foreground/65">
                              {org.common_name}
                            </div>
                          ) : null}
                          {parent ? (
                            <div className="mt-0.5 text-xs text-foreground/70">
                              Subset of{" "}
                              <span className="italic">
                                {parent.scientific_name}
                              </span>
                            </div>
                          ) : null}
                        </td>
                        <td className="px-4 py-3 font-mono text-xs text-foreground/75">
                          {org.code}
                        </td>
                        <td className="px-4 py-3 text-xs text-foreground/80">
                          <div>{formatEnumLabel(org.taxonomic_rank)}</div>
                          {org.is_phenotype_subset ? (
                            <span className="mt-1 inline-flex items-center rounded-full border border-primary/25 bg-light-green px-2 py-0.5 text-[11px] font-medium text-forest">
                              Phenotype subset
                            </span>
                          ) : null}
                        </td>
                        <td className="px-4 py-3 text-xs text-foreground/80">
                          {formatEnumLabel(org.gram_status)}
                        </td>
                        <td className="px-4 py-3 text-xs text-foreground/80">
                          {formatEnumLabel(org.who_priority_tier)}
                        </td>
                        <td className="px-4 py-3 text-xs tabular-nums">
                          {org.ncbi_taxon_id !== null ? (
                            <a
                              href={`https://www.ncbi.nlm.nih.gov/taxonomy/Browser/wwwtax.cgi?id=${org.ncbi_taxon_id}`}
                              target="_blank"
                              rel="noopener noreferrer"
                              className="inline-flex items-center gap-1 font-mono font-medium text-primary underline decoration-primary/40 underline-offset-2 hover:text-forest"
                            >
                              {org.ncbi_taxon_id}
                              <ExternalLink
                                className="h-3 w-3 shrink-0"
                                aria-hidden="true"
                              />
                            </a>
                          ) : (
                            <span className="text-foreground/55">—</span>
                          )}
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </div>
        ) : (
          <EmptyState
            statusLabel={
              status.status === "unavailable"
                ? "Database Unavailable"
                : "0 Published Organisms"
            }
            icon={<Microscope className="h-6 w-6" />}
            title={
              status.status === "unavailable"
                ? "Live Organism Directory Unavailable"
                : "No Organisms Published Yet"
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
        title="Taxonomy & Phenotype Hierarchy Rules"
        description="Metadata standards enforced before any organism reference record is published."
      >
        <dl className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
          <div className="rounded-lg border border-border bg-background/60 p-4">
            <dt className="text-sm font-semibold text-forest">
              Verified NCBI Taxon IDs
            </dt>
            <dd className="mt-1.5 text-sm leading-relaxed text-foreground/75">
              Species identifiers are recorded only when verified against NCBI
              Taxonomy. Unassigned phenotype subsets preserve NULL rather than
              inheriting an unverified ID.
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/60 p-4">
            <dt className="text-sm font-semibold text-forest">
              Phenotype Subset Linkage
            </dt>
            <dd className="mt-1.5 text-sm leading-relaxed text-foreground/75">
              Phenotype subsets (such as MRSA) remain flagged with{" "}
              <code className="rounded bg-surface px-1 font-mono text-xs">
                is_phenotype_subset = true
              </code>{" "}
              and linked to their parent species to prevent double-counting.
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/60 p-4">
            <dt className="text-sm font-semibold text-forest">
              Gated Reference Publishing
            </dt>
            <dd className="mt-1.5 text-sm leading-relaxed text-foreground/75">
              No unpublished organism is exposed to anonymous visitors. Parent
              reference publication is managed explicitly under Gate G4 using
              Migration 0007 RPCs.
            </dd>
          </div>
        </dl>
      </SectionCard>
    </div>
  );
}
