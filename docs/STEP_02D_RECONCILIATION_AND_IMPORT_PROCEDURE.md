# AMR Sentinel — Real-Data Step 2D: Reconciliation Report & Offline Import Procedure

**Date:** 2026-12-31  
**Baseline Commit:** `1d83ab3`  
**Script:** `scripts/data/reconcile_step2d.mjs` (`npm run data:reconcile-step2d`)  
**Tests:** `scripts/data/reconcile_step2d.test.mjs` (`npm run data:test-step2d`)  
**Offline Import SQL Draft:** `data/processed/step2d_icmr_2023_import_draft.sql` (**NOT executed live**)  
**Read-Only Verify SQL:** `supabase/verification/post_step2d_import_verify.sql` (`SELECT`-only)  
**Status:** **COMPLETE (Offline Reconciliation & SQL Draft Only) — Zero Live Supabase Writes; Zero Records Published; Migration `0006` Not Executed; Gate G2 Pending**

---

## 1. Reconciliation Summary (`551` Eligible + `61` Quarantined = `612` Exact)

Every record from the Step 2C target set (`598` `amr_rc_trends.csv` rows for `report_year = 2023` + `14` latest-edition `amr_trends.csv` MRSA rows) is accounted for with **zero** dropped rows, **zero** added rows, **zero** duplicates, and **zero** natural-key collisions against existing staged batches.

| Source Table | Organism | Eligible (`% S`) | Quarantined | Total |
| --- | --- | ---: | ---: | ---: |
| `Table 3.10` | *Escherichia coli* (`21` RCs) | **`173`** | `16` | `189` |
| `Table 3.11` | *Klebsiella pneumoniae* (`21` RCs) | **`172`** | `17` | `189` |
| `Table 7.3` | *Staphylococcus aureus* (`20` RCs) | **`192`** | `28` | `220` |
| `Table 7.9` | *S. aureus* (MRSA subset, `2017–2023`) | **`14`** | `0` | `14` |
| **Total** | **4 Taxa (`22` regions incl. `national`)** | **`551`** | **`61`** | **`612`** |

### Quarantine Overlap (Venn) Breakdown (`61` Unique Rows)

Earlier summaries reported marginal reason tags (`26` zero-denominator, `44` suppressed `%`, `3` PDF printing errors). The **exact disjoint partition** sums to **`61`**:

| Exact Reason Combination | Row Count |
| --- | ---: |
| `pct_suppressed_in_source` only | **`32`** |
| `zero_denominator` only | **`14`** |
| `pct_suppressed_in_source + zero_denominator` (both) | **`12`** |
| `pct_diff_gt_1pp` (source PDF printing errors) | **`3`** |
| **Exact Unique Quarantined Total** | **`61`** |

The `3` excluded PDF printing-error rows are:
1. `S2C-RC-358` — `Table 3.11`, `RC7`, *K. pneumoniae* / Levofloxacin: PDF prints `1 / 16 (0%)` (`6.25 pp` off).
2. `S2C-RC-498` — `Table 7.3`, `RC2`, *S. aureus* / Tigecycline: PDF prints `2 / 3 (0%)` (`66.67 pp` off).
3. `S2C-RC-529` — `Table 7.3`, `RC3`, *S. aureus* / Teicoplanin: PDF prints `1 / 1 (0%)` (`100.00 pp` off).

### Combined Conflict-Free Verified Unpublished Pool (`805` Rows)

| Batch | Status | Resistant (`R`) | Susceptible (`S`) | Intermediate (`I`) | Non-susceptible (`NS`) | Total |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Pilot 2023 (`pilot_2023_validated.csv`) | Staged live (unpublished) | `0` | `160` | `4` | `0` | **`164`** |
| Step 2A (`narsnet_step2a_staged_import.sql`) | Offline SQL draft | `90` | `0` | `0` | `0` | **`90`** |
| Step 2D (`step2d_icmr_2023_import_draft.sql`) | Offline SQL draft | `0` | `551` | `0` | `0` | **`551`** |
| **Combined Pool** | **`0` published** | **`90`** | **`711`** | **`4`** | **`0`** | **`805`** |

*Zero* natural-key duplicates within Step 2D, *zero* collisions with Pilot 2023 (`164`), *zero* collisions with NARS-Net Step 2A (`90`).

---

