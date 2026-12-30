# AMR Sentinel — Phase 04.5 Report: Database Preparation and Staged Pilot Import

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 04.5 — Database Preparation and Staged Pilot Import  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Completion Status:** **COMPLETE (Prepared & Dry-Run Verified) — Awaiting Manual Approval Before Live Execution**

---

## Executive Summary

Phase 04.5 completed all database preparation, authoritative reference enrichment, Migration `0005` review and verification queries, and an idempotent, transactional staged pilot import pipeline for the **`164`** verified 2023 ICMR-AMRSN pilot records.

**Strict safety boundaries honored:**
- **Migration `0005` was NOT executed on live Supabase.**
- **No records were imported into the live Supabase database.**
- **No credentials were exposed and `.env.local` was not modified.**
- **All `164` staged pilot records enforce `is_published = false`, `publication_eligible = false`, and `data_quality_status = 'pending'`.**
- **Zero susceptibility-to-resistance conversions; zero raw or patient `.dta` files touched.**

---

## 1. Migration 0005 Review & Compatibility Verdict

Reviewed `supabase/migrations/20261230000005_surveillance_schema_enhancements.sql` (`582` lines) line-by-line against migrations `0001`–`0004`:

| Area | Check | Verdict |
| --- | --- | --- |
| Additive compatibility | Uses `ADD COLUMN IF NOT EXISTS` and guarded `DO $$ ... END $$;` `pg_constraint` checks; zero destructive table drops or data mutations | **Pass** |
| Measure polarity safety | `reported_measure_type` defaults to `NULL` (never `'resistant'`); `obs_measure_polarity_isolation` physically rejects `number_resistant` / `reported_resistance_pct` on `S`, `I`, or `non_susceptible` rows | **Pass** |
| Multi-year periods | `surveillance_year` nullable **only** when both `period_start_year` and `period_end_year` are supplied (`obs_year_or_period_required`) | **Pass** |
| Generated column | `derived_reported_percentage` guarded via `pg_attribute` (`NOT attisdropped`) and omitted from `INSERT` statements | **Pass** |
| Publication gate & RLS | `obs_publication_gate` CHECK + tightened `resistance_observations_select_published` policy require `is_published = true`, `publication_eligible = true`, `data_quality_status = 'verified'`, and non-null `reported_measure_type` | **Pass** |
| Views (`security_invoker`) | `published_resistance_observations` keeps exact 39-column signature compatible with `0003` (`CREATE OR REPLACE VIEW`) while filtering strictly to `reported_measure_type = 'resistant'`; new `published_surveillance_observations` exposes all verified multi-measure fields | **Pass** |
| Unique index upgrade | Replaces narrow `uidx_resistance_observations_natural_key` with `uidx_resistance_observations_v2_natural_key` covering measure type, period, specimen scope, subnational region, and stratification label | **Pass** |
| Atomicity | Wrapped in `BEGIN; ... COMMIT;` | **Pass** |

**Compatibility note:** Live PostgreSQL execution has not yet been run because this environment has no local `psql`/`supabase`/`docker` tooling and Phase 04.5 forbids executing Migration `0005` on live Supabase. Use `supabase/verification/verify_migration_0005.sql` immediately after manual application.

---

## 2. Authoritative Reference Verification

Only values explicitly verified via authoritative registries (`atcddd.fhi.no`, `list.essentialmeds.org`, `ncbi.nlm.nih.gov/taxonomy`) were populated. Any ambiguous or unverified fields were kept strictly `NULL` (empty in CSV).

### Verified Antimicrobials (5 requested; `data/processed/pilot_2023_antibiotics_reference.csv`)

