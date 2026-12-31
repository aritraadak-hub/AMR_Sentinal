# AMR Sentinel — Real-Data Step 2A-SQL Report: Offline SQL Staging

**Date:** 2026-12-31  
**Baseline Commit:** `4ef6939`  
**Generator Script:** `scripts/data/stage_narsnet_step2a_sql.mjs` (`npm run data:stage-step2a-sql`)  
**Validation Tests:** `scripts/data/stage_narsnet_step2a_sql.test.mjs` (`npm run data:test-step2a-sql`)  
**Staged SQL Output:** `data/processed/narsnet_step2a_staged_import.sql` (`2,963` lines — **NOT executed live**)  
**Status:** **COMPLETE (Offline SQL Staging Only) — Zero Live Supabase Writes; Zero Records Published; Migration `0006` Not Executed; Gate G2 Pending**

---

## Executive Summary

Following the Step 2A visual PDF verification (`4ef6939`), authoritative reference metadata was verified for the **`2` new organisms** (NCBI Taxonomy) and **`10` new antibiotics** (WHOCC ATC/DDD Index + WHO AWaRe 2023 / eEML), and an atomic, idempotent, rollback-safe PostgreSQL staging bundle was generated offline:

- **Observations staged in SQL:** **`90` verified resistant (`% R`) rows**
  - `narsnet-india-annual-report-2019`: **`36`** rows (`amr37.pdf`, Tables `4` & `6`)
  - `narsnet-india-annual-report-2020`: **`24`** rows (`amr36.pdf`, Tables `5` & `8`)
  - `narsnet-india-annual-report-2021`: **`30`** rows (`amr35.pdf`, Tables `4` & `6`)
- **Quarantined & strictly excluded:** **`2` rows** (`NARS2A-021` & `NARS2A-038`, `2019` `amr37.pdf` `Table 6` *E. coli* / Nitrofurantoin internal source discrepancy).
- **Safety posture:** **100%** `reported_measure_type = 'resistant'`, **0** susceptible-to-resistant conversions, **100%** `is_published = false`, `publication_eligible = false`, `data_quality_status = 'pending'`. Both generic (`reported_numerator`, `reported_percentage`) and resistance-specific (`number_resistant`, `reported_resistance_pct`) columns are populated consistently.
- **Database safety:** Wrapped in `BEGIN ... COMMIT` with `ON CONFLICT DO NOTHING` (never overwrites existing pilot 2023 reference rows) and Section 7 `DO $$` assertions using fully qualified `ro.` / `d.` / `a.` aliases (avoiding the Phase 04.9 `42702` ambiguity defect). `--apply` and `--live` CLI flags are refused.

---

## 1. Verified Reference Metadata (Verified `2026-12-31`)

### A. Organisms (`data/processed/narsnet_step2a_organisms_reference.csv`)

| Code | Scientific Name | NCBI Taxon ID | WHO Priority Tier | Official Source | Date |
| --- | --- | ---: | :---: | --- | :---: |
| `escherichia-coli` | *Escherichia coli* | **`562`** | `NULL` *(deferred pending BPPL 2024 check)* | https://www.ncbi.nlm.nih.gov/taxonomy | `2026-12-31` |
| `staphylococcus-aureus` | *Staphylococcus aureus* | **`1280`** | `NULL` *(deferred pending BPPL 2024 check)* | https://www.ncbi.nlm.nih.gov/taxonomy | `2026-12-31` |

### B. New Antibiotics (`10` Verified — `data/processed/narsnet_step2a_antibiotics_reference.csv`)

Sources: WHOCC ATC/DDD Index (`https://atcddd.fhi.no`) and WHO eEML / AWaRe 2023 (`https://list.essentialmeds.org`).

| Code | Name | ATC Code | WHO AWaRe 2023 | WHO EML | Verification Notes |
| --- | --- | :---: | :---: | :---: | --- |
| `cefoxitin` | Cefoxitin | `J01DC01` | `watch` | `false` | Parenteral; tracked in AWaRe for monitoring (not listed on WHO EML). |
| `cefuroxime` | Cefuroxime | `J01DC02` | `watch` | `true` | Systemic; second-choice surgical prophylaxis on WHO EML. |
| `clindamycin` | Clindamycin | `J01FF01` | `access` | `true` | Global WHO eEML = Access (note: some national adaptations classify Watch). |
| `doxycycline` | Doxycycline | `J01AA02` | `access` | `true` | Core WHO EML essential medicine. |
| `erythromycin` | Erythromycin | `J01FA01` | `watch` | `NULL` | General systemic listing removed in 2017; ophthalmic 0.5% and therapeutic-alternative pharyngitis notes remain on WHO eEML — kept `NULL` honestly. |
| `fosfomycin` | Fosfomycin | `J01XX01` | `NULL` | `NULL` | **Route-dependent** (Oral = Watch, not core EML; IV/injection = Reserve, complementary EML). AST tables omit route — kept `NULL` (same policy as `minocycline`). |
| `gentamicin` | Gentamicin | `J01GB03` | `access` | `true` | Core WHO EML essential medicine. |
| `linezolid` | Linezolid | `J01XX08` | `reserve` | `true` | MDR-TB and severe Gram-positive infections. |
| `nitrofurantoin` | Nitrofurantoin | `J01XE01` | `access` | `true` | Core WHO EML (first-choice acute lower UTI). |
| `teicoplanin` | Teicoplanin | `J01XA02` | `watch` | `false` | Tracked in AWaRe for monitoring (vancomycin is the primary EML glycopeptide). |

