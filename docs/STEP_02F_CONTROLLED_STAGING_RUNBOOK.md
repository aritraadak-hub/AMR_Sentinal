# AMR Sentinel — Step 2F: Controlled Staging Runbook & Approval Checkpoint

**Date:** 2026-12-31  
**Baseline Commit:** `b2f8d5d`  
**Status:** **STEP 2F COMPLETE / CLOSED (`2026-12-31`) — ALL `805` Observations VERIFIED LIVE Unpublished (`U1`–`U8` ALL PASS: `90` R + `711` S + `4` I, `0` Published) — Stopped at Gate G2 Approval Checkpoint**

---

## 1. Audited SQL Artifacts & Checksums

Execute only the exact audited files below in **Supabase Dashboard → SQL Editor**:

| Step | File Path | Purpose | SHA-256 | Writes? |
| :---: | --- | --- | --- | :---: |
| **1** | `supabase/verification/pre_step2f_preflight.sql` | Read-only pre-import checks (`P1`–`P5`) | `ECDE5E8B063228C81B639DF5EFEF4ECF29A19CAF02168FD589ADFBDA2F4FECB6` | **No (`SELECT`-only)** |
| **2** | `data/processed/narsnet_step2a_staged_import.sql` | Stage `90` NARS-Net `% R` rows — **DONE `2026-12-31` (`A1`–`A6` PASS)** | `5378A0680B48B421D7FD515274C3B4A29B6E78A10D214DD1BC346DA011B07F04` | Yes (`pending`, unpublished) |
| **2b** | `supabase/verification/post_step2a_import_verify.sql` | Read-only Step 2A checks (`A1`–`A6`) — **ALL PASS `2026-12-31`** | `7E3F1AE263DFE35B937871ECF15A96FC462CF0A1D7DD09042F497FFD61EBB66C` | **No (`SELECT`-only)** |
| **3** | `data/processed/step2d_icmr_2023_import_draft.sql` | Stage `551` ICMR-AMRSN 2023 `% S` rows — **DONE `2026-12-31` (`U1`–`U8` PASS)** | `ECFAD266E54EE073F567C9358FE82ACDEBAAF0E53F3CD7AFC77C837E78E087A2` | Yes (`pending`, unpublished) |
| **4** | `supabase/verification/post_step2d_import_verify.sql` | Read-only Step 2D checks (`D1`–`D7`) | `7049CD830709ABCF6C44C8E643231DBE331D3ECA7081FCD24513624542F73B5B` | **No (`SELECT`-only)** |
| **5** | `supabase/verification/post_combined_805_verify.sql` | Read-only unified `805`-row checks (`C1`–`C6`) | `1BE519C118A975912A35EEB1D9A73A7320B8F55CED775A134E4C68864091BC06` | **No (`SELECT`-only)** |
| **5b** | `supabase/verification/post_combined_805_unified.sql` | Single-table `UNION ALL` checks (`U1`–`U8`) — **ALL PASS `2026-12-31`** | `4D7EAFD936D10F1E357FB542E40BBA877FA9D84EB2E425FDC566D3ED1BFBC189` | **No (`SELECT`-only)** |
| **6 (Gate G2)** | `supabase/migrations/20261230000006_auth_and_roles.sql` | Auth/RBAC/audit/observation review RPCs | `05CF5FBF0B0490DB3BFCBF12B23858D8B708E9A4817BB5EA8AC98E40A59B6A55` | Yes (schema) |
| **7 (Gate G2)** | `supabase/verification/verify_migration_0006.sql` | Verify Migration `0006` (`V1`–`V13`) | `3CB3B792132AE0BAB0F550643CD031758C6DDA008A1DE89BF92D4F11203B7446` | Rollback-only tests |
| **8 (Gate G2)** | `supabase/migrations/20261230000007_reference_publish_rpcs.sql` | `D1` dataset & reference publish RPCs | `61F2EF4A063A97279B457205FC7C9B8F7C97064387190162C14E5FB9E6A4D30C` | Yes (RPCs) |
| **9 (Gate G2)** | `supabase/verification/verify_migration_0007.sql` | Verify Migration `0007` (`R1`–`R5`) | `430EC93B6AFA517318B8C662F2FFDB62148FC5C01A7B2C43DE8065A18B4299BA` | Rollback-only tests |

---

## 2. Exact Execution Sequence & Expected Results

### Phase A — Pre-Import Checks (`pre_step2f_preflight.sql`, `SELECT`-only) — **VERIFIED LIVE `2026-12-31`**

| Query | Expected Result | Verified Live Result (`2026-12-31`) | Status |
| :---: | --- | --- | :---: |
| **`P1`** | `1` row: `has_v2_cols = true`, `has_both_views = true` | Both `true` | **PASS** |
| **`P2`** | `icmr-amrsn-annual-report-2023`: `160` `susceptible` + `4` `intermediate`, `published_rows = 0` *(plus `narsnet` only if Step 2A already ran)* | `160` `susceptible`, `4` `intermediate`, `0` published | **PASS** |
| **`P3`** | `1` row: `status = 'draft'`, `validation_status = 'pending'`, `is_published = false`; `s_aureus_count = 0` or `1`, `mrsa_count = 0` or `1` | `draft`, `pending`, unpublished; `s_aureus_count = 0`, `mrsa_count = 0` | **PASS** |
| **`P4`** | `step2d_existing_rows = 0` | `0` | **PASS** |
| **`P5`** | `published_resistance_observations = 0`, `published_surveillance_observations = 0` | Both public views `0` | **PASS** |