| Antibiotic | Code | WHOCC ATC | WHO AWaRe (2023) | WHO EML (23rd ed.) | Notes / Caveats |
| --- | --- | --- | --- | --- | --- |
| **Cefazolin** | `cefazolin` | `J01DB04` | `access` | `true` | Core list (surgical prophylaxis) |
| **Cefixime** | `cefixime` | `J01DD08` | `watch` | `true` | Third-generation cephalosporin |
| **Minocycline** | `minocycline` | `J01AA08` | *`NULL`* (route-dependent) | *`NULL`* (route-dependent) | WHO AWaRe 2023 classifies oral as **Watch** and IV/injection as **Reserve**; AST tables omit formulation/route, so `aware_category` is intentionally left `NULL` rather than misrepresented. Oral minocycline is not on eEML. |
| **Ofloxacin** | `ofloxacin` | `J01MA01` | `watch` | `true` | eEML lists ofloxacin for ophthalmic (`0.3%`) and MDR-TB indications, not general systemic Gram-negative therapy |
| **Pefloxacin** | `pefloxacin` | `J01MA03` | `watch` | `false` | Listed in AWaRe for monitoring; not included on WHO EML (23rd ed.) |

*The remaining 16 canonical antibiotics referenced by the 164 pilot rows are included in `pilot_2023_antibiotics_reference.csv` with `atc_code`, `aware_category`, and `who_essential` left empty (`pending_external_verification`) until individually checked.*

### Verified Pilot Organisms (`data/processed/pilot_2023_organisms_reference.csv`)

| Organism | Code | Rank | NCBI Taxonomy ID | Notes |
| --- | --- | --- | ---: | --- |
| ***Salmonella enterica* serovar Paratyphi A** | `salmonella-paratyphi-a` | `serovar` | **`54388`** | Parent species *S. enterica* (`txid 28901`); subsp. *enterica* (`txid 59201`) |
| ***Salmonella enterica* serovar Typhi** | `salmonella-typhi` | `serovar` | **`90370`** | — |
| ***Acinetobacter baumannii*** | `acinetobacter-baumannii` | `species` | **`470`** | — |
| ***Klebsiella pneumoniae*** | `klebsiella-pneumoniae` | `species` | **`573`** | — |

*`who_priority_tier` is left `NULL` pending explicit WHO BPPL 2024 mapping confirmation.*

---

## 3. Idempotent Staged Pilot Import Pipeline

Created `scripts/data/import_pilot_2023.mjs` (`npm run data:import-pilot-dryrun`):

- **Dry-run by default:** Performs zero database connections and requires no credentials. Passing `--apply` throws an explicit safety refusal in Phase 04.5 so accidental live writes are impossible.
- **Validation performed:**
  - Foreign key resolution for all `164` pilot rows (`IND`, `icmr-amrsn-annual-report-2023`, `4` organisms, `21` antibiotics).
  - Internal v2 natural key duplicate detection (verified with injected-duplicate unit test).
  - Strict measure-polarity isolation (`number_resistant` and `reported_resistance_pct` empty on all `S` and `I` rows).
  - Strict unpublished guard (`is_published = false`, `publication_eligible = false`, `data_quality_status = 'pending'`).
  - Provenance completeness (`source_report_name`, `source_table_ref`, `pdf_page`, `printed_page`, `source_row_ref`).
- **Atomic SQL staging bundle generated:** `data/processed/pilot_2023_staged_import.sql`
  - Wrapped in `BEGIN; ... COMMIT;` (full automatic rollback on any failure).
  - Uses `ON CONFLICT DO NOTHING` on countries, data sources, datasets, organisms, antibiotics, and observations (safe to rerun without duplicating rows).
  - Omits generated columns (`derived_reported_percentage`, `resistance_percentage`) from `INSERT` column lists.
  - Ends with a PL/pgSQL assertion block confirming **exact count = `164`**, **`0` published**, **`0` eligible**, **`0` non-pending**, and **`0` polarity-violating rows** — rolling back the entire transaction if any check fails.

### Dry-Run Summary
- `mode`: `"dry_run"`
- `liveWritePerformed`: `false`
- `totalInput`: **`164`**
- `readyCount`: **`164`**
- `duplicateCount`: **`0`**
- `errorCount`: **`0`**
- `orgRefCount`: **`4`**
- `abxRefCount`: **`21`**
- `allUnpublished`: **`true`**, `allIneligible`: **`true`**, `allPending`: **`true`**

---

## 4. Migration 0005 Verification SQL

