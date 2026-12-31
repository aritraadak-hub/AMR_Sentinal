# AMR Sentinel — Step 1 Report: Offline Audit of 7 Remaining Raw CSV Datasets

**Date:** 2026-12-31  
**Baseline Commit:** `7d1464d`  
**Script:** `scripts/data/audit_raw_csvs_step1.mjs` (`npm run data:audit-step1`)  
**Summary JSON:** `data/processed/step1_raw_csv_audit_summary.json`  
**Status:** **COMPLETE (Offline Audit Only) — Zero Raw Files Modified; Zero Live Supabase Writes; Zero Records Published**

---

## Executive Summary

All **7 remaining unaudited raw CSV datasets** (**`4,431` total rows**) plus their paired JSON arrays and extraction reports were audited deterministically using an RFC 4180 CSV parser.

- **Ready candidates (`ready_candidate`):** **`643` rows** *(explicit polarity, valid counts, discrepancy `<= 0.25 pp`, unique keys, zero corruption flags, and matching PDF present locally in `data/raw/`)* — **NOT imported or published yet**.
  - `amr_rc_trends.csv`: **`537`** (`susceptible`, `2023` PDF local)
  - `narsnet_trends.csv`: **`92`** (**`resistant` — your first clean `% R` real-data candidates!**, all 9 NARS-Net PDFs local)
  - `amr_trends.csv`: **`14`** (`susceptible`, latest edition from local `2023` PDF)
- **Needs source verification (`needs_source_verification`):** **`2,629` rows** *(primarily missing local 2022/2024 PDFs, `numerator_not_printed_in_source`, suppressed `%`, minor rounding diffs `0.25–1.0 pp`, or missing provenance)*.
- **Quarantined (`quarantined`):** **`1,159` rows** *(superseded multi-edition duplicates, `corrupt_in_source`, zero denominators, diffs `> 1.0 pp`, missing year/denominator/provenance, or conflicting duplicate keys)*.

---

## 1. Per-Dataset Audit Table (`4,431` Total Rows)

| Raw CSV | Total Rows | Measure Polarity | Paired JSON | Local PDF Match | Ready Candidate | Needs Verification | Quarantined |
| --- | ---: | --- | ---: | ---: | ---: | ---: | ---: |
| `amr_trends.csv` | `1,286` | `susceptible` (S) | `1,286` | `434 / 1,286` | **`14`** | `479` | `793` |
| `amr_rc_trends.csv` | `1,365` | `susceptible` (S) | `1,365` | `598 / 1,365` | **`537`** | `762` | `66` |
| `narsnet_trends.csv` | `649` | **`resistant` (R)** | `649` | **`649 / 649`** | **`92`** | `541` | `16` |
| `amr_data_geocoded.csv` | `840` | `resistant` *(no citation)* | — | `0 / 840` | **`0`** | `833` | `7` |
| `amr_data_real.csv` | `157` | `resistant` *(no yr/N/src)* | — | `0 / 157` | **`0`** | `0` | `157` |
| `consolidated_amr_its_data.csv` | `120` | `resistant` *(no N/src)* | — | `0 / 120` | **`0`** | `0` | `120` |
| `hospital_locations.csv` | `14` | Reference geocoding only | — | `0 / 14` | **`0`** | `14` | `0` |
| **Total** | **`4,431`** | — | — | — | **`643`** | **`2,629`** | **`1,159`** |

*Row-accounting invariant:* `643 + 2,629 + 1,159 = 4,431` exact.

---

## 2. Key Scientific & Quality Findings

1. **`narsnet_trends.csv` (`649` rows, `resistant` — highest-priority `% R` dataset):**
   - **All 9 referenced NARS-Net PDFs (`amr30.pdf`, `amr301.pdf`, `amr32.pdf`, `amr34.pdf`, `amr35.pdf`, `amr36.pdf`, `amr37.pdf`, `amr38.pdf`, `amr39.pdf`) are already stored locally in `data/raw/`!**
   - **`92` rows** have both counts, agree within `<= 0.25 pp`, zero corruption flags, and local PDF provenance.
   - **`458` rows** have `numerator_not_printed_in_source` (printed `%` and CI only — usable in a future `%`-only import rule if you explicitly approve, **never** back-calculated unless flagged as derived!).
   - **`15` rows** match `narsnet_extraction_report.json`'s hand-read `corrupt_in_source` blocks (2021 `Table 6` Blood sub-column including *meropenem* `981 / 854`, plus 2 Urine cells repeating denominator as numerator) — **strictly quarantined**.
   - **`83` rows** have rounding/count diffs `0.25–1.0 pp`; **`13` rows** `> 1.0 pp` (quarantined); **`2` rows** suppressed `%`.
   - `326` rows carry `panel_changed` flags (document as surveillance caveat).

