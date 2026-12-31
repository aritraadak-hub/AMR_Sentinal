import type { Metadata } from "next";
import { ResearchWorkspace } from "@/components/research/ResearchWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";

export const metadata: Metadata = {
  title: "Research Library (Template Preview)",
  description:
    "Searchable offline reference workspace with copyable APA, BibTeX, and plain-text citation templates. Contains zero fabricated publications.",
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
        badge="Synthetic Templates Only"
        title="Research Library"
        description="Search structured reference templates and copy honest citation snippets built strictly from available fields. No papers or DOIs are fabricated."
      />

      <ResearchWorkspace />

      <section
        aria-labelledby="categories-heading"
        className="grid grid-cols-1 gap-4 md:grid-cols-3"
      >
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
