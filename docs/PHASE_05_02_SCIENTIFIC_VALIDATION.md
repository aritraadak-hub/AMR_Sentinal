# AMR Sentinel — Phase 5.2 Report: Scientific Dashboard Validation & Refinement

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 5.2 — Scientific Dashboard Validation & Refinement *(Synthetic Demo Only)*  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **COMPLETE & VERIFIED — 6/6 Unit Tests, 8/8 Production Browser Checks, 0 Console Errors, 0 404s**

---

## Executive Summary

Audited and refined the Phase 5.1 scientific dashboard calculation layer, metric terminology, zero-denominator handling, chart state consistency, scientific captions, and methodology notes.

### Scientific & UX Issues Caught and Fixed
1. **Misleading zero-denominator `0%` bug:** `aggregateByKey()` previously returned `0` when `stats.tested === 0`. Extracted pure helpers into `src/lib/dashboard/aggregation.ts` returning `weightedPct: number | null` (`null` whenever `testedSum <= 0`, negative, non-finite, or `resistant > tested`). Charts and tables now render **`—`** (and SVG trend lines break cleanly across `null` gaps), never `0.0%`.
2. **Terminology conflation (`testedCount` vs. unique isolates):** Phase 5.1 labelled summed denominators as *"Tested Isolates"*. Updated all KPI cards, chart tooltips, captions, and table columns to explicitly distinguish:
   - **Demo Observations:** aggregate row count (`400`)
   - **ASTs Tested (Demo):** antibiotic susceptibility tests summed across drug–organism pairs (**not** deduplicated isolates)
   - **Unique Isolates:** explicitly renders **`—`** (`Unavailable — aggregate data is not deduplicated`)
   - **Weighted % R (Demo):** `sum(resistantCount) / sum(testedCount) * 100`
3. **Stale chart tooltips/readouts on filter changes:** `ResistanceTrendChart` now validates `activePoint` against the currently rendered `visibleSeries` on every render (zero `useEffect` state sync), clearing stale values instantaneously when filters or legend toggles change.
4. **Stale hidden legend state on filter/reset:** Lifted `hiddenSeriesIds` into `DashboardWorkspace`, cleared it on `Reset filters` and organism-filter changes, and added `resolveHiddenSeriesIds()` so a filtered single-organism view can never go blank due to previously hidden legend state.
5. **Single-year trend safety & scientific captions:** Verified `getX()` handles single-year ranges with finite coordinates (zero division-by-zero), and added a **Scientific Methodology & Metric Definitions** card on `/dashboard` documenting weighted pooling, AST vs. isolate semantics, zero-denominator handling, and polarity separation (`R` never derived as `100 − % S`).

### Strict Restrictions Honored
- Synthetic demonstration data only; zero live Supabase calls or modifications.
- All **`164`** live 2023 pilot observations remain `pending`, `publication_eligible = false`, and `is_published = false`.
- No SQL migrations created or executed (`0001`–`0005` untouched).
- No live authentication implemented.

---

## 1. Files Created & Modified

| File | Type | Purpose |
| --- | --- | --- |
| `src/lib/dashboard/aggregation.ts` | New (pure TS) | Pure weighted aggregation, zero-denominator `null` safety, `resolveHiddenSeriesIds()`, and `resetDashboardFilters()` helpers |
| `src/lib/dashboard/aggregation.test.mjs` | New (`node:test`) | 6 automated unit tests covering weighted pooling, empty datasets, zero denominators/invalid counts, combined filters, single-year trends, and reset/legend rules |
| `src/lib/mock/dashboard-demo.ts` | Updated | Re-exports pure helpers from `@/lib/dashboard/aggregation` (single source of truth) and computes row `resistancePct` via `calculateWeightedPercentage()` |
| `src/components/dashboard/ResistanceTrendChart.tsx` | Updated | Controlled legend state, derived stale-readout guard, `null`-gap SVG path segmentation, AST terminology, finite single-year X positioning |
| `src/components/dashboard/HorizontalBarChart.tsx` | Updated | `—` zero-denominator display (zero misleading bar fill), AST readout wording, accessible `aria-valuetext` |
| `src/components/dashboard/DashboardWorkspace.tsx` | Updated | Controlled `hiddenSeriesIds` reset logic, separated KPI cards (`Demo Observations`, `ASTs Tested`, `Weighted % R`, `Unique Isolates = —`), updated regional table headers, and added **Scientific Methodology & Metric Definitions** card |
| `package.json` | Updated | Added `"test:dashboard": "node --test src/lib/dashboard/aggregation.test.mjs"` |

---

## 2. Automated Verification Results

### A. Unit Tests (`npm run test:dashboard`)
| Test Case | Result |
| --- | :---: |
| True weighted percentage `sum(R)/sum(tested)*100` vs. unweighted mean (`10.7%` vs `45.0%`) | **PASS** |
| Empty dataset returns `null` `weightedPct` and empty aggregates | **PASS** |
| Zero denominators & invalid counts return `null` (valid `0/50` returns `0.0%`), `null` trend gap, bottom sort | **PASS** |
| Combined filter combinations including zero-match subsets | **PASS** |
| Single-year trends (`2024–2024`) | **PASS** |
| Filter reset & stale hidden legend resolution | **PASS** |
| **Summary** | **`6 / 6` PASS (`exit 0`, `341 ms`)** |

### B. Static & Production Build
| Check | Command | Exit Code | Result |
| --- | --- | ---: | --- |
| ESLint | `npm run lint` | `0` | **PASS** (0 errors, 0 warnings) |
| TypeScript | `npm run typecheck` | `0` | **PASS** (`next typegen && tsc --noEmit`) |
| Production Build | `npm run build` | `0` | **PASS** (`15/15` routes compiled via Turbopack) |

### C. Production Browser QA (`next start -p 3100` via Playwright Headless Chrome)
| Check | Result | Details |
| --- | :---: | --- |
| No horizontal overflow (`390px`, `768px`, `1280px`) | **3 / 3 PASS** | `390/390`, `768/768`, `1280/1280` |
| Metric separation & Methodology card | **PASS** | `Obs=400`, `Unique Isolates=—`, `ASTs (Demo)` header, Methodology visible |
| Stale readout cleared on filter change | **PASS** | Focused 2020 point → changed `From Year` to `2022` → readout reset |
| Legend reset on organism filter & Reset | **PASS** | `hidden=3` → single filter `1 path / 5 pts` → reset `4 paths` |
| Single-year trend (`2024–2024`) | **PASS** | `4` finite points rendered |
| `Loading`, `Empty`, `Error` + Retry states | **PASS** | All verified cleanly |
| **Total / Errors** | **PASS** | **`8 / 8` passed · `0` console errors · `0` page errors · `0` 404s** |

**Screenshots saved & inspected:** `docs/qa-screenshots/phase_5_2/` (`dashboard_5_2_390.png`, `dashboard_5_2_768.png`, `dashboard_5_2_1280.png`).

---

## 3. Ready Next Step

- **Dashboard foundation & scientific validation (Phases 5.1–5.2):** Complete and verified (`0` errors, `6/6` unit tests, `8/8` prod browser checks).
- **Database/Auth Track:** Ready for **M1 — drafting `supabase/migrations/20261230000006_auth_and_roles.sql` and `supabase/verification/verify_migration_0006.sql`** upon approval.

**Phase 5.2 Status:** **COMPLETE & VERIFIED.** Stopped after Phase 5.2 per instructions.