2. **`amr_rc_trends.csv` (`1,365` rows, `susceptible` — regional centres):**
   - Zero duplicate natural keys!
   - **`537` rows** from `1725536060_annual_report_2023.pdf` are **`ready_candidate`** (local PDF present, valid counts, zero discrepancy `> 0.25 pp`).
   - **`762` rows** need verification: `666` reference missing local PDFs (`amrsn_annual_report_2022.pdf`: `209` rows; `1763981012_icmramrsnannualreport2024.pdf`: `558` rows) and `145` have suppressed `%` in source.
   - **`66` rows** quarantined: `63` zero-denominator rows + `3` discrepancies `> 1.0 pp`.
   - `778` rows carry `panel_changed` flags; `116` rows have `n < 30`.

3. **`amr_trends.csv` (`1,286` rows, `susceptible` — national multi-edition):**
   - `432` duplicate natural-key groups (`1,224` rows) caused by **overlapping report editions** (`2022`: `372`, `2023`: `434`, `2024`: `480`). Zero duplicates *within* any single edition!
   - **`792` rows** classified as `quarantined` solely because they are superseded by a newer report edition (plus `3` zero-denominator, `2` diff `> 1.0 pp`).
   - Most latest-edition rows (`468`) point to `1763981012_icmramrsnannualreport2024.pdf`, which is **not** saved locally in `data/raw/`. Adding the 2022 & 2024 PDFs would unlock verification for both `amr_trends.csv` and `amr_rc_trends.csv`!

4. **Unsourced / Incomplete Legacy CSVs (Do NOT Import As-Is):**
   - **`amr_data_geocoded.csv` (`840` rows):** Valid coordinates and counts, zero duplicates, **but zero source PDF/table/URL** plus `153` minor diffs (`0.25–1.0 pp`) and `7` diffs `> 1.0 pp`. Must trace back to original source reports before staging.
   - **`amr_data_real.csv` (`157` rows):** **100% quarantined** — missing surveillance year, missing denominator, missing source provenance.
   - **`consolidated_amr_its_data.csv` (`120` rows):** **100% quarantined** — missing denominator, missing source provenance, and **`31` conflicting duplicate groups (`81` rows)** (e.g., 3 different `% R` values for `2024 E. coli Piperacillin-tazobactam`).
   - **`hospital_locations.csv` (`14` rows):** Geocoding coordinate reference table only (NOT surveillance observations); keep separate from observation imports and verify coordinates against official sources.

---

## 3. Automated Validation Results

| Check | Result |
| --- | :---: |
| `npm run data:audit-step1` | **PASS** (`4,431` rows accounted for, SHA-256 recorded for all 7 files) |
| `npm run data:test-step1` | **4 / 4 PASS** (RFC 4180 parser, row accounting, deterministic JSON match, quarantine guards) |
| Raw file integrity | **Unchanged** (zero writes to `data/raw/` or live Supabase) |
| Polarity integrity | **Strictly preserved** (`S` never converted to `R`) |

---

## 4. Exact Next Steps Recommended (Your Choice)

1. **Quickest real `% R` data win (Step 2A — offline staged prep):** Prepare a staged import + dry-run validator for the **`92` clean `% R` `narsnet_trends.csv` candidates** (and decide whether the `458` `%`-only printed NARS-Net rows with `ci_low`/`ci_high` should also be verified from the local `amr30`–`amr39` PDFs!).
2. **Unlock `1,000+` ICMR-AMRSN `% S` rows:** If you have `AMRSN_Annual_Report_2022.pdf` and `1763981012_icmramrsnannualreport2024.pdf`, place them inside `data/raw/` so those `2022`/`2024` rows can be verified locally against source PDFs.
3. **Wire the read-only live data loader (Step 2B):** Keep `DEMO_OBSERVATIONS` isolated and connect `published_surveillance_observations` → `adaptPublishedObservations()` so the moment Gate G2–G4 publish approved rows, real data appears automatically in `/dashboard`, `/explorer`, `/trends`, and `/map`.
4. **Ignore/leave quarantined:** `amr_data_real.csv` (`157`) and `consolidated_amr_its_data.csv` (`120`), and keep the 4 patient-level `.dta` files strictly excluded from aggregate public tables.