### C. Reused Pilot Antibiotics (`10` Unchanged — Still `pending_external_verification`)

`ampicillin`, `cefepime`, `cefotaxime`, `ciprofloxacin`, `colistin`, `ertapenem`, `imipenem`, `meropenem`, `piperacillin-tazobactam`, `trimethoprim-sulfamethoxazole` *(raw NARS-Net label `cotrimoxazole`)*. All remain `atc_code = NULL`, `aware_category = NULL`, `who_essential = NULL` and use `ON CONFLICT (code) DO NOTHING` so existing live pilot rows are never overwritten silently.

---

## 2. Offline Staged SQL Guarantees (`data/processed/narsnet_step2a_staged_import.sql`)

1. **Transaction & idempotency:** Single `BEGIN ... COMMIT` block; every `INSERT` uses `ON CONFLICT ... DO NOTHING`.
2. **References staged unpublished:** `1` country (`IND`), `1` data source (`narsnet`), `3` draft datasets (`2019`, `2020`, `2021`), `2` organisms, `20` antibiotics — all `is_published = false`.
3. **Observations staged unpublished:** Exactly `90` `INSERT INTO public.resistance_observations` statements (`36` + `24` + `30`), all `reported_measure_type = 'resistant'`, `data_quality_status = 'pending'`, `publication_eligible = false`, `is_published = false`.
4. **Section 7 safety assertions (fully alias-qualified with `ro.`, `d.`, `a.`):**
   - Total = `90` (`2019` = `36`, `2020` = `24`, `2021` = `30`)
   - `0` published, `0` `publication_eligible = true`, `0` non-`'pending'`
   - `0` non-`'resistant'` rows
   - `0` mismatches between `number_resistant`/`reported_resistance_pct` and `reported_numerator`/`reported_percentage`
   - `0` `2019` Nitrofurantoin rows (`v_quarantined_leaks = 0`)

---

## 3. Unresolved Metadata & Blockers

1. **`10` pilot-reused antibiotics** (`ampicillin`, `cefepime`, `cefotaxime`, `ciprofloxacin`, `colistin`, `ertapenem`, `imipenem`, `meropenem`, `piperacillin-tazobactam`, `trimethoprim-sulfamethoxazole`) still lack verified ATC / WHO AWaRe / EML metadata (`NULL`).
2. **WHO BPPL 2024 priority tiers** remain `NULL` for both `escherichia-coli` and `staphylococcus-aureus` pending explicit mapping check.
3. **Route-dependent / nuanced WHO fields** kept honestly `NULL`: `fosfomycin` (`aware_category`, `who_essential`) and `erythromycin` (`who_essential`).
4. **Source-report discrepancy unresolved:** The `2` quarantined `2019` `amr37.pdf` Table 6 Nitrofurantoin rows (`2,026/16,741` vs `2,042/16,741`) remain excluded pending NCDC errata.
5. **Live database & approval gates:** Execution of `narsnet_step2a_staged_import.sql` against live Supabase requires your explicit manual approval (and Gate G2 remains pending for Migration `0006`).

---

## 4. Validation & Build Results

- `npm run data:stage-step2a-sql -- --write-sql`: **PASS** (`90` staged, `2` quarantined excluded, `0` duplicates, `0` errors, `liveWritePerformed: false`)
- `npm run data:test-step2a-sql`: **5 / 5 PASS** (metadata integrity, row counts & polarity, negative injection checks, SQL determinism/assertions/disk parity, `--apply` refusal)
- Full existing data tests (`step2a`, `step1`, `india`, `043`, `pilot-2023`, `import-045`), `npm run lint`, `npm run typecheck`, and `npm run build` — verified in this Step 2A-SQL run (exact pass counts reported in completion summary).

---

## 5. Manual Execution Instructions (NOT Executed Yet)

Only when you explicitly decide to stage these `90` unpublished `% R` observations in Supabase:
1. Open **Supabase Dashboard → SQL Editor**.
2. Paste and review `data/processed/narsnet_step2a_staged_import.sql`.
3. Run it once; confirm the `NOTICE` reads: `OK: 90 NARS-Net Step 2A rows staged safely (unpublished, ineligible, pending, resistant-only).`
4. Keep all rows unpublished until Gate G2–G4 curation/publication workflow is approved.
