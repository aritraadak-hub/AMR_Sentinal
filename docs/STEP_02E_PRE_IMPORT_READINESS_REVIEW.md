# AMR Sentinel — Real-Data Step 2E Report: Pre-Import Readiness Review

**Date:** 2026-12-31  
**Baseline Commit:** `59ef5af`  
**Reviewed SQL Draft:** `data/processed/step2d_icmr_2023_import_draft.sql` (**NOT executed live**)  
**Reviewed Verify SQL:** `supabase/verification/post_step2d_import_verify.sql` (`D1`–`D7`, **updated `D4`**)  
**Status:** **READY FOR MANUAL STAGING (Unpublished Only) — Zero Live SQL Executed; Zero Live Data Modified; Zero Records Published; Gate G2 Pending**

---

## Executive Summary

All **`551` eligible `% S` observations**, **`2` organism references + `mrsa` subset**, **`19` antibiotic references**, **`1` dataset**, **`1` data source**, and **`1` country** in `step2d_icmr_2023_import_draft.sql` passed **`8,938 / 8,938` programmatic schema-constraint checks** against Migrations `0001`–`0005` (`0` failures). All **`61` quarantined records** were verified **absent** from the SQL draft (`0 / 61` present), and all **`551` validated `source_row_ref` keys** appear **exactly once** (`551 / 551`).

One subtle gap was caught and **fixed** in `post_step2d_import_verify.sql`: query **`D4`** previously omitted `country_id`, `period_start_year`, `period_end_year`, `age_group`, `stratification_label`, and `COALESCE(lower(btrim(...)))` normalization. `D4` now mirrors `uidx_resistance_observations_v2_natural_key` verbatim.

---

## 1. Schema-Constraint Audit (`8,938 / 8,938` Checks Passed)

| Target Table | Checks Audited | Result |
| --- | --- | :---: |
| `public.countries` | `countries_iso3_format` (`'IND'`) | **PASS** |
| `public.data_sources` | `code = 'icmr-amrsn'`, `source_type`, `is_published = false` | **PASS** |
| `public.datasets` | `datasets_slug_not_blank`, `status = 'draft'`, `validation_status = 'pending'`, `is_published = false` | **PASS** |
| `public.organisms` | Unique `code` / `scientific_name` / `ncbi_taxon_id`, valid `taxonomic_rank` & `gram_status`, `mrsa` parent link (`parent_organism_code = 'staphylococcus-aureus'`, `ncbi_taxon_id = NULL`, `no_self_parent`), `is_published = false` | **PASS** |
| `public.antibiotics` | Unique `code` / `name`, `antibiotics_atc_format` regex, `antibiotics_aware_check`, `is_published = false` | **PASS** |
| `public.resistance_observations` (`551` rows) | Years `1900–2100`, `period_end_year >= period_start_year`, `reported_measure_type = 'susceptible'`, `number_tested > 0`, `0 <= reported_numerator <= number_tested`, `0 <= reported_percentage <= 100`, `number_resistant IS NULL`, `reported_resistance_pct IS NULL`, `data_quality_status = 'pending'`, `publication_eligible = false`, `is_published = false`, valid `extraction_method`, `pdf_page > 0`, non-blank `subnational_region` / `specimen_scope` / `care_setting`, unique `v2` natural key | **PASS (`551 / 551`)** |
| Quarantine exclusion | All `61` quarantined `source_row_ref` strings absent from SQL draft | **PASS (`0 / 61` present)** |
| Validated completeness | All `551` validated `source_row_ref` strings appear **exactly once** in SQL draft | **PASS (`551 / 551`)** |

---

## 2. Review of Read-Only Verification Queries (`D1`–`D7`)

File: `supabase/verification/post_step2d_import_verify.sql` (verified `SELECT`-only; zero mutating DDL/DML keywords).

| Query | Purpose | Review Finding | Status |
| :---: | --- | --- | :---: |
| **`D1`** | Per-table counts & unpublished/pending checks | All columns exist and are alias-qualified; expects `173` / `172` / `192` / `14` (`0` published/eligible/non-pending). | **PASS** |
| **`D2`** | Resistance-column leak check | Checks `reported_measure_type IS DISTINCT FROM 'susceptible'`, `number_resistant IS NOT NULL`, `reported_resistance_pct IS NOT NULL`. Expects `0`. | **PASS** |
| **`D3`** | Quarantined PDF printing-error & zero-denom check | Explicitly checks the `3` PDF-error cells (`RC7` levofloxacin, `RC2` tigecycline, `RC3` teicoplanin) + `number_tested <= 0`. Expects `0`. | **PASS** |
| **`D4`** | Duplicate natural-key group check | **Updated in Step 2E** to include all 13 expressions from `uidx_resistance_observations_v2_natural_key` (`country_id`, `period_start_year`, `period_end_year`, `age_group`, `stratification_label`, `COALESCE(lower(btrim(...)))`). Expects `0` rows. | **FIXED & PASS** |
| **`D5`** | `mrsa` phenotype subset parent-link check | Verifies `is_phenotype_subset = true`, `parent_code = 'staphylococcus-aureus'`, `ncbi_taxon_id IS NULL`, `is_published = false`. Expects `1` row. | **PASS** |
| **`D6`** | Combined network/measure summary | Summarizes all rows in `resistance_observations` grouped by `data_sources.code` and `reported_measure_type`. Expects `805` total if Pilot + 2A + 2D are all staged (`0` published). | **PASS** |
| **`D7`** | Public views safety check | Checks both `published_resistance_observations` and `published_surveillance_observations` views. Expects `0` visible rows in both. | **PASS** |

