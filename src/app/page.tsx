import Link from "next/link";
import {
  Activity,
  ArrowRight,
  BookOpen,
  Database,
  ExternalLink,
  FileCheck2,
  FlaskConical,
  Globe,
  Lock,
  LogIn,
  Microscope,
  Pill,
  Shield,
  ShieldCheck,
  Table2,
  TrendingUp,
  UserPlus,
} from "lucide-react";
import { BrandMark } from "@/components/brand/BrandMark";
import { EvidenceTypeBadge } from "@/components/research/EvidenceTypeBadge";
import { SectionCard } from "@/components/ui/SectionCard";
import { SITE_CONFIG } from "@/config/site";
import { RESEARCH_SECTIONS_CATALOG } from "@/lib/research/scientific-readiness";
import { getSessionSummary } from "@/lib/supabase/auth-server";
import { loadPortalOverviewSummary } from "@/lib/surveillance/published-loader";

export const dynamic = "force-dynamic";

const PORTAL_MODULES = [
  {
    title: "Resistance Explorer",
    description:
      "Searchable, sortable observation table with provenance references, n<30 warnings, and % suppressed in PDF indicators.",
    href: "/explorer",
    icon: Table2,
  },
  {
    title: "Trend Analysis",
    description:
      "Multi-year organism and antimicrobial comparison charts with honest gaps across missing years and zero denominators.",
    href: "/trends",
    icon: TrendingUp,
  },
  {
    title: "Primary Sources",
    description:
      "Primary surveillance networks, linked annual reports, and copyable APA, BibTeX, and plain-text citations.",
    href: "/research",
    icon: BookOpen,
  },
  {
    title: "Organisms Directory",
    description:
      "Bacterial taxonomy, Gram status, NCBI Taxonomy links, and MRSA phenotype subset hierarchy.",
    href: "/organisms",
    icon: Microscope,
  },
  {
    title: "Antibiotics Directory",
    description:
      "Antimicrobial agents with verified WHOCC ATC codes, WHO AWaRe categories, and EML status.",
    href: "/antibiotics",
    icon: Pill,
  },
] as const;

function formatCount(value: number | null): string {
  return value === null ? "—" : value.toLocaleString("en-US");
}