### Phase B — Controlled Staging Execution *(Manual Approval Required First)*

1. *(Optional)* Run `data/processed/narsnet_step2a_staged_import.sql` to stage the `90` verified NARS-Net `% R` rows (`2019`: `36`, `2020`: `24`, `2021`: `30`).
   - **Expected `NOTICE`:** `OK: 90 NARS-Net Step 2A rows staged safely (unpublished, ineligible, pending, resistant-only).`
2. Run **`data/processed/step2d_icmr_2023_import_draft.sql`** in a single SQL Editor execution to stage the `551` verified ICMR-AMRSN 2023 `% S` rows.
   - **Expected `NOTICE`:** `OK: 551 Step 2D susceptible rows staged safely (T3.10=173, T3.11=172, T7.3=192, T7.9=14; unpublished, pending, zero leaks).`

### Phase C — Post-Import Verification (`post_step2d_import_verify.sql`, `SELECT`-only)

| Query | Verification Scope | Expected Result |
| :---: | --- | --- |
| **`D1`** | Exact counts & safety flags for all `551` observations | `Table 3.10 = 173`, `Table 3.11 = 172`, `Table 7.3 = 192`, `Table 7.9 = 14`; all `published_count = 0`, `eligible_count = 0`, `non_pending_count = 0`. |
| **`D2`** | Polarity isolation (zero S → R inversions) | `resistance_column_leaks = 0`. |
| **`D3`** | Exclusion of the `61` quarantined rows (`3` PDF printing errors + zero denom) | `quarantined_pdf_error_leaks = 0`. |
| **`D4`** | Mirror of `uidx_resistance_observations_v2_natural_key` (all 13 expressions) | `0` rows returned. |
| **`D5`** | `mrsa` phenotype subset parent-link integrity | `1` row: `is_phenotype_subset = true`, `parent_code = 'staphylococcus-aureus'`, `ncbi_taxon_id = NULL`, `is_published = false`. |
| **`D6`** | Combined staged observation summary | `icmr-amrsn`: `711` `susceptible` + `4` `intermediate` (`0` published); if Step 2A also ran: `narsnet`: `90` `resistant` (`0` published) → **`805` total**. |
| **`D7`** | Public views exposure guard | Both views report `visible_rows = 0`. |

---

## 3. Quarantine & Unpublished Confirmation

- **All `61` quarantined records excluded:** Verified offline (`0 / 61` present in SQL; disjoint Venn: `32` suppressed `%` only, `14` zero-denom only, `12` both, `3` PDF printing errors: `RC7` levofloxacin `1/16`, `RC2` tigecycline `2/3`, `RC3` teicoplanin `1/1`).
- **All `551` staged observations unpublished & pending:** Every row carries `reported_measure_type = 'susceptible'`, `number_resistant = NULL`, `reported_resistance_pct = NULL`, `data_quality_status = 'pending'`, `publication_eligible = false`, `is_published = false`.

---

## 4. Rollback Plan

1. **Automatic rollback during execution:** Both SQL files wrap all inserts and assertions in `BEGIN ... COMMIT`. Any error or failed assertion reverts every row automatically (zero partial state).
2. **Safe rerun (idempotency):** Rerunning either SQL file inserts zero duplicates (`ON CONFLICT DO NOTHING`) and verifies exact counts.
3. **Manual post-commit undo (Step 2D observations only; leaves Pilot `164` and Step 2A `90` untouched):**
   ```sql
   -- Step 1: Preview exact row count (expect 551)
   SELECT COUNT(*)
   FROM public.resistance_observations ro
   JOIN public.datasets d ON d.id = ro.dataset_id
   WHERE d.slug = 'icmr-amrsn-annual-report-2023'
     AND ro.source_table_ref IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9')
     AND ro.is_published = false;

   -- Step 2: Scoped atomic delete (execute ONLY if rolling back)
   BEGIN;
   DELETE FROM public.resistance_observations ro
   USING public.datasets d
   WHERE d.id = ro.dataset_id
     AND d.slug = 'icmr-amrsn-annual-report-2023'
     AND ro.source_table_ref IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9')
     AND ro.is_published = false;
   COMMIT;
   ```
   *(Unpublished reference rows `mrsa`, `oxacillin`, `tetracycline`, `tigecycline`, `vancomycin` are safe to leave in place.)*

---

## 5. Manual Approval Checkpoint (**STOP HERE**)

Do **not** execute any staging SQL until you explicitly confirm each item:

- [x] Preflight `P1`–`P5` executed in Supabase SQL Editor and matched expected results (`2026-12-31`: `P1` both `true`, `P2` `160` S / `4` I / `0` pub, `P3` `draft`/`pending`/unpublished/`0`/`0`, `P4` `0`, `P5` both views `0`).
- [x] Executed `narsnet_step2a_staged_import.sql` (`90` `% R` rows) and confirmed `post_step2a_import_verify.sql` **`A1`–`A6` ALL PASS** (`2026-12-31`; total live unpublished: `254` rows).
- [x] Explicitly approve and execute `step2d_icmr_2023_import_draft.sql` (`551` unpublished `% S` rows) — **DONE `2026-12-31`**.
- [x] Post-import verification **`U1`–`U8` ALL PASS** (`2026-12-31`): **`805` total** (`90` R + `711` S + `4` I), **`0` published / `0` eligible / `0` non-pending**, quarantine & duplicate checks passed, both public views `0`.
- [x] Confirmed **NO** publication action is authorized here (`is_published` stays `false`; **Gates G2–G4** stay pending).
