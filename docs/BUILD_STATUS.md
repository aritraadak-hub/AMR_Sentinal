# AMR Sentinel — Build Status

Last updated: 2026-12-31  
Current Phase: **Step 2F Controlled Staging Runbook Prepared — STOPPED at Manual Approval Checkpoint (Zero Live Writes; Gate G2 Pending)**

## Phase Overview

| Phase | Name | Status |
| --- | --- | --- |
| Phase 1 | Project Foundation | Complete ([report](PHASE_01_REPORT.md)) |
| Phase 2 | Core UI Shell & Design System | Complete ([report](PHASE_02_REPORT.md)) |
| Phase 3 | Database Foundation (Supabase PostgreSQL) | Complete ([report](PHASE_03_REPORT.md); migration 0004 manually executed in Supabase) |
| Phase 04.2 | Data Cleaning & Standardization | Complete ([report](PHASE_04_02_REPORT.md)) |
| Phase 04.3 | Scientific Data Validation | Complete ([report](PHASE_04_03_REPORT.md)) |
| Phase 04.4 | Database Schema Enhancement & 2023 Pilot Re-Extraction | Complete ([report](PHASE_04_04_REPORT.md)) |
| Phase 04.5 | Database Preparation & Staged Pilot Import | Complete ([report](PHASE_04_05_REPORT.md)) |
| Phase 04.6 | Live Supabase Preflight & Pilot Verification Prep | Complete ([report](PHASE_04_06_REPORT.md)) |
| Phase 04.7 | Controlled Migration `0005` | Manually applied & confirmed live read-only (`organisms`/`resistance_observations` v2 cols + both views `HTTP 200`) |
| Phase 04.8 | Pilot Data Import Preparation | Complete ([report](PHASE_04_08_REPORT.md)) |
| Phase 04.9 | Pilot Import SQL Fix (`42702` ambiguous `is_published`) | Complete ([report](PHASE_04_09_REPORT.md)) |
| Phase 04.10 | Pilot Import Closure & Phase 4 Plan | Complete ([report](PHASE_04_10_REPORT.md); **`164`** rows live & verified unpublished: `160` S + `4` I, `0` leaks/dups/outliers, `5/5` constraints `ACTIVE_VALIDATED`) |
| Phase 4.1 | Authentication UI Planning | Complete — planning only ([report](PHASE_04_01_REPORT.md)) |
| Phase 4.2 (Auth UI) | Authentication & Curation UI Foundation | Complete — presentation-only mock preview ([report](PHASE_04_02_AUTH_UI_REPORT.md)) |
| Phase 4.3 (UI QA) | Authentication & Curation UI Visual QA | Complete — code audit + 7 a11y/layout fixes ([report](PHASE_04_03_UI_QA_REPORT.md)) |
| Phase 4.4 (Auth Arch) | Live Auth Infrastructure & RBAC Planning | Complete — planning only ([report](PHASE_04_04_AUTH_ARCHITECTURE_REPORT.md)) |
| Phase 4.5 (Auth Schema) | Authentication Schema Documentation | Complete — documentation only ([report](PHASE_04_05_AUTH_SCHEMA_REVIEW.md)) |
| Phase 4.6 (Sign-Off) | Authentication Decision Sign-Off (D1–D8) | Complete — all 8 decisions approved ([report](PHASE_04_06_DECISION_SIGNOFF.md)) |
| Phase 4.7 (Readiness) | Implementation Readiness Review | Complete — D1–D8 consistent; 5 safeguards & M1–M6 checklist ready ([report](PHASE_04_07_READINESS_REVIEW.md)) |
| Phase 4.8 (QA Closure) | UI Visual QA Closure | Complete — 2 final polish fixes ([report](PHASE_04_08_UI_QA_CLOSURE.md)) |
| Phase 4.9 (Manual QA) | Manual UI QA Preparation | Complete — checklist superseded by Phase 4.11/4.12 Playwright runs ([report](PHASE_04_09_MANUAL_UI_QA.md)) |
| Phase 4.10 (Local UI) | Local UI Verification | Complete — lint/typecheck/build passed ([report](PHASE_04_10_LOCAL_UI_VERIFICATION.md)) |
| Phase 4.11 (Browser QA) | Playwright Headless Chrome QA | Complete — `44/44` checks passed, 2 visual bugs fixed ([report](PHASE_04_11_BROWSER_QA_REPORT.md)) |
| Phase 4.12 (UI Polish) | Final UI Polish (`icon.svg` + Prod Preview) | Complete — `45/45` prod checks passed, `0` console errors, `0` 404s ([report](PHASE_04_12_FINAL_UI_POLISH.md)) |
| Phase 5.1 (Dashboard) | Scientific Dashboard Foundation | Complete — synthetic demo only, `26/26` prod checks passed ([report](PHASE_05_01_DASHBOARD_FOUNDATION.md)) |
| Phase 5.2 (Validation) | Scientific Dashboard Validation & Refinement | Complete — weighted math, AST vs isolates, null zero-denom, stale readout & legend fixes ([report](PHASE_05_02_SCIENTIFIC_VALIDATION.md)) |
| Phase 5.3 (Readiness) | Scientific Data Integration Readiness | Complete — DB-to-dashboard adapter, missing-year gap fix, pilot field matrix ([report](PHASE_05_03_DATA_INTEGRATION_READINESS.md)) |
| Phase 5.4 (Modes) | Scientific Measurement Mode Selector (R/S/I/NS) | Complete — strict isolation, empty NS mode, small-`n` & gap badges ([report](PHASE_05_04_MEASUREMENT_MODES.md)) |
| Phase 5.5 (Filters) | Dashboard Filters & Visualization Refinement | Complete — mode-scoped option counts, active removable chips, mode-preserving reset ([report](PHASE_05_05_DASHBOARD_FILTERS.md)) |
| Phase 5.6 (Closure) | Scientific Dashboard QA & Closure | **CLOSED** — `13/13` tests, `17/17` prod checks, `0` defects, `0` console errors ([report](PHASE_05_06_DASHBOARD_CLOSURE.md)) |
| Phase 4 M1 (Readiness) | Authentication Readiness Review | Complete — documentation only; 7 roadmap/code drifts flagged ([report](PHASE_04_M1_READINESS_REVIEW.md)) |
| Phase 4 M1 (Gate G1) | Gate G1 Approval Documentation & Sign-Off | **Approved (Draft Only)** — `HD-1`–`HD-5` explicitly recorded 2026-12-31 ([report](PHASE_04_M1_GATE_G1_REVIEW.md)) |
| Phase 4 M1 (Gate G2) | Gate G2 Checklist, SQL Drafts (`2e8fca6`) & Reviewer Handoff | Static checks passed — stopped at Gate G2 for qualified human review; **NOT executed live** ([checklist](PHASE_04_M1_GATE_G2_CHECKLIST.md), [handoff](PHASE_04_M1_GATE_G2_HANDOFF.md)) |
| Phase 4 M1 (Gate G3) | Gate G3 Readiness Package (Private Admin Bootstrap & M3–M5 Entry) | Ready — blocked on Gate G2 human approval, execution & `V1`–`V13` closure ([readiness](PHASE_04_M1_GATE_G3_READINESS.md)) |
| Phase 4 (Live Auth) | Migration `0006` Draft, `D8`/`HD-3` UI Fixes, RBAC Lib & Prod QA | **Offline work complete** (`45/45` unit/data tests, `26/26` prod browser QA, lint/typecheck/build green); **live SQL/auth blocked on Gates `G2`–`G4`** ([status](PHASE_04_STATUS_REPORT.md)) |
| Offline UI Phase | Explorer & Trends (`b696a08`), Exports (`991164a`), Datasets & Research (`defbe2a`), Map & Methodology (`9cef694`), Overview/About Polish (`9ceb19f`) & User Guide | **COMPLETE** — all 12 routes + offline user guide ([guide](OFFLINE_USER_GUIDE.md)); synthetic demo data only |
| Accessibility Readiness | Automated A11y Audit (`0` issues across 12 routes), `/datasets` & `/research` Heading Fixes, Static Regression Tests & Manual NVDA/VoiceOver Checklist | **Automated checks complete**; **manual NVDA/VoiceOver pending** ([checklist](MANUAL_SCREEN_READER_CHECKLIST.md)) |
| Release Preparation | README Refresh, Solo Deployment & Approval Gates Guide | **COMPLETE** ([deployment & gates guide](DEPLOYMENT_AND_GATES_GUIDE.md)); live Supabase untouched |
| Real-Data Planning | Original Dataset Inventory (`69` files) & Real-Data Integration Plan | **PLAN READY** ([plan](REAL_DATA_INTEGRATION_PLAN.md)); only `164` pilot rows staged/unpublished |
| Real-Data Step 1 | Offline Audit of 7 Remaining Raw CSVs (`4,431` rows) & JSON Metadata | **COMPLETE** — `643` ready (`537` RC S, `92` NARS-Net R, `14` national S), `2,629` verify, `1,159` quarantined ([report](STEP_01_RAW_CSV_AUDIT_REPORT.md)) |
| Real-Data Step 2A | NARS-Net `% R` PDF Cross-Check & Offline Staging (`92` candidates) | **COMPLETE** — `92/92` PDF cell matches; **`90` validated** + **`2` quarantined** (2019 Table 6 Nitrofurantoin source discrepancy); `0` live writes ([report](STEP_02A_NARSNET_VERIFICATION_REPORT.md)) |
| Real-Data Step 2A-SQL | NCBI/WHO Reference Verification & Staged Import SQL (`90` `% R` rows) | **COMPLETE (OFFLINE)** — `2` NCBI taxon IDs + `10` WHO ATC/AWaRe verified; `narsnet_step2a_staged_import.sql` generated (`36/24/30`, `2` excluded, `ro.`-safe); `0` live writes ([report](STEP_02A_SQL_STAGING_REPORT.md)) |
| Real-Data Step 2B | Read-Only `published_surveillance_observations` Loader & 4-Route Integration | **COMPLETE** — RLS anon loader wired to `/dashboard`, `/explorer`, `/trends`, `/map`; honest empty default + Synthetic Demo toggle; `6/6` loader tests, `42/42` Playwright QA, lint/typecheck/build green; `0` live writes ([report](STEP_02B_LIVE_DATA_LOADER_REPORT.md)) |
| Real-Data Step 2C | Additional 2023 ICMR-AMRSN `% S` Verification (`amr_rc_trends` + `amr_trends`) | **COMPLETE (OFFLINE)** — `612/612` exact PDF matches (`Tables 3.10, 3.11, 7.3, 7.9`); **`551` validated** (`537` RC + `14` MRSA) + **`61` quarantined** (incl. `3` PDF printing errors); `mrsa` subset + `4` WHO antibiotics verified; 2022/2024 PDFs logged missing; draft SQL generated; `0` live writes ([report](STEP_02C_DATA_VERIFICATION_REPORT.md)) |
| Real-Data Step 2D | Reconciliation Audit, Hardened Import SQL Draft & Read-Only Verify SQL | **COMPLETE (OFFLINE)** — `551 + 61 = 612` reconciled (Venn: `32`/`14`/`12`/`3`), `0` collisions across **`805`-row** pool (`90` R + `711` S + `4` I); `step2d_icmr_2023_import_draft.sql` + `D1`–`D7` verify SQL ready; `0` live writes ([report](STEP_02D_RECONCILIATION_AND_IMPORT_PROCEDURE.md)) |
| Real-Data Step 2E | Pre-Import Readiness Review (Schema Audit + `D1`–`D7` Review) | **READY FOR MANUAL STAGING (UNPUBLISHED)** — `8,938/8,938` schema checks PASS, `0/61` quarantined refs in SQL, `551/551` refs unique, `D4` upgraded to match `uidx_resistance_observations_v2_natural_key`; `0` live writes ([report](STEP_02E_PRE_IMPORT_READINESS_REVIEW.md)) |
| Real-Data Step 2F | Controlled Staging Preparation (`P1`–`P5` Preflight + Runbook + Checkpoint) | **STOPPED AT MANUAL APPROVAL CHECKPOINT** — `pre_step2f_preflight.sql` (`SELECT`-only) + checksummed execution sequence + rollback plan ready; `0` live writes ([runbook](STEP_02F_CONTROLLED_STAGING_RUNBOOK.md)) |
| Phase 5 | Data Ingestion & Supabase Cron | Not started |
| Phase 6 | Scientific Visualization & Dashboards | Not started |
| Phase 7 | Research Paper Preparation & Exports | Not started |
| Phase 8 | QA, Security Hardening & Vercel Deployment | Not started |

