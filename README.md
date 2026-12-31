# AMR Sentinel

**Antimicrobial Resistance Surveillance and Intelligence Platform**

AMR Sentinel is a research-grade web platform built for academic antimicrobial resistance (AMR) surveillance, scientific visualization, and research paper preparation.

> **Status:** **Offline Platform & Accessibility Readiness Complete** (`71/71` automated unit/data tests, `0` automated a11y issues across 12 routes, `42/42` responsive checks green).  
> Supabase migrations **`0001`–`0005`** are live with **`164` staged 2023 pilot observations** kept strictly **unpublished** (`0` rows exposed in public views). Migration **`0006`** (auth, roles, audit RPCs) is drafted and remains **pending at Gate G2**. All interactive surveillance views currently run offline on **clearly labelled synthetic demonstration data**.

## Key Features Implemented (Offline)

- **Multi-mode scientific surveillance (`R`, `S`, `I`, `NS` strictly isolated):** Never mixes measurement types or calculates resistance as `100 − % S`.
- **Weighted aggregation & missing-data integrity:** Computes `sum(numerator) / sum(tested) × 100`, flags small samples (`n < 30`), renders missing/zero denominators as `—` (never `0.0%`), and breaks trend lines cleanly across missing years.
- **Research exports & honest citations:** RFC 4180 formula-safe CSV/JSON downloads plus `APA`, `BibTeX`, and `Plain Text` citation copy built strictly from available metadata (zero fabricated authors, journals, or DOIs).
- **Accessible, responsive UI:** Keyboard skip-link, `:focus-visible` rings, `prefers-reduced-motion` support, sequential headings across all 12 routes, and zero horizontal overflow at `390px`, `768px`, and `1280px`.

## Tech Stack

- **Framework:** Next.js `16.5.3` (App Router, `src/` directory)
- **Language:** TypeScript `5.9` (strict mode)
- **Styling & Icons:** Tailwind CSS v4 (`@tailwindcss/postcss`), `lucide-react`, zero-dependency responsive SVG charts
- **Database Client:** `@supabase/supabase-js` (server-side typed client & read-only health check; migrations in `supabase/migrations/`)
- **Linting & Tests:** ESLint `9` flat config + Node built-in `node --test`

## Design Tokens

| Token | Value | Role |
| --- | --- | --- |
| Background | `#F5FAF6` | Primary page canvas |
| Primary | `#15803D` | Primary actions and scientific accents |
| Forest Green | `#14532D` | High-contrast headings and emphasis |
| Emerald | `#16A34A` | Active states and status indicators |
| Light Green | `#DCFCE7` | Subtle highlight and badge surfaces |
| White | `#FFFFFF` | Card and elevated surface background |
| Text | `#17352A` | Primary body copy |
| Border | `#D9E7DD` | Structural dividers and card borders |

## Routes (`12` Public / Preview Pages)

| Group | Label | Path | Mode |
| --- | --- | --- | --- |
| Overview | Overview | `/` | Status & navigation hub |
| Surveillance | Global Dashboard | `/dashboard` | Synthetic demo + exports |
| Surveillance | Resistance Map | `/map` | Synthetic demo + legend + empty state |
| Surveillance | Resistance Explorer | `/explorer` | Search, sort, paginate + exports |
| Surveillance | Trend Analysis | `/trends` | Organism vs. antibiotic + exports |
| Research | Dataset Library | `/datasets` | Synthetic catalog + provenance |
| Research | Research Library | `/research` | Template slots + citation copy |
| Information | Methodology | `/methodology` | Implemented scientific rules |
| Information | About | `/about` | Purpose, disclaimer & roadmap |
| Curation | Review Workspace | `/review` | Mock UI preview (no live mutations) |
| Account | Account Profile | `/account` | Mock 3-role preview (`D8`) |
| Account | Sign In | `/login` | Mock standalone form (`HD-3` `>= 12` chars) |

## Getting Started

```bash
npm install
npm run dev
```

Open `http://localhost:3000`. No `.env.local` or live Supabase connection is required for offline pages.

To configure environment variables for future live integration, copy `.env.example` to `.env.local` and never commit secrets:

```powershell
Copy-Item .env.example .env.local
```

## Verification Commands

```bash
# Automated offline unit tests (49 tests)
npm run test:a11y        # Accessibility & release-readiness checks (7)
npm run test:map         # Map colour scale & null-band checks (4)
npm run test:library     # Dataset/Research Library filters & citations (4)
npm run test:export      # CSV/JSON exports, formula safety & citations (6)
npm run test:dashboard   # Adapter, aggregation, Explorer & Trends math (18)
npm run test:auth        # RBAC roles, redirects & validation guards (10)

# Offline scientific data pipeline tests (22 tests)
npm run data:test-india
npm run data:test-043
npm run data:test-pilot-2023
npm run data:test-import-045

# Quality & production build
npm run lint
npm run typecheck
npm run build
```

## Key Documentation

- [Offline User Guide](docs/OFFLINE_USER_GUIDE.md)
- [Deployment & Approval Gates Guide](docs/DEPLOYMENT_AND_GATES_GUIDE.md)
- [Manual Screen-Reader Checklist (NVDA / VoiceOver)](docs/MANUAL_SCREEN_READER_CHECKLIST.md)
- [Build Status](docs/BUILD_STATUS.md)
- [Project Specification](docs/PROJECT_SPEC.md)
- [Database Schema](docs/DATABASE_SCHEMA.md)
- [Supabase Setup Guide](docs/SUPABASE_SETUP.md)
- [UI Design System](docs/UI_DESIGN_SYSTEM.md)
- [Gate G2 Reviewer Handoff](docs/PHASE_04_M1_GATE_G2_HANDOFF.md)
