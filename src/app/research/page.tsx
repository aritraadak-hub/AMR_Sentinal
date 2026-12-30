import type { Metadata } from "next";
import Link from "next/link";
import { BookOpen } from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";
import { FilterBar } from "@/components/ui/FilterBar";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";

export const metadata: Metadata = {
  title: "Research Library",
  description:
    "Reference workspace reserved for curated academic literature, surveillance guidelines, and methodological publications.",
};

const REFERENCE_CATEGORIES = [
  {
    title: "Surveillance Guidelines",
    description:
      "International and regional protocols governing antimicrobial susceptibility testing and reporting.",
  },
  {
    title: "Peer-Reviewed Literature",
    description:
      "Verified journal articles, systematic reviews, and methodological papers linked to platform analyses.",
  },
  {
    title: "Technical Standards & Taxonomies",
    description:
      "Nomenclature systems for bacterial species, antimicrobial classes, and breakpoint criteria.",
  },
] as const;

export default function ResearchPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research"
        badge="Library Empty"
        title="Research Library"
        description="Structured reference repository intended for organizing verified peer-reviewed literature, surveillance standards, and supporting research documents."
      />

      <FilterBar
        searchLabel="Search References"
        searchPlaceholder="Title, author, journal, or DOI..."
        statusNote="No references indexed yet"
        disabled
      >
        <div>
          <label
            htmlFor="research-category"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Category
          </label>
          <select
            id="research-category"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">All categories</option>
          </select>
        </div>
        <div>
          <label
            htmlFor="research-year"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Publication Year
          </label>
          <select
            id="research-year"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">All years</option>
          </select>
        </div>
        <div>
          <label
            htmlFor="research-type"
            className="mb-1.5 block text-xs font-medium text-foreground/75"
          >
            Document Type
          </label>
          <select
            id="research-type"
            disabled
            defaultValue=""
            className="h-9 w-full rounded-lg border border-border bg-background/50 px-3 text-sm text-foreground/70 disabled:cursor-not-allowed disabled:opacity-70"
          >
            <option value="">All types</option>
          </select>
        </div>
      </FilterBar>

      <SectionCard
        title="Reference Collection"
        description="Verified bibliographic records will appear here once literature curation is integrated."
      >
        <EmptyState
          icon={<BookOpen className="h-6 w-6" />}
          statusLabel="No References Added"
          title="No publications are cataloged yet"
          description="This library intentionally contains no placeholder citations or fabricated publications. Verified references with DOI and attribution metadata will be added in future phases."
          action={
            <Link
              href="/about"
              className="inline-flex items-center rounded-lg border border-border bg-surface px-4 py-2 text-sm font-medium text-forest transition-colors hover:bg-background"
            >
              About This Platform
            </Link>
          }
        />
      </SectionCard>

      <section aria-labelledby="categories-heading" className="grid grid-cols-1 gap-4 md:grid-cols-3">
        <h2 id="categories-heading" className="sr-only">
          Planned Reference Categories
        </h2>
        {REFERENCE_CATEGORIES.map((category) => (
          <SectionCard
            key={category.title}
            headingLevel="h3"
            title={category.title}
            contentClassName="pt-4"
          >
            <p className="text-sm leading-relaxed text-foreground/75">
              {category.description}
            </p>
          </SectionCard>
        ))}
      </section>
    </div>
  );
}
