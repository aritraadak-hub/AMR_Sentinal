import type { Metadata } from "next";
import Link from "next/link";
import { ArrowRight } from "lucide-react";
import { BrandMark } from "@/components/brand/BrandMark";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import { SITE_CONFIG } from "@/config/site";

export const metadata: Metadata = {
  title: "About",
  description:
    "Purpose, intended academic research use, technology foundation, and accurate development roadmap for AMR Sentinel.",
};

const INTENDED_USES = [
  "Academic research exploring antimicrobial resistance patterns across organisms, drugs, and settings.",
  "Transparent scientific visualization backed by traceable, validated aggregate datasets (synthetic demo data only during offline preview).",
  "Preparation of reproducible summary tables, exports, and honest citation snippets for research manuscripts.",
  "Educational demonstration of structured AMR surveillance architecture with strict R/S/I/NS polarity isolation.",
] as const;

const PHASE_ROADMAP = [
  {
    phase: "Phases 1–2",
    title: "Project Foundation, Design System & Application Shell",
    status: "Complete",
    classes: "border-primary/30 bg-light-green text-forest",
  },
  {
    phase: "Phase 3 & Step 2F",
    title: "Supabase Schema (0001–0005) & Live Staging (805 Verified Rows Unpublished)",
    status: "Complete (U1–U8 PASS)",
    classes: "border-primary/30 bg-light-green text-forest",
  },
  {
    phase: "Website & Exports (14 Routes)",
    title: "Read-Only RLS Loader, Surveillance Views, Reference Directories & CSV/JSON Exports",
    status: "Complete",
    classes: "border-primary/30 bg-light-green text-forest",
  },
  {
    phase: "Gates G2–G4",
    title: "Scientific Sign-Off, Migrations 0006–0007, Private Admin Setup & Publication",
    status: "Pending Gate G2",
    classes: "border-amber-300 bg-amber-50 text-amber-900",
  },
  {
    phase: "Deployment & Final QA",
    title: "Vercel Preview/Production Hardening, Admin MFA & Manual Screen-Reader Pass",
    status: "Planned",
    classes: "border-border bg-background text-foreground/75",
  },
] as const;

export default function AboutPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Information"
        badge={SITE_CONFIG.phase.statusBadge}
        title="About AMR Sentinel"
        description="Background, research purpose, current offline preview status, and delivery roadmap for the Antimicrobial Resistance Surveillance and Intelligence Platform."
      />

      <SectionCard>
        <div className="flex flex-col gap-5 sm:flex-row sm:items-start">
          <div className="flex h-14 w-14 shrink-0 items-center justify-center rounded-xl border border-border bg-background">
            <BrandMark size={38} />
          </div>
          <div className="space-y-3">
            <h2 className="text-lg font-semibold tracking-tight text-forest">
              {SITE_CONFIG.fullName}
            </h2>
            <p className="max-w-3xl text-sm leading-relaxed text-foreground/80">
              AMR Sentinel is a research-grade web platform built for academic
              antimicrobial resistance (AMR) surveillance, scientific
              visualization, and research paper preparation. Data-backed routes
              query Supabase read-only via RLS by default, showing honest empty
              states while all <strong>805 staged observations</strong> remain
              unpublished pending Gates G2–G4, with clearly labelled{" "}
              <strong>synthetic demo mode</strong> kept separate behind a manual
              toggle.
            </p>
            <div className="flex flex-wrap gap-3 pt-1">
              <Link
                href="/methodology"
                className="inline-flex items-center gap-1.5 text-sm font-medium text-primary hover:text-forest"
              >
                Explore Methodology
                <ArrowRight className="h-4 w-4" aria-hidden="true" />
              </Link>
              <Link
                href="/dashboard"
                className="inline-flex items-center gap-1.5 text-sm font-medium text-forest hover:text-primary"
              >
                Open Dashboard (Demo)
                <ArrowRight className="h-4 w-4" aria-hidden="true" />
              </Link>
            </div>
          </div>
        </div>
      </SectionCard>

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
        <SectionCard
          title="Intended Research Use"
          description="Scope of academic and analytical workflows this platform is designed to support."
        >
          <ul className="space-y-2.5 text-sm leading-relaxed text-foreground/80">
            {INTENDED_USES.map((item) => (
              <li key={item}>• {item}</li>
            ))}
          </ul>
          <p className="mt-4 rounded-lg border border-border bg-background p-3.5 text-xs leading-relaxed text-foreground/75">
            <strong>Notice:</strong> AMR Sentinel is intended strictly for
            academic research and surveillance exploration. It is not a clinical
            decision-support tool and must not be used for patient diagnosis or
            treatment selection.
          </p>
        </SectionCard>

        <SectionCard
          title="Development Roadmap"
          description="Current status separating completed offline work from pending human-gated database milestones."
        >
          <ol className="space-y-3">
            {PHASE_ROADMAP.map((item) => (
              <li
                key={item.phase}
                className="flex flex-col gap-1.5 rounded-lg border border-border bg-background/60 px-4 py-3 sm:flex-row sm:items-center sm:justify-between"
              >
                <div className="min-w-0">
                  <span className="text-xs font-semibold uppercase tracking-[0.06em] text-primary">
                    {item.phase}
                  </span>
                  <p className="text-sm font-medium text-forest">{item.title}</p>
                </div>
                <span
                  className={`inline-flex w-fit shrink-0 items-center rounded-full border px-2.5 py-0.5 text-xs font-medium whitespace-nowrap ${item.classes}`}
                >
                  {item.status}
                </span>
              </li>
            ))}
          </ol>
        </SectionCard>
      </div>

      <SectionCard
        title="Current Technology Foundation"
        description="Core stack powering the offline application, validation suites, and staged PostgreSQL schema."
      >
        <dl className="grid grid-cols-1 gap-4 text-sm sm:grid-cols-2 lg:grid-cols-4">
          <div className="rounded-lg border border-border bg-background/60 p-4">
            <dt className="text-xs font-semibold uppercase tracking-[0.06em] text-foreground/60">
              Framework
            </dt>
            <dd className="mt-1 font-medium text-forest">
              Next.js 16 (App Router)
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/60 p-4">
            <dt className="text-xs font-semibold uppercase tracking-[0.06em] text-foreground/60">
              Language
            </dt>
            <dd className="mt-1 font-medium text-forest">
              TypeScript (strict)
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/60 p-4">
            <dt className="text-xs font-semibold uppercase tracking-[0.06em] text-foreground/60">
              UI & Visualization
            </dt>
            <dd className="mt-1 font-medium text-forest">
              Tailwind CSS v4, Lucide & SVG
            </dd>
          </div>
          <div className="rounded-lg border border-border bg-background/60 p-4">
            <dt className="text-xs font-semibold uppercase tracking-[0.06em] text-foreground/60">
              Database (Staged)
            </dt>
            <dd className="mt-1 font-medium text-forest">
              Supabase PostgreSQL (0001–0005)
            </dd>
          </div>
        </dl>
      </SectionCard>
    </div>
  );
}
