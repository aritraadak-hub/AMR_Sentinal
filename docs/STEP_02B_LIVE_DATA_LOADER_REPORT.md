# AMR Sentinel — Real-Data Step 2B Report: Read-Only Published Data Loader & Dashboard Integration

**Date:** 2026-12-31  
**Baseline Commit:** `b68ae66`  
**Status:** **COMPLETE (Read-Only RLS Integration Only) — Zero Live Database Writes; Zero SQL Executed; Zero Observations Published; Migration `0006` Not Executed; Gate G2 Pending**

---

## Executive Summary

Connected the existing PostgreSQL security-invoker view `public.published_surveillance_observations` to `adaptPublishedObservations()` via a strictly **read-only, anon-key server loader** and wired it into all four surveillance routes: **`/dashboard`**, **`/explorer`**, **`/trends`**, and **`/map`**.

- **Honest default state:** All four routes default to **`Verified Published`**. Because `0` observations are currently published in Supabase (all `164` pilot rows and the offline `90`-row NARS-Net SQL bundle remain unpublished), visitors see an explicit **honest empty state** (or safe unavailable state if the database is unreachable/unconfigured) — never disguised synthetic numbers.
- **Synthetic demo preserved:** One-click **`Synthetic Demo`** toggle switches cleanly into the existing independent R/S/I/NS demonstration fixtures with unmistakable `"Synthetic Demonstration Data Only"` banners and dynamic source labels.
- **Zero unpublished leaks:** Uses `createSupabaseServerClient()` (public anon key, RLS enforced) — never `service_role` — plus defense-in-depth checks inside `adaptPublishedObservations()` for `data_quality_status === 'verified'`, `publication_eligible === true`, explicit polarity, and valid single-year records.
- **Provenance & polarity preserved:** `R`, `S`, `I`, and `NS` remain strictly isolated; `null` / zero denominators never become `0%`; `specimenLabel` and source report/table/page provenance display directly in Explorer when Verified Published records exist.

---

## 1. Architecture & Files Created / Modified

### Created
- **`src/lib/surveillance/types.ts`** — Client-safe types, `toSurveillanceRecords()`, `deriveFilterOptions()`, `formatProvenanceLabel()`, and `getInitialDataSourceMode()` (zero server/DB imports).
- **`src/lib/surveillance/published-loader.ts`** — Server-only read-only loader querying `public.published_surveillance_observations` in `1,000`-row pages (ceiling `5,000`), routing rows through `adaptPublishedObservations()`, returning `{ status: "ready" | "empty" | "unavailable", message, checkedAt, observations, adapterSummary }`, and sanitizing errors (no leaked tokens/hosts/stacks).
- **`src/components/surveillance/DataSourceBanner.tsx`** — Accessible, responsive banner + `Verified Published` / `Synthetic Demo` segmented toggle showing live verified count (`0` right now) and honest status copy.
- **`src/lib/surveillance/published-loader.test.mjs`** (`npm run test:surveillance`) — `6` offline unit tests covering `R`/`S`/`I`/`NS` isolation, unpublished/unknown-polarity defense-in-depth blocking, honest empty payload, zero/null denominator preservation, safe error handling without secret leaks, and pagination.

### Modified
- **`src/app/dashboard/page.tsx`**, **`src/app/explorer/page.tsx`**, **`src/app/trends/page.tsx`**, **`src/app/map/page.tsx`** — Added `export const dynamic = "force-dynamic"`, called `loadPublishedSurveillance()`, updated `PageHeader` badges & metadata, and passed `liveData` into each workspace.
- **`src/components/dashboard/DashboardFilterBar.tsx`** — Accepts dynamic `options` and `isSyntheticDemo` flag so verified labels never show synthetic options or "(Demo)" suffixes.
- **`src/components/dashboard/DashboardWorkspace.tsx`** — Wired `DataSourceBanner`, dynamic verified/demo records & filters, honest empty/unavailable states, and accurate `syntheticDemo` export metadata.
- **`src/components/explorer/ExplorerWorkspace.tsx`** — Wired `DataSourceBanner`, dynamic filters/search (including specimen & provenance search), and added **Specimen Scope** & **Source Ref** columns in Verified Published mode.
- **`src/components/trends/TrendsWorkspace.tsx`** — Wired `DataSourceBanner`, dynamic organism/antibiotic/region/year comparison controls, honest empty/unavailable states, and accurate `syntheticDemo` export metadata.
- **`src/components/map/MapWorkspace.tsx`** — Replaced hardcoded `"Verified Data (Empty)"` stub with live `DataSourceBanner` + real verified regional slots when published data exists (and honest empty/unavailable states when none exist).
- **`package.json`** — Added `test:surveillance`.

---

## 2. Scientific & Security Guarantees Verified

- **RLS + anon key only:** Never invokes `createSupabaseServiceClient()`.
- **No S/I → R inversion:** Susceptible, Intermediate, and Non-susceptible rows stay isolated under their own mode.
- **No silent truncation:** Paginates `published_surveillance_observations` in `1,000`-row batches.
- **No silent `0%` coercion:** Null/zero denominators remain `null` and render as `—`.
- **No secret leakage:** PostgREST/network errors expose only safe status code + generic message.

---

## 3. Automated Test, Build & Browser QA Results

| Check | Result |
| --- | :---: |
| `npm run test:surveillance` | **`6 / 6` PASS** |
| `npm run test:dashboard` | **PASS** (adapter, aggregation, explorer/trends suites) |
| `npm run test:auth` | **PASS** |
| `npm run test:export` | **`6 / 6` PASS** |
| `npm run test:library` | **`4 / 4` PASS** |
| `npm run test:map` | **`4 / 4` PASS** |
| `npm run test:a11y` | **`7 / 7` PASS** |
| `npm run lint` | **PASS** (`0` errors, `0` warnings) |
| `npm run typecheck` | **PASS** |
| `npm run build` | **PASS** (`11` static routes + `5` dynamic routes: `/api/health/database`, `/dashboard`, `/explorer`, `/map`, `/trends`) |
| Playwright Production QA (`qa-step2b.mjs`) | **`42 / 42` PASS** (`0` console errors, `0` page errors, `0` HTTP ≥ 400, `0` horizontal overflow @ `390px`/`768px`/`1280px`) |

---

## 4. Remaining Blockers Before Real Data Renders Publicly

1. **Zero published observations in live Supabase:** `164` 2023 pilot rows are staged unpublished, and the `90` Step 2A NARS-Net `% R` rows remain in offline SQL (`data/processed/narsnet_step2a_staged_import.sql`).
2. **Approval gates pending:** Gate **G2** (Migration `0006` + `verify_migration_0006.sql`), Gate **G3** (private admin bootstrap), and Gate **G4** (human verification & publishing) remain pending.
3. **Parent/reference publishing (`D1`):** Under Decision `D1`, parent `datasets`, `data_sources`, `countries`, `organisms`, and `antibiotics` must also be marked `is_published = true` (and `datasets.status = 'published'`) before `published_surveillance_observations` returns rows.
4. **Manual NVDA/VoiceOver screen-reader QA:** Remains pending (`docs/MANUAL_SCREEN_READER_CHECKLIST.md`).
