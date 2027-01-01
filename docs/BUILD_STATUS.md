# AMR Sentinel — Consolidated Implementation & Build Status

**Last updated:** 2027-01-01  
**Current State:** **Research-Oriented Architecture & Scientific Readiness Audit COMPLETE — Verified Live Observations (`805` rows: `90` R + `711` S + `4` I) Kept Strictly Separate from Unexecuted Experiments (`Not yet evaluated`)**

> This document is the single consolidated status tracker for AMR Sentinel. No unverified completion percentages, synthetic metrics, or model results are claimed. See [SCIENTIFIC_READINESS_AUDIT.md](SCIENTIFIC_READINESS_AUDIT.md) for the full repository audit and scientific fitness assessment.

---

## 1. Overall Implementation Summary

| Track | Status | Details |
| --- | :---: | --- |
| **Phase 1–2: Foundation & Design System** | **COMPLETE** | Next.js `16.5.3` App Router, TypeScript strict, Tailwind CSS v4, green/white design tokens, `BrandMark`, collapsible sidebar, mobile drawer, reusable UI primitives. |
| **Phase 3: Database Foundation (`0001`–`0004`)** | **LIVE** | 7 core tables, constraints, generated columns, RLS enabled, public read-only policies, `security_invoker` views. |
| **Phase 04.4–04.10: Schema `0005` & 2023 Pilot** | **LIVE (UNPUBLISHED)** | Migration `0005` live & verified; **`164` 2023 pilot observations** staged live (`160` S + `4` I, `0` R, `0` published). |
| **Phase 5.1–5.6: Scientific Dashboard Engine** | **COMPLETE** | Strictly isolated `R`/`S`/`I`/`NS` modes, weighted `sum(n)/sum(N)*100`, null zero-denom handling, missing-year line gaps, small-`n` (`< 30`) badges, DB-to-dashboard adapter. |
| **Offline Website (All 14 Routes)** | **COMPLETE** | `/`, `/dashboard`, `/map`, `/explorer`, `/trends`, `/datasets`, `/research`, **`/organisms`**, **`/antibiotics`**, `/methodology`, `/about`, `/login`, `/account`, `/review` + CSV/JSON exports & honest APA/BibTeX/plain citations + automated a11y (`0` issues) + `next.config.ts` security headers. |
| **Real-Data Step 1: 7 Raw CSV Audit** | **COMPLETE** | `4,431` rows audited (`643` ready, `2,629` verify, `1,159` quarantined); 4 patient-level `.dta` files strictly excluded ([report](STEP_01_RAW_CSV_AUDIT_REPORT.md)). |
| **Real-Data Step 2A + 2A-SQL: NARS-Net `% R`** | **LIVE (UNPUBLISHED)** | Executed & verified live (`A1`–`A6` ALL PASS, `2026-12-31`): **`90` `% R` rows** (`2019:36, 2020:24, 2021:30`), `0` published/eligible/non-pending, `0` 2019 Nitrofurantoin leaks; pilot `164` unchanged; both public views `0` ([verify](STEP_02A_NARSNET_VERIFICATION_REPORT.md), [sql](STEP_02A_SQL_STAGING_REPORT.md)). |
| **Real-Data Step 2B: Live Read-Only Loader** | **COMPLETE** | Anon-key RLS loader (`published-loader.ts`) wired into `/dashboard`, `/explorer`, `/trends`, `/map`, `/datasets` (dynamic `Published (Live)` count + disclaimer), **`/organisms`**, and **`/antibiotics`**; honest empty default (`—` disabled year dropdowns when `0` rows) + `Synthetic Demo` toggle ([report](STEP_02B_LIVE_DATA_LOADER_REPORT.md)). |
| **Real-Data Step 2C–2F: ICMR-AMRSN 2023 `% S`** | **LIVE (UNPUBLISHED)** | Executed & verified live (**`U1`–`U8` ALL PASS, `2026-12-31`**): **`551` `% S` rows** (`T3.10=173, T3.11=172, T7.3=192, T7.9 MRSA=14`), `0` published/eligible/non-pending, `0` leaks, `0` duplicates; combined live unpublished total **`805` rows** ([2C](STEP_02C_DATA_VERIFICATION_REPORT.md), [2D](STEP_02D_RECONCILIATION_AND_IMPORT_PROCEDURE.md), [2E](STEP_02E_PRE_IMPORT_READINESS_REVIEW.md), [2F](STEP_02F_CONTROLLED_STAGING_RUNBOOK.md)). |
| **Auth/RBAC & D1 Publishing Migrations (`0006`–`0008`)** | **LIVE & VERIFIED (`G2–G4 CLOSED`)** | `0006` (`V1`–`V13` PASS), `0007` (`R1`–`R5` PASS), and `0008` (`EXECUTE...INTO STRICT` fix) all applied and verified live. Live anon RLS confirmed **`805` published observations** (`90` R, `711` S, `4` I), **`90`** in `published_resistance_observations`, **`4`** datasets, **`1`** country, **`2`** sources, **`7`** organisms, **`35`** antibiotics. |
| **Real-Data-Only Portal Redesign & Supabase SSR Auth** | **COMPLETE (`72/72` QA PASS)** | Removed all demo toggles/datasets from user-facing pages; redesigned `/` with live `805`-row Supabase RLS summary (`90` R / `711` S / `4` I, `4` datasets, `2` sources, `7` organisms, `35` antibiotics); added `@supabase/ssr` + Next.js 16 `src/proxy.ts` gating; built real `/login`, `/signup` (Viewer/Researcher; never grants admin), `/admin-login`, `/auth/callback`, live `/account` profile save + sign-out, and staff-only live `/review` console. |
| **Nine-Section Research Architecture & Scientific Readiness** | **COMPLETE (HONEST EMPTY STATES)** | Added `/arg-analysis` (verbatim 26 `PRJEB107017` contig-level BioSample accessions; ARG profiling pending), `/model-evaluation` (`Not yet evaluated`), `/uncertainty` (live observational `n<30`/suppressed `%` vs. uncomputed calibration), `/sampling` (`Not yet evaluated`; documents unlinked `hospital_locations.csv`), and `/reports` (`AMR-RPT-DATA-2027-01` baseline manifest JSON download + 4 pending slots); upgraded `/methodology` with variable audit, bias analysis, prespecified metrics, and reproducibility checklist; added [SCIENTIFIC_READINESS_AUDIT.md](SCIENTIFIC_READINESS_AUDIT.md). |
| **Remaining Live & Scientific Work** | **PENDING** | 1) Vercel deployment with `NEXT_PUBLIC_*` env vars. 2) Authenticated browser click-through & manual NVDA/VoiceOver QA. 3) Optional Supabase Dashboard toggle if public self-signup (`HD-3`) is desired. 4) Missing 2022/2024 ICMR-AMRSN PDFs (`1,619` rows). 5) Real ARG profiling (FASTA + AMRFinderPlus/CARD), environmental covariates, spatial site linkage, and reproducible modeling/uncertainty/sampling runs. |

