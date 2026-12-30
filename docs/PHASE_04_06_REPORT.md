# AMR Sentinel — Phase 04.6 Report: Live Supabase Preflight & Pilot Verification Preparation

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 04.6 — Live Supabase Migration & Pilot Verification (Preflight Only)  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Completion Status:** **PREFLIGHT COMPLETE — READY FOR MANUAL APPROVAL & EXECUTION (Zero Live Writes Performed)**

---

## Executive Summary

Strictly read-only preflight checks against the live Supabase project confirmed that **migrations `0001`–`0004` are active with 142/142 live columns matching identically**, **Migration `0005` has not yet been applied**, and **the staged pilot SQL bundle contains exactly 164 unpublished, ineligible, pending records wrapped in an atomic idempotent transaction**.

**Strict rules honored:**
- No live migrations executed.
- No live data imported.
- No credentials exposed and `.env.local` untouched.
- No pilot records published or marked eligible.
- No raw datasets or patient `.dta` files modified.
- No susceptibility-to-resistance conversions.

---

## 1. Read-Only Live Supabase Preflight Results

Checked using only the publishable/anon key in `.env.local` (read-only `GET` with `limit=0` and `Prefer: count=exact`; zero rows read, zero writes, zero credentials printed). `SUPABASE_SERVICE_ROLE_KEY` is not set in `.env.local` (`hasService: false`).

### A. Migrations `0001`–`0004` Confirmation (`HTTP 200` + Column Check)

| Live Object | HTTP Status | Public (RLS) Row Count | Columns Verified Live | Result |
| --- | :---: | :---: | :---: | :---: |
| `public.regions` | `200` | `0` | `9 / 9` | **OK** |
| `public.countries` | `200` | `0` | `10 / 10` | **OK** |
| `public.organisms` | `200` | `0` | `12 / 12` | **OK** |
| `public.antibiotics` | `200` | `0` | `12 / 12` | **OK** |
| `public.data_sources` | `200` | `0` | `13 / 13` | **OK** |
| `public.datasets` | `200` | `0` | `22 / 22` | **OK** |
| `public.resistance_observations` | `200` | `0` | `25 / 25` | **OK** |
| `public.published_resistance_observations` | `200` | `0` | `39 / 39` | **OK** |
| **Total** | — | **`0`** | **`142 / 142`** | **100% Match** |

### B. Migration `0005` Pre-Execution State (Expected)

| Check | HTTP Status | PostgREST / PG Code | Meaning |
| --- | :---: | :---: | --- |
| `public.published_surveillance_observations` | `404` | `PGRST205` | View not yet created (Migration `0005` not applied) |
| `resistance_observations.reported_measure_type` (and v2 cols) | `400` | `42703` | Column does not exist yet (expected pre-`0005`) |
| `organisms.is_phenotype_subset, parent_organism_id` | `400` | `42703` | Columns do not exist yet (expected pre-`0005`) |

### C. Existing Pilot Dataset Conflict Check (Anon / RLS Scope)
- `datasets?slug=eq.icmr-amrsn-annual-report-2023` returned `HTTP 200 | range=*/0` (**no published conflict**).
- **Important RLS transparency note:** Because `SUPABASE_SERVICE_ROLE_KEY` is not set locally and RLS hides unpublished rows from `anon`, **unpublished** pre-existing rows (if any) cannot be counted remotely via `anon`. Run **Part A (`A1`–`A4`)** of `supabase/verification/preflight_and_post_0005.sql` in **Supabase SQL Editor** before executing Migration `0005` to verify unpublished row counts and key conflicts!

---

## 2. Staged Import Bundle Audit (`data/processed/pilot_2023_staged_import.sql`)

Verified programmatically:

| Metric / Invariant | Value | Status |
| --- | --- | :---: |
| File size | `234,335` bytes | Verified |
| SHA-256 | `20d451d1dacb77dd14f1dbd46a18eb30fe6f9c1eefe5bb87ed67e67f3e70f827` | Verified |
| Transaction wrapper (`BEGIN;` / `COMMIT;`) | `true` / `true` | **Pass** |
| Idempotent `ON CONFLICT ... DO NOTHING;` count | `192` (`1 + 1 + 1 + 4 + 21 + 164`) | **Pass** |
| Country inserts (`IND`) | `1` | Verified |
| Data source inserts (`icmr-amrsn`) | `1` | Verified |
| Dataset inserts (`icmr-amrsn-annual-report-2023`) | `1` | Verified |
| Organism inserts (`4` verified NCBI txids) | `4` | Verified |
| Antibiotic inserts (`21` canonical pilot drugs) | `21` | Verified |
| Observation inserts | **`164`** | **Exact Match** |
| Rows with `('pending', false, false)` (`status`, `eligible`, `published`) | **`164`** | **Exact Match** |
| Internal `is_published = true` references | `1` (strictly inside `FILTER (WHERE is_published = true)` safety assertion) | **Pass** |
| Exact count assertion (`Expected exactly 164 staged rows`) | `true` | **Pass** |
| Generated columns (`derived_reported_percentage`, `resistance_percentage`) in `INSERT` | `0` (omitted) | **Pass** |

