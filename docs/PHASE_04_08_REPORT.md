# AMR Sentinel — Phase 04.8 Report: Pilot Data Import Preparation

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 04.8 — Pilot Data Import Preparation (No Live Writes Executed)  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Completion Status:** **READY FOR APPROVED LIVE IMPORT — Stopped Pending Explicit Approval**

---

## Executive Summary

Migration `0005` is **confirmed live** on the Supabase database via strictly read-only PostgREST checks (`organisms` and `resistance_observations` v2 columns, `published_resistance_observations`, and `published_surveillance_observations` all returned `HTTP 200 | range=*/0`).

The staged pilot SQL bundle (`data/processed/pilot_2023_staged_import.sql`) passed full static, compatibility, idempotency, provenance, polarity, and dry-run verification for exactly **`164`** unpublished, ineligible, pending pilot records (`160` `susceptible` + `4` `intermediate`, **`0`** `resistant`).

**Strict rules honored:**
- Zero live database writes executed.
- Migration `0005` was **not** re-run.
- Zero records published or marked eligible.
- Zero raw datasets or patient `.dta` files modified.
- Zero credentials exposed and `.env.local` untouched.

---

## 1. Live Migration 0005 Read-Only Confirmation

Verified using only the publishable/anon key in `.env.local` (`GET` with `limit=0`, `Prefer: count=exact`; zero rows read, zero writes, zero credentials printed):

| Live Object / Column Check | HTTP Status | Public (RLS) Range | Verdict |
| --- | :---: | :---: | :---: |
| `public.organisms` (`is_phenotype_subset`, `parent_organism_id`) | `200` | `*/0` | **Live** |
| `public.resistance_observations` (all `22` key v2 columns incl. `reported_measure_type`, `derived_reported_percentage`, `publication_eligible`, provenance) | `200` | `*/0` | **Live** |
| `public.published_resistance_observations` | `200` | `*/0` | **Live** |
| `public.published_surveillance_observations` | `200` | `*/0` | **Live** |

**Note on negative-test `RAISE NOTICE` visibility:** Supabase SQL Editor sometimes omits `RAISE NOTICE` output inside `DO $$ ... $$;` blocks wrapped in `BEGIN; ... ROLLBACK;`. Query **`P9`** in `supabase/verification/post_pilot_import_verify.sql` reads `pg_constraint.convalidated` directly as a standard result table so you can visibly verify all 5 key `CHECK` constraints backing negative tests `A`–`E`.

---

## 2. Staged Pilot Import SQL Audit

**File:** `data/processed/pilot_2023_staged_import.sql`  
- **Size:** `234,335` bytes  
- **SHA-256:** `20d451d1dacb77dd14f1dbd46a18eb30fe6f9c1eefe5bb87ed67e67f3e70f827`

| Check | Result | Verdict |
| --- | --- | :---: |
| Transaction wrapper (`BEGIN;` / `COMMIT;`) | `1` / `1` | **Pass** |
| Balanced delimiters (`()`, `$$`, `'`) | `441/441` parens, even `$$`, even `'` | **Pass** |
| Destructive statements (`DROP TABLE`, `TRUNCATE`, `DELETE`, `UPDATE`) | `0` | **Pass** |
| `resistance_observations` column list vs Migrations `0001` & `0005` | `32` columns; **`0` missing** | **Pass** |
| Generated columns omitted from `INSERT` (`derived_reported_percentage`, `resistance_percentage`) | `false` (neither present) | **Pass** |
| Reference inserts (`countries` / `data_sources` / `datasets` / `organisms` / `antibiotics`) | `1` / `1` / `1` / `4` / `21` | **Pass** |
| Observation inserts | **`164`** | **Exact Match** |
| Idempotent `ON CONFLICT ... DO NOTHING;` clauses | **`192`** (`1+1+1+4+21+164`) | **Pass** |
| Measure polarity breakdown | `susceptible`: **`160`**, `intermediate`: **`4`**, `resistant`: `0`, `non_susceptible`: `0` | **Pass** |
| Scoped R-column isolation (`NULL, NULL` for `number_resistant, reported_resistance_pct`) | **`164 / 164`** (`0` violations) | **Pass** |
| Safety state (`'pending', false, false` for `status`, `eligible`, `published`) | **`164 / 164`** (`0` violations) | **Pass** |
| Provenance (`extraction_method = 'pdf_table_verified'`) | **`164 / 164`** | **Pass** |
| In-transaction assertion (`Expected exactly 164 staged rows`) | Present | **Pass** |