Created `supabase/verification/verify_migration_0005.sql`:
- **Sections 1–5 (read-only):** Verifies new columns (and that `reported_measure_type` has `column_default IS NULL`), generated column expression, all 18 Migration `0005` constraints, upgraded `uidx_resistance_observations_v2_natural_key` (and absence of legacy narrow index), tightened RLS policy, and `security_invoker = true` on both views.
- **Section 6 (`BEGIN; ... ROLLBACK;` negative tests):** Five isolated constraint tests (Tests A–E) verifying polarity isolation, publication gate, NULL measure gate, missing year/period rejection, and valid multi-year `S` insertion computing `derived_reported_percentage = 75.000`. Leaves zero test rows in the database.

---

## 5. Manual Execution Procedure (ONLY After User Approval)

1. Open **Supabase Dashboard → SQL Editor**.
2. Paste and run `supabase/migrations/20261230000005_surveillance_schema_enhancements.sql`.
3. Paste and run `supabase/verification/verify_migration_0005.sql` sections 1–5 (read-only) and section 6 (rollback-only negative tests; confirm all 5 `PASS:` notices).
4. Paste and run `data/processed/pilot_2023_staged_import.sql` (confirm `NOTICE: OK: 164 pilot rows staged safely (unpublished, ineligible, pending).`).
5. Confirm from the app that `GET /api/health/database` still returns `HTTP 200` and that anonymous `SELECT` on `published_surveillance_observations` and `published_resistance_observations` returns **`0` rows** (all staged rows remain private).

---

## 6. Files Created & Modified

### Created
- `data/processed/pilot_2023_organisms_reference.csv`
- `data/processed/pilot_2023_antibiotics_reference.csv`
- `data/processed/pilot_2023_staged_import.sql`
- `scripts/data/import_pilot_2023.mjs`
- `scripts/data/import_pilot_2023.test.mjs`
- `supabase/verification/verify_migration_0005.sql`
- `docs/PHASE_04_05_REPORT.md`

### Modified
- `package.json` (added `data:import-pilot-dryrun`, `data:test-import-045`)
- `docs/BUILD_STATUS.md`

**Unchanged:** migrations `0001`–`0005`, Phase 04.2–04.4 generated CSVs, `data/raw/*` (including `.dta` files), `.env.local`, live Supabase database, and all Phase 1–3 UI/server code.

---

## 7. Validation & Build Results

| Check | Command | Exit Code | Result |
| --- | --- | ---: | --- |
| Generate staged SQL | `node scripts/data/import_pilot_2023.mjs --write-sql` | `0` | `164` ready, `0` duplicates, `0` errors |
| Phase 04.5 tests | `npm run data:test-import-045` | `0` | **6/6 passed** (authoritative ref check, dry-run default & `--apply` block, dup detection, FK/polarity/publish rejection, atomic SQL bundle check, verify SQL rollback check) |
| Pilot 2023 tests | `npm run data:test-pilot-2023` | `0` | **6/6 passed** |
| Phase 04.3 tests | `npm run data:test-043` | `0` | **5/5 passed** |
| Phase 04.2 tests | `npm run data:test-india` | `0` | **5/5 passed** |
| ESLint | `npm run lint` | `0` | **0 errors, 0 warnings** |
| TypeScript | `npm run typecheck` | `0` | **0 errors** |
| Production Build | `npm run build` | `0` | **11 static routes + dynamic `/api/health/database`** |

**Total automated data tests passed: `22 / 22`.**

---

## 8. Limitations & Notes

1. **No isolated local PostgreSQL instance available:** SQL files (`0005`, `verify_migration_0005.sql`, `pilot_2023_staged_import.sql`) were thoroughly validated statically and via Node unit tests, but live PostgreSQL execution remains pending manual execution in Supabase SQL Editor.
2. **Remaining 16 pilot antibiotics pending external enrichment:** ATC, AWaRe, and EML fields remain `NULL` until verified individually from WHOCC / WHO eEML.
3. **164 rows remain unpublished:** Do not flip `is_published` or `publication_eligible` until domain review and verification are complete.

---

**Phase 04.5 Status:** Complete, tested, and pushed. Zero live database writes performed. Work is **STOPPED** awaiting your explicit manual approval.