---

## 2. Real Dataset Pool Inventory (`805` Conflict-Free Verified Observations)

| Batch | Location | Resistant (`R`) | Susceptible (`S`) | Intermediate (`I`) | Non-susceptible (`NS`) | Total | Published |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Pilot 2023 (`Tables 3.7, 4.1, 5.1, 5.2`) | Live Supabase | `0` | `160` | `4` | `0` | **`164`** | **`0`** |
| NARS-Net Step 2A (`2019–2021`) | **Live Supabase (`A1`–`A6` PASS)** | `90` | `0` | `0` | `0` | **`90`** | **`0`** |
| ICMR-AMRSN 2023 Step 2D (`Tables 3.10, 3.11, 7.3, 7.9`) | **Live Supabase (`U1`–`U8` PASS)** | `0` | `551` | `0` | `0` | **`551`** | **`0`** |
| **Total Verified Pool** | **`0` key collisions** | **`90`** | **`711`** | **`4`** | **`0`** | **`805`** | **`0`** |

*Data-quality notes verified from CSVs:* **`33` small-sample (`n < 30`) rows** (`31` pilot + `2` Step 2C), `0` zero-denominator rows, and **`26` blank/suppressed `reported_percentage` rows** (all in pilot 2023). Live anon-key RLS check (`2026-12-31`) returned HTTP `200` with `*/0` across all 5 public endpoints (`published_surveillance_observations`, `published_resistance_observations`, `datasets`, `organisms`, `antibiotics`); unpublished rows cannot be inspected via anon key.