## Phase 1–2 Summary

- **Phase 1:** Next.js `16.5.3` App Router, TypeScript strict mode, Tailwind CSS v4, ESLint 9, design tokens, `.env.example`, `.gitignore`, local Git init (`main`).
- **Phase 2:** `lucide-react`, original `BrandMark` SVG, collapsible desktop sidebar, accessible mobile drawer, header/breadcrumbs, 9 route foundations, reusable UI primitives, `docs/UI_DESIGN_SYSTEM.md`. (Note: interactive Chrome QA remains unexecuted because remote debugging is disabled in this environment.)

## Phase 3 Checklist

- [x] Check local database tooling (`supabase`, `psql`, `docker`, `pg_isready` not installed; no `.env.local`)
- [x] Install minimal Supabase dependency (`@supabase/supabase-js`)
- [x] Create version-controlled SQL migrations under `supabase/migrations/`:
  - [x] `20261230000001_initial_amr_schema.sql` (7 core tables, constraints, generated `resistance_percentage`, `updated_at` trigger)
  - [x] `20261230000002_indexes_and_constraints.sql` (unique natural key index, FK/filter/partial/GIN indexes)
  - [x] `20261230000003_rls_and_security.sql` (RLS enabled, write revokes, public read-only policies, `security_invoker` view)
