# AMR Sentinel

**Antimicrobial Resistance Surveillance and Intelligence Platform**

AMR Sentinel is a research-grade web platform intended for academic antimicrobial resistance (AMR) surveillance, scientific visualization, and research paper preparation.

> **Status:** Phase 3 — Database Foundation implemented (Supabase PostgreSQL migrations, RLS policies, typed server client, and read-only health check). No live Supabase project, external AMR datasets, authentication, cron jobs, or dashboards are connected yet.

## Tech Stack

- **Framework:** Next.js `16.5.3` (App Router, `src/` directory)
- **Language:** TypeScript `5.9.3` (strict mode)
- **Styling:** Tailwind CSS v4 (`@tailwindcss/postcss`)
- **Icons:** `lucide-react`
- **Database Client:** `@supabase/supabase-js` (server-side typed client & health verification; migrations in `supabase/migrations/`)
- **Linting:** ESLint `9.39.5` (Next.js Core Web Vitals + TypeScript flat config)
- **Planned Infrastructure (Future Phases):**
  - Supabase (PostgreSQL, Auth, Storage, Supabase Cron)
  - Vercel (hosting)
  - GitHub (version control)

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

## Routes

| Group | Label | Path |
| --- | --- | --- |
| Overview | Overview | `/` |
| Surveillance | Global Dashboard | `/dashboard` |
| Surveillance | Resistance Map | `/map` |
| Surveillance | Resistance Explorer | `/explorer` |
| Surveillance | Trend Analysis | `/trends` |
| Research | Dataset Library | `/datasets` |
| Research | Research Library | `/research` |
| Information | Methodology | `/methodology` |
| Information | About | `/about` |

## Getting Started

### Prerequisites

- Node.js 20.x or newer (LTS recommended)
- npm 10.x or newer
- Git

### Installation

```bash
npm install
```

### Environment Configuration

Copy the placeholder template if you want a local environment file for future phases:

```bash
cp .env.example .env.local
```

On Windows PowerShell:

```powershell
Copy-Item .env.example .env.local
```

> Never commit `.env.local` or real credentials to Git. Phases 1–2 run without any required secret values.

### Development

```bash
npm run dev
```

Open [http://localhost:3000](http://localhost:3000) in your browser.

### Quality Checks & Production Build

```bash
npm run lint        # Run ESLint across the repository
npm run typecheck   # Generate Next.js route types and run tsc --noEmit
npm run build       # Build the production bundle
npm run start       # Serve the production build locally
```

## Documentation

- [Project Specification](docs/PROJECT_SPEC.md)
- [Build Status](docs/BUILD_STATUS.md)
- [Database Schema](docs/DATABASE_SCHEMA.md)
- [Supabase Setup Guide](docs/SUPABASE_SETUP.md)
- [UI Design System](docs/UI_DESIGN_SYSTEM.md)
- [Phase 1 Report](docs/PHASE_01_REPORT.md)
- [Phase 2 Report](docs/PHASE_02_REPORT.md)
- [Phase 3 Report](docs/PHASE_03_REPORT.md)