**Quarantined / Excluded (Kept Outside Import):**
- Pilot 2023: `18` quarantined rows.
- Step 2A NARS-Net: `2` quarantined rows (`2019 Table 6` Nitrofurantoin internal source discrepancy).
- Step 2C/2D ICMR-AMRSN 2023: `61` quarantined rows (`32` suppressed `%` only, `14` zero-denom only, `12` both, `3` PDF printing errors).
- `amr_india_master_2017_2024.csv` (`9,289` rows): quarantined pending PDF re-extraction.
- `amr_data_real.csv` (`157`) & `consolidated_amr_its_data.csv` (`120`): quarantined (missing year/N/source/conflicts).
- `4` patient-level `.dta` files: strictly excluded from aggregate public tables.
- Missing source PDFs blocking `1,619` rows (`AMRSN_Annual_Report_2022.pdf`, `1763981012_icmramrsnannualreport2024.pdf`): documented with expected SHA-256 & official ICMR URLs in [STEP_02C_DATA_VERIFICATION_REPORT.md](STEP_02C_DATA_VERIFICATION_REPORT.md).

---

## 3. Consolidated Manual Action Checklist (In Exact Order)

1. **Preflight (`SELECT`-only) — DONE `2026-12-31`:** `supabase/verification/pre_step2f_preflight.sql` PASSED live (`P1` both `true`, `P2` `160` S / `4` I / `0` published, `P3` `draft`/`pending`/unpublished/`s_aureus=0`/`mrsa=0`, `P4` `0`, `P5` both public views `0`).
2. **Stage `90` NARS-Net `% R` rows (unpublished) — DONE & VERIFIED LIVE `2026-12-31`:** `data/processed/narsnet_step2a_staged_import.sql` succeeded; read-only verification `supabase/verification/post_step2a_import_verify.sql` (`A1`–`A6`) ALL PASS (`90` R = `36`/`24`/`30`, `0` pub/elig/non-pending, `0` polarity leaks, `0` 2019 Nitrofurantoin leaks, pilot `164` unchanged, both public views `0`). Total live unpublished: **`254` rows** (`160` S + `4` I + `90` R).
3. **Stage `551` ICMR-AMRSN 2023 `% S` rows (unpublished) — DONE & VERIFIED LIVE `2026-12-31`:** `data/processed/step2d_icmr_2023_import_draft.sql` executed cleanly.
4. **Verify combined `805` rows (`SELECT`-only) — DONE & ALL PASS `2026-12-31`:** `supabase/verification/post_combined_805_unified.sql` (**`U1`–`U8` ALL PASS**) confirmed **`805` total live unpublished rows** (`90` R + `711` S + `4` I, `0` published, `0` eligible, `0` non-pending, `0` duplicate natural-key groups, `0` quarantine/PDF-error leaks, `0` visible in both public views).
5. **Gate G2 (Scientific Sign-Off + Auth/RBAC & D1 RPCs) — CLOSED & VERIFIED LIVE `2026-12-31`:** All 6 scientific review decisions approved (`08217ad`), backups/PITR enabled, public signup disabled (`HD-3`). `20261230000006_auth_and_roles.sql` + `verify_migration_0006.sql` (`V1`–`V13` PASS; `V13`: `805/711/4/90`, `0` pub/elig/non-pending/views/test users) and `20261230000007_reference_publish_rpcs.sql` + `verify_migration_0007.sql` (`R1`–`R5` PASS; `anon_can_exec=false`, `auth_can_exec=true` on all 3 RPCs) executed cleanly.
6. **Gate G3 (Private Admin Bootstrap) — CLOSED & VERIFIED LIVE `2026-12-31`:** Non-PII counts confirmed `profile_count = 1`, `admin_role_count = 1`, `published_observations = 0` (zero PII stored in Git; MFA `D7` reminder stays active before adding additional staff).
7. **Patch `0008` & Gate G4 Controlled Publication — CLOSED & VERIFIED LIVE `2026-12-31`:** `0008` fixed the `P0002` PL/pgSQL bug, `verify_migration_0007.sql` passed (`3` rows `false`/`true`), and Gate G4 published all **`805` verified observations** (`90` R, `711` S, `4` I), **`4`** datasets, **`7`** organisms, **`35`** antibiotics, **`2`** sources, and India. Live real-data Playwright QA passed **`41/41`** (`0` console/page/HTTP/hydration errors).
8. **Optional Dataset Expansion:** Place `AMRSN_Annual_Report_2022.pdf` and `1763981012_icmramrsnannualreport2024.pdf` into `data/raw/` to verify the remaining `1,619` ICMR-AMRSN rows.
9. **Deployment & Manual QA:** Configure Vercel env vars (`NEXT_PUBLIC_SITE_URL`, `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`; keep `SUPABASE_SERVICE_ROLE_KEY` server-only), deploy, and complete [PRODUCTION_READINESS_CHECKLIST.md](PRODUCTION_READINESS_CHECKLIST.md) & [MANUAL_SCREEN_READER_CHECKLIST.md](MANUAL_SCREEN_READER_CHECKLIST.md).