export default async function HomePage() {
  const [overview, session] = await Promise.all([
    loadPortalOverviewSummary(),
    getSessionSummary(),
  ]);

  const totalObs = overview.observationCount;
  const yearLabel =
    overview.yearMin !== null && overview.yearMax !== null
      ? `${overview.yearMin}–${overview.yearMax}`
      : "—";

  const polarityCards = [
    {
      code: "R",
      label: "Resistant",
      count: overview.resistantCount,
      classes: "border-rose-200 bg-rose-50/60",
      badgeClasses: "border-rose-300 bg-rose-100 text-rose-900",
      note: "Reported resistant counts only",
    },
    {
      code: "S",
      label: "Susceptible",
      count: overview.susceptibleCount,
      classes: "border-primary/25 bg-light-green/45",
      badgeClasses: "border-primary/30 bg-light-green text-forest",
      note: "Never inverted to 100 − % S",
    },
    {
      code: "I",
      label: "Intermediate",
      count: overview.intermediateCount,
      classes: "border-amber-200 bg-amber-50/60",
      badgeClasses: "border-amber-300 bg-amber-100 text-amber-900",
      note: "Isolated intermediate rows",
    },
    {
      code: "NS",
      label: "Non-susceptible",
      count: overview.nonSusceptibleCount,
      classes: "border-border bg-background/60",
      badgeClasses: "border-border bg-surface text-foreground/75",
      note: "Shown as empty when 0 rows",
    },
  ] as const;

  return (
    <div className="space-y-8">
      {/* Scientific Surveillance Portal Hero */}
      <section className="rounded-xl border border-border bg-surface p-6 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)] sm:p-10">
        <div className="flex flex-col gap-8 lg:flex-row lg:items-start lg:justify-between">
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
                {overview.status === "ready"
                  ? `Verified Live Data · ${yearLabel}`
                  : overview.status === "empty"
                    ? "0 Published Observations"
                    : "Data Connection Unavailable"}
              </span>
            </div>

            <h1 className="text-3xl font-semibold tracking-tight text-forest sm:text-4xl">
              {SITE_CONFIG.fullName}
            </h1>

            <p className="mt-4 max-w-2xl text-base leading-relaxed text-foreground/80">
              A research-grade antimicrobial resistance surveillance portal
              built on verified primary institutional reports, strict{" "}
              <strong className="font-semibold text-forest">R / S / I / NS</strong>{" "}
              measurement isolation, full PDF-level provenance, and reproducible
              academic exports.
            </p>

            <div className="mt-7 flex flex-wrap items-center gap-3">
              {session ? (
                <>
                  <Link
                    href="/dashboard"
                    className="inline-flex items-center gap-2 rounded-lg bg-primary px-5 py-2.5 text-sm font-medium text-white transition-colors hover:bg-forest"
                  >
                    Open Global Dashboard
                    <ArrowRight className="h-4 w-4" aria-hidden="true" />
                  </Link>
                  <Link
                    href="/explorer"
                    className="inline-flex items-center gap-2 rounded-lg border border-border bg-surface px-5 py-2.5 text-sm font-medium text-forest transition-colors hover:bg-background"
                  >
                    Browse Explorer
                  </Link>
                </>
              ) : (
                <>
                  <Link
                    href="/login"
                    className="inline-flex items-center gap-2 rounded-lg bg-primary px-5 py-2.5 text-sm font-medium text-white transition-colors hover:bg-forest"
                  >
                    <LogIn className="h-4 w-4" aria-hidden="true" />
                    Sign In to Explore Data
                  </Link>
                  <Link
                    href="/signup"
                    className="inline-flex items-center gap-2 rounded-lg border border-border bg-surface px-5 py-2.5 text-sm font-medium text-forest transition-colors hover:bg-background"
                  >
                    <UserPlus className="h-4 w-4 text-primary" aria-hidden="true" />
                    Create Account
                  </Link>
                  <Link
                    href="/admin-login"
                    className="inline-flex items-center gap-1.5 px-2 py-2 text-xs font-medium text-foreground/70 transition-colors hover:text-forest"
                  >
                    <Shield className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
                    Admin Portal
                  </Link>
                </>
              )}
            </div>
          </div>

          {/* Account access summary card */}
          <aside
            aria-label="Account access tiers"
            className="w-full shrink-0 rounded-xl border border-border bg-background p-5 lg:max-w-xs"
          >
            <div className="flex items-center gap-2 text-sm font-semibold text-forest">
              <ShieldCheck className="h-4 w-4 text-primary" aria-hidden="true" />
              <span>Access &amp; Transparency</span>
            </div>
            <p className="mt-2 text-xs leading-relaxed text-foreground/75">
              This overview, methodology, and source summary are open to all
              visitors. Detailed tables, charts, datasets, and exports require a
              signed-in account.
            </p>
            <ul className="mt-3.5 space-y-2 border-t border-border pt-3 text-xs text-foreground/80">
              <li className="flex items-start gap-2">
                <span className="mt-1 h-1.5 w-1.5 shrink-0 rounded-full bg-emerald" aria-hidden="true" />
                <span>
                  <strong className="text-forest">Viewer:</strong> Read-only
                  access to verified observations and directories.
                </span>
              </li>
              <li className="flex items-start gap-2">
                <span className="mt-1 h-1.5 w-1.5 shrink-0 rounded-full bg-primary" aria-hidden="true" />
                <span>
                  <strong className="text-forest">Researcher:</strong> Verified
                  data exploration, affiliation profile, and exports.
                </span>
              </li>
              <li className="flex items-start gap-2">
                <span className="mt-1 h-1.5 w-1.5 shrink-0 rounded-full bg-forest" aria-hidden="true" />
                <span>
                  <strong className="text-forest">Admin / Curator:</strong>{" "}
                  Invite-only staging review and publication controls.
                </span>
              </li>
            </ul>
          </aside>
        </div>
      </section>

      {/* Live Real-Data KPI Strip */}
      <section aria-labelledby="portal-metrics-heading" className="space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2
            id="portal-metrics-heading"
            className="text-sm font-semibold uppercase tracking-[0.06em] text-foreground/65"
          >
            Verified Surveillance Snapshot (Live Supabase RLS)
          </h2>
          <span className="text-xs text-foreground/65 tabular-nums">
            Coverage: {yearLabel} · India
          </span>
        </div>

        <div className="grid grid-cols-2 gap-4 lg:grid-cols-5">
          <div className="rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]">
            <p className="flex items-center gap-1.5 text-[11px] font-medium uppercase tracking-[0.05em] text-foreground/65">
              <Activity className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Observations
            </p>
            <p className="mt-2 font-mono text-2xl font-semibold text-forest tabular-nums sm:text-3xl">
              {formatCount(totalObs)}
            </p>
            <p className="mt-1 text-[11px] text-foreground/65">
              Published aggregate rows
            </p>
          </div>
          <div className="rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]">
            <p className="flex items-center gap-1.5 text-[11px] font-medium uppercase tracking-[0.05em] text-foreground/65">
              <Database className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Datasets
            </p>
            <p className="mt-2 font-mono text-2xl font-semibold text-forest tabular-nums sm:text-3xl">
              {formatCount(overview.datasetCount)}
            </p>
            <p className="mt-1 text-[11px] text-foreground/65">
              From {formatCount(overview.sourceCount)} primary sources
            </p>
          </div>
          <div className="rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]">
            <p className="flex items-center gap-1.5 text-[11px] font-medium uppercase tracking-[0.05em] text-foreground/65">
              <Microscope className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Organisms
            </p>
            <p className="mt-2 font-mono text-2xl font-semibold text-forest tabular-nums sm:text-3xl">
              {formatCount(overview.organismCount)}
            </p>
            <p className="mt-1 text-[11px] text-foreground/65">
              Includes MRSA subset
            </p>
          </div>
          <div className="rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]">
            <p className="flex items-center gap-1.5 text-[11px] font-medium uppercase tracking-[0.05em] text-foreground/65">
              <FlaskConical className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Antibiotics
            </p>
            <p className="mt-2 font-mono text-2xl font-semibold text-forest tabular-nums sm:text-3xl">
              {formatCount(overview.antibioticCount)}
            </p>
            <p className="mt-1 text-[11px] text-foreground/65">
              Verified agent records
            </p>
          </div>
          <div className="col-span-2 rounded-xl border border-border bg-surface p-4 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)] lg:col-span-1">
            <p className="flex items-center gap-1.5 text-[11px] font-medium uppercase tracking-[0.05em] text-foreground/65">
              <Globe className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Countries
            </p>
            <p className="mt-2 font-mono text-2xl font-semibold text-forest tabular-nums sm:text-3xl">
              {formatCount(overview.countryCount)}
            </p>
            <p className="mt-1 text-[11px] text-foreground/65">
              Years: {yearLabel}
            </p>
          </div>
        </div>
      </section>

      {/* Isolated Measurement Polarity Breakdown */}
      <SectionCard
        title="Strictly Isolated Measurement Modes"
        description="Published observation counts by reported polarity. Resistant (% R), Susceptible (% S), Intermediate (% I), and Non-susceptible (% NS) are never combined or derived from one another."
      >
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {polarityCards.map((item) => (
            <div
              key={item.code}
              className={`rounded-xl border p-4 ${item.classes}`}
            >
              <div className="flex items-center justify-between gap-2">
                <span
                  className={`inline-flex items-center rounded border px-2 py-0.5 font-mono text-xs font-semibold ${item.badgeClasses}`}
                >
                  {item.code}
                </span>
                <span className="text-xs font-medium text-forest">
                  {item.label}
                </span>
              </div>
              <p className="mt-3 font-mono text-2xl font-semibold text-forest tabular-nums">
                {formatCount(item.count)}
              </p>
              <p className="mt-1 text-[11px] text-foreground/70">{item.note}</p>
            </div>
          ))}
        </div>
      </SectionCard>

      {/* Active Primary Surveillance Sources */}
      {overview.sources.length > 0 ? (
        <section aria-labelledby="sources-overview-heading" className="space-y-4">
          <div className="flex flex-wrap items-end justify-between gap-2">
            <div>
              <h2
                id="sources-overview-heading"
                className="text-lg font-semibold tracking-tight text-forest"
              >
                Verified Primary Surveillance Sources
              </h2>
              <p className="mt-1 text-sm text-foreground/75">
                Every published observation links directly back to its source
                institution, report PDF, table, and page number.
              </p>
            </div>
            <Link
              href={session ? "/research" : "/login?next=%2Fresearch"}
              className="inline-flex items-center gap-1 text-xs font-semibold text-primary hover:text-forest"
            >
              View citations
              <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
            </Link>
          </div>

          <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
            {overview.sources.map((src) => {
              const linkedCount = overview.datasets.filter(
                (d) => d.data_source_id === src.id
              ).length;
              return (
                <article
                  key={src.id}
                  className="flex flex-col rounded-xl border border-border bg-surface p-5 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]"
                >
                  <div className="flex items-start justify-between gap-3">
                    <h3 className="text-base font-semibold tracking-tight text-forest">
                      {src.name}
                      {src.acronym ? ` (${src.acronym})` : ""}
                    </h3>
                    <span className="shrink-0 rounded-full border border-primary/25 bg-light-green px-2.5 py-0.5 text-[11px] font-medium text-forest tabular-nums">
                      {linkedCount} report{linkedCount === 1 ? "" : "s"}
                    </span>
                  </div>
                  {src.description ? (
                    <p className="mt-2 flex-1 text-sm leading-relaxed text-foreground/75">
                      {src.description}
                    </p>
                  ) : null}
                  {src.official_url ? (
                    <a
                      href={src.official_url}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="mt-4 inline-flex w-fit items-center gap-1.5 text-xs font-medium text-primary underline decoration-primary/35 underline-offset-2 hover:text-forest"
                    >
                      Official Source Portal
                      <ExternalLink className="h-3.5 w-3.5" aria-hidden="true" />
                    </a>
                  ) : null}
                </article>
              );
            })}
          </div>
        </section>
      ) : null}

      {/* 9 Research Sections Grid (Explicit Evidence Layers) */}
      <section aria-labelledby="research-sections-heading" className="space-y-4">
        <div>
          <h2
            id="research-sections-heading"
            className="text-lg font-semibold tracking-tight text-forest"
          >
            Nine-Section Research Architecture
          </h2>
          <p className="mt-1 text-sm text-foreground/75">
            Every module explicitly separates{" "}
            <strong className="text-forest">observed surveillance data</strong>,{" "}
            <strong className="text-teal-900">raw assembly metadata</strong>, and{" "}
            <strong className="text-foreground/80">unexecuted evaluations</strong>{" "}
            so no placeholder results are mistaken for scientific findings.
          </p>
        </div>

        <div className="grid grid-cols-1 gap-4 md:grid-cols-2 xl:grid-cols-3">
          {RESEARCH_SECTIONS_CATALOG.map((sec) => (
            <Link
              key={sec.href}
              href={sec.href}
              className="group flex flex-col rounded-xl border border-border bg-surface p-5 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)] transition-colors hover:border-primary/50"
            >
              <div className="flex items-center justify-between gap-2">
                <span className="font-mono text-xs font-semibold text-primary">
                  {sec.number}
                </span>
                <EvidenceTypeBadge type={sec.evidenceType} />
              </div>
              <h3 className="mt-3 text-sm font-semibold tracking-tight text-forest">
                {sec.title}
              </h3>
              <p className="mt-1.5 flex-1 text-xs leading-relaxed text-foreground/75">
                {sec.description}
              </p>
              <div className="mt-3 flex items-center justify-between gap-2 border-t border-border/70 pt-2.5 text-[11px] font-medium text-foreground/65">
                <span>{sec.status}</span>
                {sec.requiresAuth && !session ? (
                  <span className="inline-flex items-center gap-1">
                    <Lock className="h-3 w-3" aria-hidden="true" />
                    Account
                  </span>
                ) : (
                  <ArrowRight className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
                )}
              </div>
            </Link>
          ))}
        </div>
      </section>

      {/* Portal Modules Grid */}
      <section aria-labelledby="modules-heading" className="space-y-4">
        <div className="flex flex-wrap items-end justify-between gap-2">
          <div>
            <h2
              id="modules-heading"
              className="text-lg font-semibold tracking-tight text-forest"
            >
              Supporting Surveillance &amp; Reference Tools
            </h2>
            <p className="mt-1 text-sm text-foreground/75">
              {session
                ? "Open any supporting observation table, trend view, source citation, or taxonomy directory."
                : "Detailed exploration tables, trend charts, directories, and citations require a free signed-in account."}
            </p>
          </div>
        </div>

        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-5">
          {PORTAL_MODULES.map((mod) => {
            const Icon = mod.icon;
            return (
              <Link
                key={mod.href}
                href={mod.href}
                className="group flex flex-col rounded-xl border border-border bg-surface p-5 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)] transition-colors hover:border-primary/50"
              >
                <div className="flex items-center justify-between gap-3">
                  <span
                    className="flex h-9 w-9 items-center justify-center rounded-lg border border-border bg-light-green/60 text-primary"
                    aria-hidden="true"
                  >
                    <Icon className="h-4.5 w-4.5" />
                  </span>
                  {session ? (
                    <ArrowRight
                      className="h-4 w-4 text-foreground/35 transition-transform group-hover:translate-x-0.5 group-hover:text-primary"
                      aria-hidden="true"
                    />
                  ) : (
                    <span className="inline-flex items-center gap-1 rounded-full border border-border bg-background px-2 py-0.5 text-[10px] font-medium text-foreground/65">
                      <Lock className="h-2.5 w-2.5" aria-hidden="true" />
                      Sign In
                    </span>
                  )}
                </div>
                <h3 className="mt-4 text-sm font-semibold tracking-tight text-forest">
                  {mod.title}
                </h3>
                <p className="mt-1.5 flex-1 text-xs leading-relaxed text-foreground/75">
                  {mod.description}
                </p>
              </Link>
            );
          })}
        </div>
      </section>

      {/* Methodology & Governance Strip */}
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
        <SectionCard
          title="Scientific Methodology"
          description="Weighted mathematics and strict data-quality rules."
          action={
            <Link
              href="/methodology"
              className="inline-flex items-center gap-1 text-xs font-semibold text-primary hover:text-forest"
            >
              Read Methodology
              <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
            </Link>
          }
        >
          <div className="flex items-start gap-3">
            <FileCheck2 className="mt-0.5 h-5 w-5 shrink-0 text-primary" aria-hidden="true" />
            <p className="text-sm leading-relaxed text-foreground/80">
              Percentages are pooled strictly inside each polarity using{" "}
              <code className="font-mono text-xs text-forest">
                Σ numerator / Σ ASTs × 100
              </code>
              . Small samples (<code className="font-mono text-xs">n &lt; 30</code>)
              and PDF-suppressed percentages are explicitly flagged; missing
              denominators remain <span className="font-mono font-semibold">—</span>.
            </p>
          </div>
        </SectionCard>

        <SectionCard
          title="About &amp; Data Governance"
          description="Zero fabricated values, zero patient-level data."
          action={
            <Link
              href="/about"
              className="inline-flex items-center gap-1 text-xs font-semibold text-primary hover:text-forest"
            >
              About Platform
              <ArrowRight className="h-3.5 w-3.5" aria-hidden="true" />
            </Link>
          }
        >
          <div className="flex items-start gap-3">
            <ShieldCheck className="mt-0.5 h-5 w-5 shrink-0 text-primary" aria-hidden="true" />
            <p className="text-sm leading-relaxed text-foreground/80">
              Only human-approved aggregate surveillance data is published via
              PostgreSQL Row Level Security. Discrepant, duplicate, zero-denominator,
              and patient-level records remain strictly excluded.
            </p>
          </div>
        </SectionCard>
      </div>
    </div>
  );
}