---

## 3. Exact Manual SQL Execution Instructions

Execute each step **manually** in **Supabase Dashboard → SQL Editor → New query** in exact order:

### Step 1 — Pre-Migration Read-Only Check (Recommended)
Run **Part A (`A1`–`A4`)** of `supabase/verification/preflight_and_post_0005.sql`.
- Confirm `A2` shows `0` conflicts (or note any existing unpublished `IND`/`icmr-amrsn` rows — `ON CONFLICT DO NOTHING` handles existing reference keys safely).
- Confirm `A3` shows no incompatible existing rows in `resistance_observations`.
- Confirm `A4` shows `rls_enabled = true` on all 7 tables.

### Step 2 — Apply Migration 0005
Copy the full contents of `supabase/migrations/20261230000005_surveillance_schema_enhancements.sql` and click **Run**.
- Wrapped in `BEGIN; ... COMMIT;` — any unexpected conflict rolls back atomically.

### Step 3 — Verify Migration 0005
Copy and run `supabase/verification/verify_migration_0005.sql`:
- Sections `1`–`5` (read-only): confirm all new columns (`reported_measure_type` has `column_default IS NULL`), all 18 constraints, `uidx_resistance_observations_v2_natural_key` present, legacy narrow index dropped, RLS policy tightened, and both views report `security_invoker = true`.
- Section `6` (`BEGIN; ... ROLLBACK;` negative tests): confirm **all 5 `PASS:` notices** (`Test A`–`Test E`). Zero test rows persist.

### Step 4 — Execute Staged Pilot Import (Unpublished Only)
Copy the full contents of `data/processed/pilot_2023_staged_import.sql` and click **Run**.
- Confirm output notice: **`OK: 164 pilot rows staged safely (unpublished, ineligible, pending).`**

### Step 5 — Post-Migration & Post-Import Verification
Run **Part B (`B1`–`B6`)** of `supabase/verification/preflight_and_post_0005.sql`:
- **`B1`:** `total_rows = 164`, `published = 0`, `eligible = 0`, `non_pending = 0`, `r_col_leaks = 0`.
- **`B2`:** `Table 3.7` (`susceptible = 65`), `Table 4.1` (`susceptible = 32`, `intermediate = 4`), `Table 5.1` (`susceptible = 21`), `Table 5.2` (`susceptible = 42`).
- **`B3`:** `Table 3.7` spans actual surveillance years `2017`–`2023`.
- **`B4`:** `rounding_outliers = 0`.
- **`B5`:** Both public views return `0` rows (all staged pilot rows remain private).
- **`B6` (Optional idempotency test):** Re-run `pilot_2023_staged_import.sql` once more and verify `B1` still returns `total_rows = 164`.

### Step 6 — App Health Verification
With the local Next.js server running, confirm `GET http://localhost:3000/api/health/database` returns `HTTP 200` with `"status": "connected"`.

---

## 4. Files Created & Modified in Phase 04.6

- **Created:** `supabase/verification/preflight_and_post_0005.sql`
- **Created:** `docs/PHASE_04_06_REPORT.md`
- **Modified:** `docs/BUILD_STATUS.md`

**Unchanged:** migrations `0001`–`0005`, `pilot_2023_staged_import.sql`, all CSVs, `data/raw/*` (including `.dta` files), `.env.local`, live Supabase database, and all Next.js UI/server code.

---

## 5. Local Validation & Build Results

| Check | Command | Exit Code | Result |
| --- | --- | ---: | --- |
| Phase 04.5 tests | `npm run data:test-import-045` | `0` | **6/6 passed** |
| Pilot 2023 tests | `npm run data:test-pilot-2023` | `0` | **6/6 passed** |
| Phase 04.3 tests | `npm run data:test-043` | `0` | **5/5 passed** |
| Phase 04.2 tests | `npm run data:test-india` | `0` | **5/5 passed** |
| ESLint | `npm run lint` | `0` | **0 errors, 0 warnings** |
| TypeScript | `npm run typecheck` | `0` | **0 errors** |
| Production Build | `npm run build` | `0` | **11 static routes + dynamic `/api/health/database`** |

**Total automated data tests passed: `22 / 22`.**

---

**Phase 04.6 Status:** Preflight verified and manual execution runbook ready. **STOPPED** awaiting your explicit approval and manual execution in Supabase SQL Editor.