- [x] Create server-side Supabase integration under `src/lib/supabase/`:
  - [x] `database.types.ts`
  - [x] `env.ts`
  - [x] `server.ts`
  - [x] `health.ts`
- [x] Create read-only database health route (`src/app/api/health/database/route.ts`)
- [x] Update `.env.example` (placeholders only), `docs/DATABASE_SCHEMA.md`, `docs/SUPABASE_SETUP.md`, `docs/PROJECT_SPEC.md`, and `README.md`
- [x] Run `npm run lint`, `npm run typecheck`, and `npm run build` (all exited with code `0`; 0 errors, 0 warnings)
- [x] Verify `/api/health/database` unconfigured response locally (`HTTP 503`, `status: "not_configured"`, `Cache-Control: no-store, max-age=0`) and verify `/` and `/dashboard` return `HTTP 200`
- [ ] Live migration execution against Supabase PostgreSQL (pending user-provisioned Supabase project; no local `supabase`/`psql`/`docker` available)
- [x] Generate `docs/PHASE_03_REPORT.md`

## Explicit Exclusions in Phase 3

- No fabricated scientific data or seed datasets inserted
- No external AMR dataset ingestion
- No UI redesign or dashboard data binding
- No authentication, role tables, or public admin interface
- No Supabase Cron jobs
- No production deployment or GitHub push

## Remaining Manual Steps Before Phase 4

1. Provision a Supabase project and configure `.env.local` following `docs/SUPABASE_SETUP.md`.
2. Apply all 3 SQL migrations in order and verify via Security Advisor and `GET /api/health/database`.
3. Test RLS enforcement with real `anon` and unpublished draft rows in a development Supabase project.
4. Review `docs/PHASE_03_REPORT.md` and approve proceeding to Phase 4.
