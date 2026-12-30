# AMR Sentinel — Project Specification

**Full Name:** Antimicrobial Resistance Surveillance and Intelligence Platform  
**Version:** 0.3.0 (Phase 3 — Database Foundation)  
**Purpose:** Academic research, scientific visualization, and research paper preparation.

## 1. Vision & Scope

AMR Sentinel is a fresh, research-grade web platform built to support transparent, reproducible antimicrobial resistance (AMR) surveillance workflows. It is explicitly designed for academic rigor:

- **No fabricated scientific data:** Only validated, cited, or user-provided datasets will be ingested in future phases.
- **Reproducibility & provenance:** Every future dataset, transformation, and exported figure should preserve source metadata, timestamps, and methodology notes.
- **Phased delivery:** Each architectural layer is implemented and verified incrementally before proceeding to the next phase.

## 2. Approved Technology Stack

| Layer | Technology | Phase |
| --- | --- | --- |
| Application Framework | Next.js (App Router, `src/`) | Phase 1 |
| Language | TypeScript (strict mode) | Phase 1 |
| Styling & Design System | Tailwind CSS v4 with CSS custom properties | Phase 1–2 |
| UI Iconography | `lucide-react` | Phase 2 |
| Supabase Client | `@supabase/supabase-js` | Phase 3 |
| Code Quality | ESLint (`eslint-config-next` flat config) | Phase 1 |
| Version Control | Git / GitHub | Phase 1 (local Git init); remote push upon approval |
| Database | Supabase PostgreSQL (`supabase/migrations/`) | Phase 3 (schema & client foundation; remote setup pending) |
| Authentication | Supabase Auth | Future phase |
| Object Storage | Supabase Storage | Future phase |
| Scheduled Ingestion / Jobs | Supabase Cron | Future phase |
| Hosting & Deployment | Vercel | Future phase |

## 3. Global Design Tokens

| Token Name | CSS Variable | Tailwind Token | Hex |
| --- | --- | --- | --- |
| Background | `--amr-background` | `background` | `#F5FAF6` |
| Primary | `--amr-primary` | `primary` | `#15803D` |
| Forest Green | `--amr-forest` | `forest` | `#14532D` |
| Emerald | `--amr-emerald` | `emerald` | `#16A34A` |
| Light Green | `--amr-light-green` | `light-green` | `#DCFCE7` |
| White | `--amr-white` | `surface` | `#FFFFFF` |
| Text | `--amr-text` | `foreground` | `#17352A` |
| Border | `--amr-border` | `border` | `#D9E7DD` |

## 4. Implemented Architecture (Phases 1–2)

### Phase 1 — Project Foundation
- Next.js App Router structure under `src/app/` with `layout.tsx` and `globals.css`.
- Centralized site identity and token constants in `src/config/site.ts`.
- Strict TypeScript configuration (`strict: true`, `noUncheckedIndexedAccess: true`, `noImplicitOverride: true`, `noFallthroughCasesInSwitch: true`, `forceConsistentCasingInFileNames: true`, `allowJs: false`).
- Minimal ESLint flat configuration enforcing Next.js Core Web Vitals and TypeScript rules.
- Environment variable placeholder template (`.env.example`) without credentials.

### Phase 2 — UI/UX Design System & Application Shell
- Original minimal geometric SVG brand mark (`src/components/brand/BrandMark.tsx`).
- Centralized grouped navigation configuration (`src/config/navigation.ts`) driving desktop sidebar, mobile drawer, header title, and breadcrumb generation.
- Collapsible desktop sidebar (`AppSidebar`), accessible mobile slide-over drawer (`MobileNavigation`), sticky top header (`AppHeader`), and skip-to-content `AppShell`.
- Reusable scientific UI primitives under `src/components/ui/`: `Breadcrumbs`, `PageHeader`, `SectionCard`, `MetricCard`, `EmptyState`, `LoadingState`, `ErrorState`, `FilterBar`, and `DataTable`.
- Complete route foundations for `/`, `/dashboard`, `/map`, `/explorer`, `/trends`, `/datasets`, `/research`, `/methodology`, and `/about`, plus `loading.tsx`, `error.tsx`, and `not-found.tsx`.
- Documented design system reference in `docs/UI_DESIGN_SYSTEM.md`.
- No database tables, authentication flows, cron jobs, charting/mapping libraries, API integrations, or fabricated scientific data.

### Phase 3 — Database Foundation
- Version-controlled SQL migrations under `supabase/migrations/` for `regions`, `countries`, `organisms`, `antibiotics`, `data_sources`, `datasets`, and `resistance_observations`, plus the security-invoker view `published_resistance_observations`.
- Aggregate surveillance design only (no patient-level records), strict `NULL` preservation, automatic generated `resistance_percentage` derivation from counts with fallback to `reported_resistance_pct`, and `ON DELETE RESTRICT` integrity rules.
- Row Level Security (RLS) enabled on all 7 tables with explicit write revocation for `anon`/`authenticated` and public read-only access strictly limited to explicitly published records (and verified observations inside published datasets).
- Server-only typed Supabase integration in `src/lib/supabase/` (`database.types.ts`, `env.ts`, `server.ts`, `health.ts`) and read-only connectivity endpoint `GET /api/health/database`.
- Setup and schema guides in `docs/DATABASE_SCHEMA.md` and `docs/SUPABASE_SETUP.md`.
- Live Supabase project provisioning and migration execution remain manual steps pending user setup.

## 5. Planned Features & Future Phases

1. **Phase 2 — Core UI Shell & Design System**
   - Accessible layout shell, navigation, reusable scientific UI primitives, typography hierarchy, and empty-state patterns.
   - Strict adherence to the AMR Sentinel design tokens.
2. **Phase 3 — Data Architecture & Supabase Integration**
   - Supabase PostgreSQL schema design with Row-Level Security (RLS), provenance metadata tables, and migration scripts.
   - Supabase Storage buckets for raw/validated research files and export artifacts.
3. **Phase 4 — Authentication & Role Management**
   - Supabase Auth for researcher/admin access control with protected routes and server-verified sessions.
4. **Phase 5 — Data Ingestion & Surveillance Pipelines**
   - Validated dataset upload/import workflows with schema checks and audit logs.
   - Scheduled refresh jobs via Supabase Cron protected by `CRON_SECRET`.
5. **Phase 6 — Scientific Visualization & Analytics**
   - Evidence-based surveillance dashboards, interactive resistance trend views, pathogen-antibiotic matrix visualizations, and geographic mapping backed strictly by verified datasets.
6. **Phase 7 — Research Paper Preparation & Export**
   - Publication-grade figure exports (SVG/PNG/PDF), reproducible table exports (CSV/JSON), citation and methodology snippet generation.
7. **Phase 8 — Quality Assurance, Security Hardening & Deployment**
   - Automated testing, accessibility audit, security review, and Vercel deployment connected to GitHub.

## 6. Security & Governance Principles

- Secrets and service role keys must remain server-only and never be prefixed with `NEXT_PUBLIC_`.
- `.env.local` and sensitive artifacts are excluded from Git via `.gitignore`.
- No unauthorized pushes, deployments, or schema changes without explicit approval.
- All automated checks (`lint`, `typecheck`, `build`) must be executed and verified before claiming completion of any phase.