---

## 4. Evidence-Based Progress (`~98%`) & Remaining Milestone Plan

**What `98%` measures:** Weighted completion of the core v1 launch scope (all 7 tracks below; excludes optional future expansion for the missing 2022/2024 PDFs covering `1,619` rows).

| Milestone (In Order) | Weight | Done | Dependencies | Est. Effort | Status |
| --- | ---: | ---: | --- | :---: | :---: |
| 1. Foundation, Design System, Portal Redesign & SEO (`metadataBase`, `robots.ts`, `sitemap.ts`) | 20% | 20% | None | 0 d | **Complete** |
| 2. Scientific Engine, Real-Data-Only RLS Loader, SSR Auth (`proxy.ts`) & Exports | 25% | 25% | Track 1 | 0 d | **Complete (`72/72` QA PASS)** |
| 3. Database Schema `0001`–`0005` & Live `805`-Row Staging (`Step 2F`) | 25% | 25% | Track 2 | 0 d | **Complete (`U1`–`U8` PASS)** |
| 4. **Gate G2** — Scientific Sign-Off & Migrations `0006`–`0007` | 12% | 12% | Step 2F closed; backup/PITR; `HD-3` signup off | 0 d | **CLOSED (`2026-12-31`)** ([evidence](GATE_G2_EXECUTION_AND_SIGNOFF.md)) |
| 5. **Gate G3** — Private Admin Setup | 5% | 5% | Gate G2 closed | 0 d | **CLOSED (`2026-12-31`, `1/1/0`)** |
| 6. **Gate G4** — Controlled Publication (`805` rows + parent refs) | 5% | 5% | Gates G2 & G3 closed; `0008` applied | 0 d | **CLOSED (`2026-12-31`, `805` live)** |
| 7. **Deployment & Final Manual QA** (Vercel Preview/Prod + Auth Click-Through + NVDA/VoiceOver) | 8% | 6% *(headers, `robots`, `sitemap`, checklists ready)* | Gate G4 closed | 30–60 min | **`[ ]` Final Step** |
| **Total Core v1 Launch Scope** | **100%** | **98%** | — | **~30–60 min** | **Ready for Vercel Deploy** |

*Note:* Public self-signup (`HD-3`) remains **disabled** in Supabase Dashboard by design; enable **Authentication → Providers → Email → Enable Sign Ups** only when you are ready for open Viewer/Researcher self-registration. Admin MFA (`D7`) is recommended before onboarding additional staff accounts.

**Gate G2 SQL Artifacts (Verified SHA-256, Pending Manual Execution):**
- `supabase/migrations/20261230000006_auth_and_roles.sql`: `05CF5FBF0B0490DB3BFCBF12B23858D8B708E9A4817BB5EA8AC98E40A59B6A55`
- `supabase/verification/verify_migration_0006.sql`: `3CB3B792132AE0BAB0F550643CD031758C6DDA008A1DE89BF92D4F11203B7446`
- `supabase/migrations/20261230000007_reference_publish_rpcs.sql`: `61F2EF4A063A97279B457205FC7C9B8F7C97064387190162C14E5FB9E6A4D30C`
- `supabase/verification/verify_migration_0007.sql`: `430EC93B6AFA517318B8C662F2FFDB62148FC5C01A7B2C43DE8065A18B4299BA`
