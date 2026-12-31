# AMR Sentinel — Offline User Guide

**Platform:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Status:** Offline Development Phase Complete (`Gate G2` Pending; `164` Pilot Observations Unpublished)  
**Updated:** 2026-12-31

---

## 1. Purpose & Data Safety Notice

This guide explains how to run, explore, export, and test **AMR Sentinel** safely **offline** without touching the live Supabase database or executing pending SQL Migration `0006`.

- Every interactive surveillance screen currently runs on **clearly labelled synthetic demonstration data**.
- **Zero** real scientific findings, fabricated authors, fake journals, or fake DOIs exist anywhere in the demo UI.
- All **164** verified 2023 pilot observations remain staged, `pending`, `publication_eligible = false`, and `is_published = false` in Supabase (`0` rows exposed publicly).

---

## 2. Running Locally

```bash
npm install
npm run dev
```

Open `http://localhost:3000`. No `.env.local` or live Supabase connection is required for any offline screen.

For a production preview build:

```bash
npm run build
npm run start
```

---

## 3. Page-by-Page Guide

| Route | Purpose | Offline Features |
| --- | --- | --- |
| `/` | Overview | Platform summary, current Gate G2 status notice, links to all core modules. |
| `/dashboard` | Global Dashboard | Isolated `R`/`S`/`I`/`NS` mode selector, filters, weighted KPIs, organism/antibiotic bar charts, trend chart, regional summary, loading/empty/error preview states, CSV/JSON export & citations. |
| `/map` | Resistance Map | Geographic/organism/antibiotic/year filters, `R`/`S`/`I`/`NS` selector, 6-swatch colour legend (`No / Null data` neutral swatch), schematic demo tiles, and one-click **`Verified Data (Empty)`** toggle. |
| `/explorer` | Resistance Explorer | Live search, multi-column sorting (`null` always sorts last in both `asc` and `desc`), `Small n (< 30)` & `Null / zero N` toggles, pagination (`15`/`25`/`50`), removable filter chips, CSV/JSON export & citations. |
| `/trends` | Trend Analysis | Compare **`Organisms`** vs. **`Antibiotics`** over time with cross-dimension scope filter, legend toggles, broken missing-year gaps, year-by-year exact table, CSV/JSON export & citations. |
| `/datasets` | Dataset Library | Search & filter synthetic dataset fixtures (`Source Type`, `Scope`, `Validation Status`, `R/S/I/NS`), expandable provenance cards (`slug`, license, checksum, method, notes). |
| `/research` | Research Library | Search & filter synthetic reference template slots (`Category`, `Year` incl. unspecified `—`, `Document Type`) and copy honest `APA` / `BibTeX` / `Plain Text` template citations. |
| `/methodology` | Methodology | Explains weighted formula (`Σ n / Σ N × 100`), `R`/`S`/`I`/`NS` isolation (never `100 − % S`), `n < 30` warnings, `null`/zero handling, `obs_publication_gate`, and provenance fields. |
| `/about` | About | Research purpose, non-clinical disclaimer, accurate delivery roadmap, and tech stack. |
| `/review` | Review Workspace *(Preview)* | Presentation-only curation queue with mock rows, polarity badges, `ProvenanceDrawer` (`Escape` close, focus trap), and empty audit timeline. |
| `/account` | Account Profile *(Preview)* | Canonical 3-role taxonomy (`researcher`, `curator`, `admin` — mock `viewer` removed per `D8`), `100`/`160` length validation, and `"Discard edits"` button. |
| `/login` | Sign In *(Preview)* | Standalone login layout enforcing `>= 12`-char placeholder check (`HD-3`). Zero credentials transmitted. |

---

## 4. Scientific Rules Built Into the UI & Exports

- **Strict polarity isolation:** `R`, `S`, `I`, and `NS` never mix in a single denominator. Resistance is **never** derived as `100 − % S`.
- **Weighted percentages:** Always computed as `sum(numeratorCount) / sum(testedAstCount) * 100`, never an unweighted average of row percentages.
- **Honest missingness:** `NULL`, zero, negative, or non-finite denominators display as `—` (never `0.0%`), use the neutral `No / Null data` map swatch, and break trend lines cleanly across missing years.
- **Small-sample transparency:** Rows with valid denominator `n < 30` are preserved and explicitly flagged (`n<30` badge and `small_sample_flag` in exports).
- **Safe exports:** CSV exports follow RFC 4180 and neutralize spreadsheet formula injection (`=`, `+`, `-`, `@`, tab, CR). Citations never invent authors, journals, or DOIs.

---

## 5. Offline Verification Commands

```bash
npm run test:a11y       # Accessibility & heading-order regression tests (7 tests)
npm run test:map        # Map colour-scale & null-band tests (4 tests)
npm run test:library    # Dataset & Research Library filters/citations (4 tests)
npm run test:export     # CSV/JSON exports, formula safety & citations (6 tests)
npm run test:dashboard  # Adapter, aggregation, Explorer & Trends math (18 tests)
npm run test:auth       # RBAC roles, redirects & validation guards (10 tests)
npm run lint            # ESLint static checks
npm run typecheck       # Next.js typegen + TypeScript strict check
npm run build           # Full production build (15/15 routes)
```

Optional local data pipeline tests (read-only verification of raw PDF/CSV hashes & dry-run outputs):

```bash
npm run data:test-india
npm run data:test-043
npm run data:test-pilot-2023
npm run data:test-import-045
```

---

## 6. Pending Live Database Gates (When Ready Later)

Live authentication, role enforcement, and publishing remain paused at **Gate G2** (`docs/PHASE_04_M1_GATE_G2_HANDOFF.md`). As a solo developer, the safest path when ready is to test Migration `0006` and `verify_migration_0006.sql` on a **disposable second Supabase project** (zero pilot data) before ever touching your main project.
