# AMR Sentinel — Phase 04.9 Report: Pilot Import SQL Correction (`42702`)

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 04.9 — Fix Ambiguous Column References in Staged Pilot Import SQL  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Completion Status:** **FIXED & VERIFIED LOCALLY — Ready for Manual Retry in Supabase SQL Editor**

---

## 1. Root Cause Analysis

During manual execution of `data/processed/pilot_2023_staged_import.sql`, PostgreSQL failed inside **Section 7 (exact accounting & safety assertion)** with:

```text
ERROR 42702: column reference "is_published" is ambiguous
```

- Both joined tables in Section 7 — `public.resistance_observations ro` and `public.datasets d` — define an `is_published` column.
- Because the entire script is wrapped in `BEGIN; ... COMMIT;`, the error rolled back the transaction cleanly with **no partial data committed**.

---

## 2. Surgical Correction Applied

Updated both the generator (`scripts/data/import_pilot_2023.mjs`) and the regenerated SQL bundle (`data/processed/pilot_2023_staged_import.sql`) so **all** observation columns in Section 7 are explicitly qualified with `ro.`:

```diff
   SELECT count(*),
-         count(*) FILTER (WHERE is_published = true),
-         count(*) FILTER (WHERE publication_eligible = true),
-         count(*) FILTER (WHERE data_quality_status <> 'pending'),
-         count(*) FILTER (WHERE reported_measure_type <> 'resistant' AND (number_resistant IS NOT NULL OR reported_resistance_pct IS NOT NULL))
+         count(*) FILTER (WHERE ro.is_published = true),
+         count(*) FILTER (WHERE ro.publication_eligible = true),
+         count(*) FILTER (WHERE ro.data_quality_status <> 'pending'),
+         count(*) FILTER (WHERE ro.reported_measure_type <> 'resistant' AND (ro.number_resistant IS NOT NULL OR ro.reported_resistance_pct IS NOT NULL))
   INTO v_total, v_published, v_eligible, v_non_pending, v_bad_polarity
   FROM public.resistance_observations ro
   JOIN public.datasets d ON d.id = ro.dataset_id
   WHERE d.slug = 'icmr-amrsn-annual-report-2023';
```

### Full Ambiguity Review of All Other Sections & Verification Queries
- **Sections 1, 2, 4, 5 of `pilot_2023_staged_import.sql`:** Single-table `INSERT ... VALUES (...) ON CONFLICT DO NOTHING` — no joins, zero ambiguity.
- **Section 3:** `FROM public.data_sources ds WHERE ds.code = 'icmr-amrsn'` — qualified.
- **Section 6 (`164` observation inserts):** `d.`, `c.`, `o.`, `a.` aliases used on every joined column — zero ambiguity.
- **Section 7:** Fixed above (`SEC7_UNQUALIFIED_MATCHES=[]`).
- **`supabase/verification/post_pilot_import_verify.sql` (`P1`–`P9`):** Every joined query already qualifies all columns with `ro.` and `d.` (zero ambiguity).

---

## 3. Integrity & Invariant Verification

| Metric / Check | Value | Status |
| --- | --- | :---: |
| Updated `pilot_2023_staged_import.sql` SHA-256 | `dcad1629fa0c2e68eaf92627e0b91f2f9175993ccb0eaebc75fa71c83f0fbcc0` | Verified |
| Diff scope vs prior SQL bundle | Strictly **4 lines** in Section 7 | Verified |
| Transaction wrapper (`BEGIN;` / `COMMIT;`) | `true` / `true` | **Pass** |
| Idempotent `ON CONFLICT ... DO NOTHING;` count | `192` (`1+1+1+4+21+164`) | **Pass** |
| Observation inserts | **`164`** | **Exact Match** |
| `('pending', false, false)` rows | **`164 / 164`** | **Pass** |
| Unqualified column references in Section 7 | **`0`** (`[]`) | **Pass** |
| Migrations `0001`–`0005` modified | **None** | **Pass** |
| Scientific / extracted CSV data modified | **None** | **Pass** |
| Live Supabase writes executed | **None** | **Pass** |

---

## 4. Test & Quality Check Results

| Check | Command | Exit Code | Result |
| --- | --- | ---: | --- |
| Regenerate staged SQL | `node scripts/data/import_pilot_2023.mjs --write-sql` | `0` | `164` ready, `0` duplicates, `0` errors |
| Phase 04.5 + regression tests | `npm run data:test-import-045` | `0` | **6/6 passed** *(includes new `ro.` qualifier regression assertions)* |
| Pilot 2023 tests | `npm run data:test-pilot-2023` | `0` | **6/6 passed** |
| Phase 04.3 tests | `npm run data:test-043` | `0` | **5/5 passed** |
| Phase 04.2 tests | `npm run data:test-india` | `0` | **5/5 passed** |
| ESLint | `npm run lint` | `0` | **0 errors, 0 warnings** |
| TypeScript | `npm run typecheck` | `0` | **0 errors** |

**Total automated data tests passed: `22 / 22`.**

---

## 5. Instructions for Manually Retrying the Import

1. Open **Supabase Dashboard → SQL Editor → New query**.
2. Open and copy the full contents of the corrected **`data/processed/pilot_2023_staged_import.sql`** (SHA-256 `dcad1629fa0c2e68eaf92627e0b91f2f9175993ccb0eaebc75fa71c83f0fbcc0`).
   - Do **not** re-run Migration `0005`.
3. Click **Run**.
   - Runs atomically inside `BEGIN; ... COMMIT;` and commits only if all safety assertions pass.
4. Immediately run queries **`P1`–`P9`** in `supabase/verification/post_pilot_import_verify.sql` (read-only) to confirm:
   - `P1`: `total_rows = 164`, `published = 0`, `eligible = 0`, `non_pending = 0`, `r_col_leaks = 0`, `null_measure_type = 0`.
   - `P2`: `Table 3.7` (`susceptible = 65`), `Table 4.1` (`intermediate = 4`, `susceptible = 32`), `Table 5.1` (`susceptible = 21`), `Table 5.2` (`susceptible = 42`).
   - `P7`: Both public views return **`0`** rows.
   - `P8`: `duplicate_key_groups = 0`.
   - `P9`: All 5 Migration `0005` `CHECK` constraints report `ACTIVE_VALIDATED`.

---

## 6. Changed Files

- `scripts/data/import_pilot_2023.mjs` (4 lines qualified with `ro.`)
- `scripts/data/import_pilot_2023.test.mjs` (added `ro.` regression assertions)
- `data/processed/pilot_2023_staged_import.sql` (regenerated; strictly 4-line diff in Section 7)
- `docs/PHASE_04_09_REPORT.md` (this report)
- `docs/BUILD_STATUS.md` (updated phase status)
- `supabase/verification/post_pilot_import_verify.sql` (from Phase 04.8, included for reference if not yet committed)
- `docs/PHASE_04_08_REPORT.md` (from Phase 04.8, included if not yet committed)
