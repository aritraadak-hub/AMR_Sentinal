import Link from "next/link";
import {
  ArrowRight,
  BookOpen,
  Database,
  FileCheck2,
  Globe,
  Info,
  LayoutDashboard,
  ShieldCheck,
  Table2,
  TrendingUp,
} from "lucide-react";
import { BrandMark } from "@/components/brand/BrandMark";
import { SectionCard } from "@/components/ui/SectionCard";
import { SITE_CONFIG } from "@/config/site";

const CAPABILITIES = [
  {
    title: "Global Dashboard",
    description:
      "Multi-mode summary workspace reading verified published observations via RLS, with isolated R/S/I/NS modes, weighted calculations, and CSV/JSON exports.",
    href: "/dashboard",
    icon: LayoutDashboard,
  },
  {
    title: "Resistance Map",
    description:
      "Geographic filter workspace with R/S/I/NS colour legend, regional overview, and honest empty state until verified observations are published.",
    href: "/map",
    icon: Globe,
  },
  {
    title: "Resistance Explorer",
    description:
      "Searchable, sortable, filterable table with null-safe sorting, small-sample tags, % suppressed in PDF badges, provenance, and CSV/JSON exports.",
    href: "/explorer",
    icon: Table2,
  },
  {
    title: "Trend Analysis",
    description:
      "Compare organism and antibiotic trajectories over time with explicit missing-year gaps, year-by-year table, and CSV/JSON export.",
    href: "/trends",
    icon: TrendingUp,
  },
  {
    title: "Dataset Library",
    description:
      "Live RLS status check for published datasets alongside a searchable catalog demonstrating metadata, measure tags, and provenance cards.",
    href: "/datasets",
    icon: Database,
  },
  {
    title: "Organisms & Antibiotics",
    description:
      "Dedicated read-only RLS reference directories for verified bacterial taxonomy (NCBI links, phenotype subsets), ATC codes, and WHO AWaRe status.",
    href: "/organisms",
    icon: BookOpen,
  },
] as const;