## 2. Scientific & Data-Integrity Checks Passed (`0` Errors)

- **Exact verbatim `% S` preservation:** `reported_percentage` matches the printed 2023 PDF value verbatim on all `551 / 551` rows (`0` missing).
- **Zero S → R inversions:** `reported_measure_type = 'susceptible'`, `number_resistant = NULL`, and `reported_resistance_pct = NULL` on all `551 / 551` rows.
- **Zero missing required fields or source references:** `source_report_name`, `source_table_ref`, `pdf_page`, `printed_page`, `source_row_ref`, `specimen_scope`, `number_tested`, `reported_numerator`, and `reported_percentage` populated on `551 / 551` rows.
- **Small-sample transparency:** `2` validated rows with `n < 30` (`RC1` `0/1` and `RC19` `0/2` Tigecycline in `Table 7.3`) preserved honestly.
- **Unpublished & pending flags:** `data_quality_status = 'pending'`, `publication_eligible = false`, `is_published = false` on all `551 / 551` rows.
- **Reference hierarchy:** `mrsa` links `parent_organism_id` to `staphylococcus-aureus` (`is_phenotype_subset = true`, `ncbi_taxon_id = NULL`).

---

## 3. Manual Import Procedure (NOT Executed Yet)

> **Important:** Run these steps manually in **Supabase Dashboard → SQL Editor** only when you explicitly decide to stage the `551` unpublished `% S` records. Do **not** run if you want Supabase kept at `164` rows until Gate G2 closes.

1. **Confirm prerequisites:** Migrations `0001`–`0005` are already applied (verified in Phase 04.7/04.10).
2. *(Optional order)* You may run `data/processed/narsnet_step2a_staged_import.sql` first (`90` `% R` rows) — both files are mutually independent and idempotent.
3. Open `data/processed/step2d_icmr_2023_import_draft.sql` and paste the entire contents into **Supabase SQL Editor**.
4. Execute once. Because the file is wrapped in `BEGIN ... COMMIT`, **any** failed assertion automatically rolls back the entire import cleanly.
5. **Expected SQL Editor `NOTICE`:**
   ```text
   OK: 551 Step 2D susceptible rows staged safely (T3.10=173, T3.11=172, T7.3=192, T7.9=14; unpublished, pending, zero leaks).
   ```
6. **Run read-only post-import verification:** Paste and execute `supabase/verification/post_step2d_import_verify.sql` (`SELECT`-only). Confirm:
   - **`D1`**: `Table 3.10 = 173`, `Table 3.11 = 172`, `Table 7.3 = 192`, `Table 7.9 = 14` (`0` published, `0` eligible, `0` non-pending)
   - **`D2`**: `resistance_column_leaks = 0`
   - **`D3`**: `quarantined_pdf_error_leaks = 0`
   - **`D4`**: `0` rows returned (zero duplicate natural-key groups)
   - **`D5`**: `1` row (`mrsa`, `is_phenotype_subset = true`, `parent_code = staphylococcus-aureus`, `ncbi_taxon_id = NULL`, `is_published = false`)
   - **`D6`**: `icmr-amrsn` = `711` susceptible + `4` intermediate; `narsnet` = `90` resistant (if Step 2A was also run) — total **`805`** if all three batches staged, `0` published
   - **`D7`**: `published_resistance_observations = 0` and `published_surveillance_observations = 0`
7. **Rollback / safety note:** Rerunning `step2d_icmr_2023_import_draft.sql` is a safe no-op (`ON CONFLICT DO NOTHING`) and asserts the exact same `551` counts. Live pilot rows (`164`) are untouched.

---

## 4. Files Created / Updated in Step 2D

- `scripts/data/reconcile_step2d.mjs` (`npm run data:reconcile-step2d`; refuses `--apply`/`--live`)
- `scripts/data/reconcile_step2d.test.mjs` (`npm run data:test-step2d`)
- `data/processed/step2d_reconciliation_summary.json`
- `data/processed/step2d_icmr_2023_import_draft.sql` (`551` rows, hardened per-table + quarantine assertions)
- `supabase/verification/post_step2d_import_verify.sql` (strictly `SELECT`-only `D1`–`D7`)
- `docs/STEP_02D_RECONCILIATION_AND_IMPORT_PROCEDURE.md`
- `docs/BUILD_STATUS.md` and `package.json`