---

## 3. Read-Only Post-Import Verification SQL

Created **`supabase/verification/post_pilot_import_verify.sql`** containing **9 strictly read-only `SELECT` queries (`P1`–`P9`)**:

- **`P1`:** Exact count (`164`) & safety invariants (`published=0`, `eligible=0`, `non_pending=0`, `r_col_leaks=0`, `null_measure_type=0`).
- **`P2`:** Breakdown by `source_table_ref` and `reported_measure_type` (`Table 3.7`: `susceptible=65`; `Table 4.1`: `intermediate=4, susceptible=32`; `Table 5.1`: `susceptible=21`; `Table 5.2`: `susceptible=42`).
- **`P3`:** Confirms `Table 3.7` preserves true surveillance years `2017`–`2023`.
- **`P4`:** Confirms generated `derived_reported_percentage` matches PDF `reported_percentage` (`rounding_outliers = 0`).
- **`P5`:** Confirms complete provenance and zero null/zero denominators.
- **`P6`:** Confirms reference rows (`1`, `1`, `1`, `4`, `21`) exist and all have `is_published = false`.
- **`P7`:** Confirms both public views (`published_resistance_observations`, `published_surveillance_observations`) return **`0`** rows.
- **`P8`:** Confirms `duplicate_key_groups = 0`.
- **`P9`:** Reads `pg_constraint.convalidated` as a result grid confirming all 5 key Migration `0005` `CHECK` constraints are `ACTIVE_VALIDATED`.

---

## 4. Dry-Run & Automated Test Results

| Check | Command | Exit Code | Result |
| --- | --- | ---: | --- |
| Dry-run import | `npm run data:import-pilot-dryrun` | `0` | `mode: "dry_run"`, `liveWritePerformed: false`, `totalInput: 164`, `readyCount: 164`, `duplicateCount: 0`, `errorCount: 0`, `allUnpublished: true`, `allIneligible: true`, `allPending: true` |
| Scoped SQL polarity audit | Node inline script | `0` | `obsBlocks: 164`, `okNullNull: 164`, `badNullNull: 0` |
| Phase 04.5 tests | `npm run data:test-import-045` | `0` | **6/6 passed** |
| Pilot 2023 tests | `npm run data:test-pilot-2023` | `0` | **6/6 passed** |
| Phase 04.3 tests | `npm run data:test-043` | `0` | **5/5 passed** |
| Phase 04.2 tests | `npm run data:test-india` | `0` | **5/5 passed** |

**Total automated data tests passed: `22 / 22`.**

---

## 5. Manual Execution Sequence (ONLY After Explicit Approval)

1. Open **Supabase Dashboard → SQL Editor → New query**.
2. Execute `data/processed/pilot_2023_staged_import.sql` (do **not** re-run Migration `0005`).
   - Runs inside `BEGIN; ... COMMIT;` and rolls back automatically if any assertion fails.
   - Expected completion notice (if shown): `OK: 164 pilot rows staged safely (unpublished, ineligible, pending).`
3. Run each query (`P1`–`P9`) in `supabase/verification/post_pilot_import_verify.sql` to verify exact row counts, polarity isolation, provenance, constraints, and `0` publicly exposed rows.
4. *(Optional idempotency test)* Re-run `pilot_2023_staged_import.sql` once more and verify `P1` still returns `total_rows = 164`.

---

## 6. Files Created & Modified in Phase 04.8

- **Created:** `supabase/verification/post_pilot_import_verify.sql`
- **Created:** `docs/PHASE_04_08_REPORT.md`
- **Modified:** `docs/BUILD_STATUS.md`

**Unchanged:** migrations `0001`–`0005`, `data/processed/pilot_2023_staged_import.sql`, all CSVs, `data/raw/*` (including `.dta` files), `.env.local`, live Supabase database, and all Next.js UI/server code.

---

**Phase 04.8 Status:** Preparation complete and verified. **STOPPED** awaiting your explicit approval before executing the live pilot import in Supabase SQL Editor.