export default function HomePage() {
  return (
    <div className="space-y-8">
      {/* Hero / Introduction */}
      <section className="rounded-xl border border-border bg-surface p-6 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)] sm:p-10">
        <div className="flex flex-col gap-6 lg:flex-row lg:items-start lg:justify-between">
          <div className="max-w-3xl">
            <div className="mb-5 flex flex-wrap items-center gap-3">
              <div className="inline-flex items-center gap-2.5 rounded-lg border border-border bg-background px-3 py-1.5">
                <BrandMark size={24} />
                <div className="leading-tight">
                  <span className="block text-xs font-semibold tracking-tight text-forest">
                    {SITE_CONFIG.name}
                  </span>
                  <span className="block text-[10px] font-medium text-primary">
                    {SITE_CONFIG.subtitle}
                  </span>
                </div>
              </div>
              <span className="inline-flex items-center gap-1.5 rounded-full border border-border bg-light-green px-3 py-1 text-xs font-medium text-forest">
                <span
                  className="h-1.5 w-1.5 rounded-full bg-emerald"
                  aria-hidden="true"
                />
                {SITE_CONFIG.phase.statusBadge}
              </span>
            </div>

            <h1 className="text-3xl font-semibold tracking-tight text-forest sm:text-4xl">
              {SITE_CONFIG.fullName}
            </h1>

            <p className="mt-4 max-w-2xl text-base leading-relaxed text-foreground/80">
              AMR Sentinel is a research-grade web platform designed to support
              structured antimicrobial resistance surveillance, transparent
              scientific visualization, and reproducible academic manuscript
              preparation.
            </p>

            <div className="mt-7 flex flex-wrap items-center gap-3">
              <Link
                href="/dashboard"
                className="inline-flex items-center gap-2 rounded-lg bg-primary px-5 py-2.5 text-sm font-medium text-white transition-colors hover:bg-forest"
              >
                Explore Dashboard
                <ArrowRight className="h-4 w-4" aria-hidden="true" />
              </Link>
              <Link
                href="/datasets"
                className="inline-flex items-center gap-2 rounded-lg border border-border bg-surface px-5 py-2.5 text-sm font-medium text-forest transition-colors hover:bg-background"
              >
                Explore Datasets
              </Link>
            </div>
          </div>

          <aside
            aria-label="Platform status notice"
            className="w-full shrink-0 rounded-xl border border-border bg-background p-5 lg:max-w-xs"
          >
            <div className="flex items-center gap-2 text-sm font-semibold text-forest">
              <Info className="h-4 w-4 text-primary" aria-hidden="true" />
              <span>Development Status</span>
            </div>
            <p className="mt-2.5 text-sm leading-relaxed text-foreground/75">
              Surveillance and reference routes query Supabase read-only via RLS
              by default, keeping Synthetic Demo mode strictly separate behind a
              toggle. All <strong>805 PDF-verified observations</strong> (90 R,
              711 S, 4 I) are staged live and unpublished pending Gates G2–G4.
            </p>
            <dl className="mt-4 space-y-2 border-t border-border pt-3 text-xs">
              <div className="flex items-center justify-between gap-2">
                <dt className="text-foreground/65">Published Datasets</dt>
                <dd className="font-medium text-forest">0 (805 rows staged)</dd>
              </div>
              <div className="flex items-center justify-between gap-2">
                <dt className="text-foreground/65">Staging (Step 2F)</dt>
                <dd className="font-medium text-forest">Closed (U1–U8 PASS)</dd>
              </div>
              <div className="flex items-center justify-between gap-2">
                <dt className="text-foreground/65">Next Checkpoint</dt>
                <dd className="font-medium text-forest">Gate G2 Pending</dd>
              </div>
            </dl>
          </aside>
        </div>
      </section>

      {/* Platform Capabilities */}
      <section aria-labelledby="capabilities-heading" className="space-y-4">
        <div>
          <h2
            id="capabilities-heading"
            className="text-lg font-semibold tracking-tight text-forest"
          >
            Platform Capabilities
          </h2>
          <p className="mt-1 text-sm leading-relaxed text-foreground/75">
            Core modules across the 14-route AMR Sentinel research platform.
            Data-backed routes default to read-only verified RLS queries and
            show honest empty states until Gate G4 publication is approved.
          </p>
        </div>

        <div className="grid grid-cols-1 gap-4 md:grid-cols-2 xl:grid-cols-3">
          {CAPABILITIES.map((capability) => {
            const Icon = capability.icon;
            return (
              <Link
                key={capability.href}
                href={capability.href}
                className="group flex flex-col rounded-xl border border-border bg-surface p-5 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)] transition-colors hover:border-primary/50 hover:bg-surface"
              >
                <div className="flex items-center justify-between gap-3">
                  <span
                    className="flex h-10 w-10 items-center justify-center rounded-lg border border-border bg-light-green/60 text-primary"
                    aria-hidden="true"
                  >
                    <Icon className="h-5 w-5" />
                  </span>
                  <ArrowRight
                    className="h-4 w-4 text-foreground/35 transition-transform group-hover:translate-x-0.5 group-hover:text-primary"
                    aria-hidden="true"
                  />
                </div>
                <h3 className="mt-4 text-base font-semibold tracking-tight text-forest">
                  {capability.title}
                </h3>
                <p className="mt-1.5 flex-1 text-sm leading-relaxed text-foreground/75">
                  {capability.description}
                </p>
              </Link>
            );
          })}
        </div>
      </section>

      {/* Methodology & Provenance */}
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
        <SectionCard
          title="Research Methodology"
          description="Structured principles guiding future analytical workflows and publication outputs."
          action={
            <Link
              href="/methodology"
              className="inline-flex items-center gap-1 text-xs font-semibold text-primary hover:text-forest"
            >
              Read more
              <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
            </Link>
          }
        >
          <div className="flex items-start gap-3.5">
            <span
              className="mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border border-border bg-light-green/60 text-primary"
              aria-hidden="true"
            >
              <FileCheck2 className="h-4 w-4" />
            </span>
            <div className="space-y-2 text-sm leading-relaxed text-foreground/80">
              <p>
                Surveillance views enforce weighted percentages{" "}
                <code className="font-mono text-xs text-forest">
                  (Σ n / Σ N × 100)
                </code>
                , strict <code className="font-mono text-xs">R/S/I/NS</code>{" "}
                isolation, small-sample warnings (<code className="font-mono text-xs">n &lt; 30</code>),
                and explicit gaps for missing or zero denominators.
              </p>
              <p>
                No resistance values are ever derived as{" "}
                <code className="font-mono text-xs">100 − % S</code>.
              </p>
            </div>
          </div>
        </SectionCard>

        <SectionCard
          title="Data Provenance & Transparency"
          description="Clear separation between interface architecture and verified scientific evidence."
          action={
            <Link
              href="/about"
              className="inline-flex items-center gap-1 text-xs font-semibold text-primary hover:text-forest"
            >
              About project
              <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
            </Link>
          }
        >
          <div className="flex items-start gap-3.5">
            <span
              className="mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border border-border bg-light-green/60 text-primary"
              aria-hidden="true"
            >
              <ShieldCheck className="h-4 w-4" />
            </span>
            <div className="space-y-2 text-sm leading-relaxed text-foreground/80">
              <p>
                Synthetic demonstration fixtures are strictly separated behind a
                manual toggle and never substituted silently — zero fabricated
                findings, authors, journals, or DOIs. Unavailable metrics
                display as an em dash (—), never zero.
              </p>
              <p>
                All 805 staged observations (90 R, 711 S, 4 I) remain pending,
                ineligible, and unpublished in Supabase until human approval
                gates G2–G4 close.
              </p>
            </div>
          </div>
        </SectionCard>
      </div>
    </div>
  );
}
