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
      "Structured summary workspace for key surveillance indicators, coverage metrics, and high-level distributions once verified datasets are connected.",
    href: "/dashboard",
    icon: LayoutDashboard,
  },
  {
    title: "Resistance Map",
    description:
      "Spatial surveillance framework designed for geographic inspection of resistance observations with regional and taxonomic filtering.",
    href: "/map",
    icon: Globe,
  },
  {
    title: "Resistance Explorer",
    description:
      "Tabular query environment for filtering, reviewing, and cross-checking structured organism–antibiotic observation records.",
    href: "/explorer",
    icon: Table2,
  },
  {
    title: "Trend Analysis",
    description:
      "Comparative time-series workspace prepared for examining longitudinal resistance shifts across pathogens, drugs, and settings.",
    href: "/trends",
    icon: TrendingUp,
  },
  {
    title: "Dataset Library",
    description:
      "Central catalog structure for documenting source datasets, license terms, ingestion timestamps, and version history.",
    href: "/datasets",
    icon: Database,
  },
  {
    title: "Research Library",
    description:
      "Reference workspace intended for organizing peer-reviewed literature, surveillance standards, and supporting documentation.",
    href: "/research",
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
              This instance currently presents the Phase 2 user interface and
              application shell. No external datasets, databases, or live
              surveillance feeds are connected yet.
            </p>
            <dl className="mt-4 space-y-2 border-t border-border pt-3 text-xs">
              <div className="flex items-center justify-between gap-2">
                <dt className="text-foreground/65">Datasets Integrated</dt>
                <dd className="font-medium text-forest">None yet</dd>
              </div>
              <div className="flex items-center justify-between gap-2">
                <dt className="text-foreground/65">Current Milestone</dt>
                <dd className="font-medium text-forest">Phase 2 Shell</dd>
              </div>
              <div className="flex items-center justify-between gap-2">
                <dt className="text-foreground/65">Data Policy</dt>
                <dd className="font-medium text-forest">No fabricated data</dd>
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
            Core modules planned across the AMR Sentinel surveillance and
            research workflow. Each route currently provides an accessible page
            foundation ready for future data integration.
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
                Future surveillance analyses are planned around explicit schema
                validation, standardized organism and antimicrobial naming, and
                reproducible aggregation rules documented alongside every view.
              </p>
              <p>
                Analytical pipelines and automated ingestion services have not
                yet been implemented and will be introduced in later approved
                phases.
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
                AMR Sentinel does not display fabricated resistance rates,
                synthetic counts, or placeholder citations. Unavailable metrics
                are rendered as an em dash (—) rather than zero.
              </p>
              <p>
                Once datasets are integrated, each record will retain source
                attribution, license details, ingestion timestamps, and version
                metadata for academic verification.
              </p>
            </div>
          </div>
        </SectionCard>
      </div>
    </div>
  );
}