---

## 3. Step-by-Step Manual Supabase Import Procedure (With Rollback)

> **Reminder:** Nothing below has been executed against live Supabase. Run only when you explicitly approve staging these `551` unpublished `% S` rows.

### Pre-flight
1. Confirm **Migrations `0001`–`0005`** are applied (already confirmed in Phase 04.7 / 04.10).
2. *(Optional)* Take a quick baseline row count in **Supabase SQL Editor** using query **`D6`** and **`D7`** from `supabase/verification/post_step2d_import_verify.sql` (expected baseline: `164` pilot rows, `0` published in both public views).

### Execute Manual Import
3. *(Optional)* If you also want the `90` NARS-Net `% R` rows staged, run `data/processed/narsnet_step2a_staged_import.sql` first (both files are mutually independent and idempotent).
4. Open **`data/processed/step2d_icmr_2023_import_draft.sql`**, copy the entire file, paste into **Supabase Dashboard → SQL Editor**, and click **Run**.
5. **Expected success `NOTICE`:**
   ```text
   OK: 551 Step 2D susceptible rows staged safely (T3.10=173, T3.11=172, T7.3=192, T7.9=14; unpublished, pending, zero leaks).
   ```

### Post-Import Verification (`SELECT`-Only)
6. Paste and run **`supabase/verification/post_step2d_import_verify.sql`** (`D1`–`D7`) and verify:
   - **`D1`:** `Table 3.10 = 173`, `Table 3.11 = 172`, `Table 7.3 = 192`, `Table 7.9 = 14`; all `published_count = 0`, `eligible_count = 0`, `non_pending_count = 0`.
   - **`D2`:** `resistance_column_leaks = 0`.
   - **`D3`:** `quarantined_pdf_error_leaks = 0`.
   - **`D4`:** `0` rows returned.
   - **`D5`:** `1` row (`mrsa` → `staphylococcus-aureus`, `ncbi_taxon_id = NULL`, `is_published = false`).
   - **`D6`:** `icmr-amrsn`: `susceptible = 711`, `intermediate = 4`, `published_rows = 0` *(plus `narsnet`: `resistant = 90`, `published_rows = 0` if Step 2A was also executed)*.
   - **`D7`:** Both views show `visible_rows = 0`.

### Rollback Instructions
- **Automatic rollback (during import):** If any constraint or Section 5 assertion raises an exception, PostgreSQL automatically aborts the `BEGIN ... COMMIT` transaction and rolls back **every** change (zero partial inserts).
- **Idempotency (safe rerun):** Rerunning the SQL file produces zero duplicates (`ON CONFLICT DO NOTHING`) and verifies the exact same `551` counts.
- **Manual post-commit undo (only if you ever wish to remove Step 2D observations later — do NOT execute unless needed):**
  First preview the exact count (`551`):
  ```sql
  SELECT COUNT(*)
  FROM public.resistance_observations ro
  JOIN public.datasets d ON d.id = ro.dataset_id
  WHERE d.slug = 'icmr-amrsn-annual-report-2023'
    AND ro.source_table_ref IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9')
    AND ro.is_published = false;
  ```
  Then, inside `BEGIN; ... COMMIT;`, delete strictly those `551` unpublished Step 2D rows (leaves all `164` pilot 2023 rows and any `90` Step 2A rows untouched):
  ```sql
  BEGIN;
  DELETE FROM public.resistance_observations ro
  USING public.datasets d
  WHERE d.id = ro.dataset_id
    AND d.slug = 'icmr-amrsn-annual-report-2023'
    AND ro.source_table_ref IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9')
    AND ro.is_published = false;
  COMMIT;
  ```
  *(Note: leaving the unpublished `mrsa` and 4 new antibiotic reference rows in place is harmless and avoids FK errors; remove them only if zero observations reference them.)*

---

## 4. Offline Validation Test Summary

All offline tests, `lint`, and `typecheck` were re-executed cleanly in this Step 2E run (exact counts reported in completion summary). Live database writes: **`0`**. Observations published: **`0`**. Migration `0006`: **NOT executed (Gate G2 pending)**.
