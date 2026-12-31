# AMR Sentinel — Gate G2 Scientific Sign-Off & Manual Execution Checklist

**Date prepared:** 2026-12-31  
**Baseline commit:** `42cae3b`  
**Status:** **STOPPED AT GATE G2 MANUAL APPROVAL CHECKPOINT**  
**Live database baseline:** **`805` verified unpublished observations** (`90` R + `711` S + `4` I, `0` published, `0` eligible, `0` non-pending, `0` visible in both public views; `U1`–`U8` all **PASS**).

> Do **not** modify frozen migration or verification SQL files. Do **not** commit private emails, account IDs, or credentials to Git.

---

## 1. Scientific Reviewer Sign-Off Checklist _(Human Review Required — Pending)_

> Full dataset evidence is documented in [CONSOLIDATED_SCIENTIFIC_REVIEW_REPORT.md](CONSOLIDATED_SCIENTIFIC_REVIEW_REPORT.md). Automated checks (`U1`–`U8`, `18/18` offline test suites) are already complete; every checkbox below requires explicit human judgment.

- [yes] **Pool reconciliation:** Confirm acceptance of the `805` live unpublished observations (`164` pilot + `90` Step 2A NARS-Net `% R` + `551` Step 2D ICMR-AMRSN 2023 `% S`).
- [yes] **Measure polarity isolation:** Confirm `% R` (`90`), `% S` (`711`), and `% I` (`4`) remain strictly distinct with zero `100 − % S` derivations.
- [yes] **Small-sample & suppressed `%` acceptance:** Confirm the **`33` small-sample (`n < 30`) rows** (`31` pilot + `2` Step 2C) and **`26` PDF-suppressed `%` pilot rows** are acceptable with `n<30` and `% suppressed in PDF` UI badges.
- [yes] **Quarantine exclusions:** Confirm continued exclusion of `18` pilot + `2` Step 2A (`2019 Table 6` Nitrofurantoin) + `61` Step 2C/2D (`32` suppressed `%`, `14` zero-denom, `12` both, `3` PDF printing errors) + `9,289` legacy master CSV + `277` unverified CSV rows + `4` patient-level `.dta` files.
- [yes] **Reference metadata honesty:** Confirm `mrsa → staphylococcus-aureus` (`ncbi_taxon_id = NULL`) and `NULL` unverified/route-dependent ATC, AWaRe, and EML fields remain `NULL` rather than inferred.
- [yes] **Auth/RBAC security posture:** Confirm public self-signup will be disabled (`HD-3`), admin MFA (`D7`) is planned before broad production use, and `0006`/`0007` RLS/RPC policies match decisions `D1`–`D8`.

**Reviewer sign-off:** Name: `Aritra Adak` | Date: `31/12/2026` | Decision: `[YES] Approved` / `[ NO] Changes requested`

---

## 2. Manual Execution Checklist — Migrations `0006` & `0007`

Execute in **exact order** inside **Supabase Dashboard → SQL Editor** only after approving Section 1:

### Prerequisites

- [YES] Confirm automated daily backups / Point-in-Time Recovery (PITR) are active in **Supabase → Database → Backups** (or take an offline `pg_dump` snapshot).
- [YES] In **Supabase → Authentication → Sign In / Providers**, disable public email signup (**`HD-3`**).

### Execution Sequence (Verified SHA-256 Checksums)

| Step  | File                                                            | SHA-256                                                            | Expected Result                                                                                                                                                                                                                                                                                 |
| :---: | --------------------------------------------------------------- | ------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **1** | `supabase/migrations/20261230000006_auth_and_roles.sql`         | `05CF5FBF0B0490DB3BFCBF12B23858D8B708E9A4817BB5EA8AC98E40A59B6A55` | `Success` — creates `user_profiles`, `user_roles`, `audit_events`, RLS policies, triggers & RPCs; **0** observations modified                                                                                                                                                                   |
| **2** | `supabase/verification/verify_migration_0006.sql`               | `3CB3B792132AE0BAB0F550643CD031758C6DDA008A1DE89BF92D4F11203B7446` | `V1`–`V12` rollback-safe tests pass (`V9`: `obs=805 c=1 ds=2 d=4 org=7 ab=35`); **`V13` snapshot** returns **`total_rows=805, susceptible_rows=711, intermediate_rows=4, resistant_rows=90, published_rows=0, eligible_rows=0, non_pending_rows=0, pub_res_view_rows=0, pub_surv_view_rows=0, leftover_test_users=0`** |
| **3** | `supabase/migrations/20261230000007_reference_publish_rpcs.sql` | `61F2EF4A063A97279B457205FC7C9B8F7C97064387190162C14E5FB9E6A4D30C` | `Success` — adds `admin_set_reference_publication`, `admin_set_dataset_publication`, `review_dataset_publish_readiness`                                                                                                                                                                         |
| **4** | `supabase/verification/verify_migration_0007.sql`               | `430EC93B6AFA517318B8C662F2FFDB62148FC5C01A7B2C43DE8065A18B4299BA` | `R1` shows 3 `SECURITY DEFINER` RPCs; `R2` shows `anon_can_exec = false`; `R3`–`R5` rollback cleanly blocking unauthenticated calls (`42501`)                                                                                                                                                   |

> **Important `V13` Snapshot Note:** The comment inside frozen `verify_migration_0006.sql` was drafted before Step 2A and Step 2D were staged and still mentions `164` pilot rows. Because **Step 2F is now complete**, the **correct expected `V13` output is `805` total rows (`711` S, `4` I, `90` R)** with **`0` published/eligible/non-pending** and **`0` leftover test users**.

---

## 3. Stop Conditions & Scoped Rollback Precautions

- **Stop immediately** on any SQL error, failed `V1`–`V13` or `R1`–`R5` check, `anon_can_exec = true`, `leftover_test_users > 0`, or any non-zero `published_rows` / `eligible_rows` / `non_pending_rows` / public-view row count.
- **Do NOT rerun** Step 2A (`narsnet_step2a_staged_import.sql`) or Step 2D (`step2d_icmr_2023_import_draft.sql`).
- **Scoped rollback (if ever needed):**
  - Migration `0007`: drop only `admin_set_reference_publication`, `admin_set_dataset_publication`, and `review_dataset_publish_readiness`.
  - Migration `0006`: restore from pre-migration backup OR drop only `on_auth_user_created`, `trg_user_profiles_set_updated_at`, `audit_events`, `user_roles`, and `user_profiles` — never touch `0001`–`0005` tables or the `805` staged observations.
- **Do NOT proceed** to Gate G3 (private admin creation) or Gate G4 (publication) until both `verify_migration_0006.sql` and `verify_migration_0007.sql` pass and results are saved.
