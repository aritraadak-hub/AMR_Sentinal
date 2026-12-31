# AMR Sentinel — Consolidated Implementation & Build Status

**Last updated:** 2026-12-31  
**Current State:** **Step 2A (`90` `% R`) VERIFIED LIVE (`A1`–`A6` ALL PASS, `2026-12-31`) — `254` Live Unpublished Rows (`160` S + `4` I + `90` R, `0` Published) — Next Manual Action: Stage `551` `% S` (`step2d_icmr_2023_import_draft.sql`)**

> This document is the single consolidated status tracker for AMR Sentinel. All completed historical phase reports remain preserved in `docs/`.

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
| **Real-Data Step 2C–2F: ICMR-AMRSN 2023 `% S`** | **READY (OFFLINE SQL)** | `612/612` exact PDF matches (`Tables 3.10, 3.11, 7.3, 7.9`); **`551` validated `% S`** + **`61` quarantined** (`32`/`14`/`12`/`3` Venn); `mrsa` subset + `4` WHO antibiotics verified; `8,938/8,938` schema checks PASS; `P1`–`P5` + `D1`–`D7` (`D4` hardened) + runbook ready ([2C](STEP_02C_DATA_VERIFICATION_REPORT.md), [2D](STEP_02D_RECONCILIATION_AND_IMPORT_PROCEDURE.md), [2E](STEP_02E_PRE_IMPORT_READINESS_REVIEW.md), [2F](STEP_02F_CONTROLLED_STAGING_RUNBOOK.md)). |
| **Auth/RBAC & D1 Publishing Migrations** | **DRAFT READY (NOT LIVE)** | `20261230000006_auth_and_roles.sql` (`verify_migration_0006.sql`) + **`20261230000007_reference_publish_rpcs.sql`** (`verify_migration_0007.sql` for `D1` parent dataset/reference publishing + readiness checker). |
| **Live Gates (`G2`, `G3`, `G4`) & Vercel Deploy** | **PENDING MANUAL APPROVAL** | Zero live SQL executed; zero observations published; [scientific review report](CONSOLIDATED_SCIENTIFIC_REVIEW_REPORT.md), [screen-reader checklist](MANUAL_SCREEN_READER_CHECKLIST.md), and [production checklist](PRODUCTION_READINESS_CHECKLIST.md) ready. |

---

## 2. Real Dataset Pool Inventory (`805` Conflict-Free Verified Observations)

| Batch | Location | Resistant (`R`) | Susceptible (`S`) | Intermediate (`I`) | Non-susceptible (`NS`) | Total | Published |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Pilot 2023 (`Tables 3.7, 4.1, 5.1, 5.2`) | Live Supabase | `0` | `160` | `4` | `0` | **`164`** | **`0`** |
| NARS-Net Step 2A (`2019–2021`) | **Live Supabase (`A1`–`A6` PASS)** | `90` | `0` | `0` | `0` | **`90`** | **`0`** |
| ICMR-AMRSN 2023 Step 2D (`Tables 3.10, 3.11, 7.3, 7.9`) | `data/processed/step2d_icmr_2023_import_draft.sql` | `0` | `551` | `0` | `0` | **`551`** | **`0`** |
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
3. **Stage `551` ICMR-AMRSN 2023 `% S` rows (unpublished) — NEXT:** Run `data/processed/step2d_icmr_2023_import_draft.sql` → expect `NOTICE: OK: 551 Step 2D susceptible rows staged safely (T3.10=173, T3.11=172, T7.3=192, T7.9=14...)` (or verify directly via Step 4 if notices are hidden).
4. **Verify combined `805` rows (`SELECT`-only):** Run `supabase/verification/post_combined_805_unified.sql` (`U1`–`U8`, single result table!) — and optionally `post_step2d_import_verify.sql` (`D1`–`D7`) / `post_combined_805_verify.sql` (`C1`–`C6`) → confirm all `U1`–`U8` = `PASS` (`805` total: `90` R + `711` S + `4` I, `0` published/eligible/non-pending, `0` leaks, `0` duplicates, `0` visible in both public views).
5. **Gate G2 (Auth & RBAC + D1 RPCs):** After reviewing on a scratch project if desired, turn **OFF** public self-signup (`HD-3`) in Supabase Auth, then run `supabase/migrations/20261230000006_auth_and_roles.sql` + `verify_migration_0006.sql`, followed by `supabase/migrations/20261230000007_reference_publish_rpcs.sql` + `verify_migration_0007.sql` (`R1`–`R5`).
6. **Gate G3 (Private Admin Bootstrap):** Invite your private admin email in Supabase Auth (never commit email/passwords to Git) and grant `'admin'` role privately in `public.user_roles`.
7. **Gate G4 (Scientific Approval & Publish):** Review staged observations against source PDFs, promote approved observations via `curator_review_observation` → `admin_set_observation_publication`, and publish their parent country/source/organisms/antibiotics/datasets via Migration `0007` RPCs (`review_dataset_publish_readiness` confirms `ready_for_public_view = true`). Real data will immediately appear on `/dashboard`, `/explorer`, `/trends`, `/map`, and `/datasets`.
8. **Optional Dataset Expansion:** Place `AMRSN_Annual_Report_2022.pdf` and `1763981012_icmramrsnannualreport2024.pdf` into `data/raw/` to verify the remaining `1,619` ICMR-AMRSN rows.
9. **Deployment & Manual QA:** Configure Vercel env vars (`NEXT_PUBLIC_SITE_URL`, `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`; keep `SUPABASE_SERVICE_ROLE_KEY` server-only), deploy, and complete [PRODUCTION_READINESS_CHECKLIST.md](PRODUCTION_READINESS_CHECKLIST.md) & [MANUAL_SCREEN_READER_CHECKLIST.md](MANUAL_SCREEN_READER_CHECKLIST.md).
