# AMR Sentinel — Real-Data Step 2C Report: Additional 2023 ICMR-AMRSN (`% S`) Dataset Verification

**Date:** 2026-12-31  
**Baseline Commit:** `f8ebaf4`  
**Scripts:** `scripts/data/verify_and_stage_step2c.mjs` (`npm run data:verify-step2c`), `scripts/data/step2c_2023_source_tables.mjs`  
**Tests:** `scripts/data/verify_and_stage_step2c.test.mjs` (`npm run data:test-step2c`)  
**Draft SQL:** `data/processed/step2c_2023_staged_import.sql` (**NOT executed live**)  
**Status:** **COMPLETE (Offline Verification & Staging Only) — Zero Live Supabase Writes; Zero Records Published; Migration `0006` Not Executed; Gate G2 Pending**

---

## Executive Summary

All **`612` target rows** from `data/raw/1725536060_annual_report_2023.pdf` (**`598`** `amr_rc_trends.csv` rows for `report_year = 2023` + **`14`** latest-edition `amr_trends.csv` MRSA rows) were cross-checked cell-by-cell against verbatim PDF text transcriptions of **Tables `3.10`, `3.11`, `7.3`, and `7.9`**.

- **Exact PDF cell match:** **`612 / 612`** (`0` transcription mismatches!).
- **Validated & staged offline (`step2c_validated.csv` & draft SQL):** **`551` susceptible (`% S`) observations**
  - `amr_rc_trends.csv` (`21` regional centres, `all_except_faeces_urine`): **`537`** rows (`Table 3.10`: `173`, `Table 3.11`: `172`, `Table 7.3`: `192`)
  - `amr_trends.csv` (national MRSA phenotype subset, `all_samples`, `2017–2023`): **`14`** rows (`Table 7.9`: `7` trimethoprim-sulfamethoxazole + `7` linezolid)
- **Quarantined (`step2c_quarantine.csv`):** **`61` rows** (all from `amr_rc_trends.csv` `2023`: `26` zero-denominator, `44` `pct_suppressed_in_source` [with overlap], and **`3` genuine PDF printing errors** where printed `%` is `0` despite positive counts).
- **Zero overlap & strict isolation:** `0` duplicate natural keys, `0` key overlap with the `164` already-staged 2023 pilot rows, **100%** `reported_measure_type = 'susceptible'`, **100%** `number_resistant = NULL` & `reported_resistance_pct = NULL`, **100%** `pending` / `publication_eligible = false` / `is_published = false`.

---

## 1. Per-Table Verification Matrix (`612` Total → `551` Validated + `61` Quarantined)

| Source CSV | Table Ref | Organism | PDF Page(s) | Printed Page(s) | Specimen Scope | Total | Validated | Quarantined |
| --- | --- | --- | :---: | :---: | --- | ---: | ---: | ---: |
| `amr_rc_trends.csv` | `Table 3.10` | *Escherichia coli* | `86–87` | `85–86` | `all_except_faeces_urine` | `189` | **`173`** | `16` |
| `amr_rc_trends.csv` | `Table 3.11` | *Klebsiella pneumoniae* | `88–89` | `87–88` | `all_except_faeces_urine` | `189` | **`172`** | `17` |
| `amr_rc_trends.csv` | `Table 7.3` | *Staphylococcus aureus* | `168–169` | `167–168` | `all_except_faeces_urine` | `220` | **`192`** | `28` |
| `amr_trends.csv` | `Table 7.9` | *S. aureus* (MRSA) | `175` | `174` | `all_samples` | `14` | **`14`** | `0` |
| **Total** | **4 Tables** | **4 Taxa (1 Subset)** | — | — | — | **`612`** | **`551`** | **`61`** |

*Note on `Table 7.9` (`2023` MRSA):* Matches `Table 7.1` (`N = 4,311`) verbatim; `Table 7.2` prints slightly different denominators (`cotrimoxazole N = 4,343`; `linezolid N = 4,312`), recorded in `source_footnote`.

### Notable Source-Report Errors Quarantined (`diff > 1.0 pp`)

| Record ID | Table | Region | Antibiotic | Printed in PDF | Discrepancy |
| --- | --- | :---: | --- | --- | --- |
| `S2C-RC-358` | `Table 3.11` | `RC7` | Levofloxacin | `1 / 16 (0)` | `6.25 pp` (computed `6.25%` vs printed `0%`) |
| `S2C-RC-498` | `Table 7.3` | `RC2` | Tigecycline | `2 / 3 (0)` | `66.67 pp` (computed `66.67%` vs printed `0%`) |
| `S2C-RC-529` | `Table 7.3` | `RC3` | Teicoplanin | `1 / 1 (0)` | `100.00 pp` (computed `100.0%` vs printed `0%`) |

### Validated Small-Sample Rows Flagged (`n < 30`)

- `S2C-RC-388` (`Table 7.3`, `RC1`, Tigecycline): `0 / 1 (0%)` — preserved & flagged.
- `S2C-RC-487` (`Table 7.3`, `RC19`, Tigecycline): `0 / 2 (0%)` — preserved & flagged.

---

## 2. Reference Metadata Verified (`2026-12-31`)

- **New phenotype subset organism (`data/processed/step2c_organisms_reference.csv`):**
  - `mrsa` (*Staphylococcus aureus* (MRSA)): `is_phenotype_subset = true`, `parent_organism_code = 'staphylococcus-aureus'` (NCBI txid `1280`), `ncbi_taxon_id = NULL` (prevents unique-index collision and double-counting with parent species).
- **4 new antibiotics (`data/processed/step2c_antibiotics_reference.csv`):**
  - `oxacillin`: `J01CF04`, `access`, `who_essential = NULL` (monitoring/alternative nuance)
  - `tetracycline`: `J01AA07`, `access`, `who_essential = NULL` (systemic vs ophthalmic ointment nuance)
  - `tigecycline`: `J01AA12`, `reserve`, `who_essential = false` (removed from core WHO EML in 2019)
  - `vancomycin`: `J01XA01`, `watch`, `who_essential = true` (parenteral systemic WHO EML)
- Reused `10` pilot antibiotics remain `NULL` (`pending_external_verification`) with `ON CONFLICT DO NOTHING` so existing live pilot rows are never silently overwritten.

---

## 3. Missing Source Reports Check (`data/raw/`)

| Report Year | Edition | Expected Filename | Present Locally? | Expected SHA-256 | Blocked Rows |
| :---: | :---: | --- | :---: | --- | --- |
| `2022` | 6th | `AMRSN_Annual_Report_2022.pdf` | **NO (Missing)** | `cf669d2a8193cdd28987f1e88b983c4474fbeb2ead08ca9352f831f39b272482` | `372` `amr_trends`, `209` `amr_rc_trends` |
| `2024` | 8th | `1763981012_icmramrsnannualreport2024.pdf` | **NO (Missing)** | `9a078ba24e7dc052a1bf4b0f623ab5ea3e5bad8d4787c584d96008b55d24d852` | `480` `amr_trends`, `558` `amr_rc_trends` |

Official URLs (recorded in `data/raw/rc_extraction_report.json`):
- 2022: `https://www.icmr.gov.in/icmrobject/custom_data/pdf/resource-guidelines/AMRSN_Annual_Report_2022.pdf`
- 2024: `https://www.icmr.gov.in/icmrobject/uploads/Report/1763981012_icmramrsnannualreport2024.pdf`

---

## 4. Checksums Verified Unchanged

| File | SHA-256 |
| --- | --- |
| `data/raw/amr_rc_trends.csv` | `9ab36d94b936dcfc1701b9c1579cf53f4582d1e303479209083ea46a39d2db4b` |
| `data/raw/amr_trends.csv` | `0bdf50c5e9b15d01961e1f1bc52beb2a37e00b911c4e3a142b7f6761270e9860` |
| `data/raw/1725536060_annual_report_2023.pdf` | `09c5afde7a7d1401d275993f60e97ae4b5f12630ba29497331429fa09430dbdc` |

---

## 5. Offline Artifacts Generated

- `scripts/data/step2c_2023_source_tables.mjs` (verbatim PDF transcriptions for Tables `3.10`, `3.11`, `7.3`, `7.9`)
- `scripts/data/verify_and_stage_step2c.mjs` (`npm run data:verify-step2c`; `--apply`/`--live` refused)
- `scripts/data/verify_and_stage_step2c.test.mjs` (`npm run data:test-step2c`, `5/5` PASS)
- `data/processed/step2c_organisms_reference.csv` (`4` taxa incl. `mrsa` hierarchy)
- `data/processed/step2c_antibiotics_reference.csv` (`19` antibiotics)
- `data/processed/step2c_validated.csv` (`551` `% S` rows)
- `data/processed/step2c_quarantine.csv` (`61` excluded rows)
- `data/processed/step2c_summary.json` (deterministic counts, hashes, missing-report tracker)
- `data/processed/step2c_2023_staged_import.sql` (`BEGIN ... COMMIT`, `ON CONFLICT DO NOTHING`, `ro.`-qualified assertions, `0` live writes)

---

## 6. Remaining Blockers & Next Recommended Step

1. **Missing PDFs:** Placing `AMRSN_Annual_Report_2022.pdf` and `1763981012_icmramrsnannualreport2024.pdf` into `data/raw/` unlocks verification for the remaining `1,619` multi-edition ICMR-AMRSN rows (`852` national + `767` regional centres).
2. **Staged totals awaiting your manual live approval:**
   - Live Supabase (already staged, unpublished): **`164`** pilot 2023 rows (`160` S + `4` I)
   - Offline draft SQL ready (`narsnet_step2a_staged_import.sql`): **`90`** NARS-Net rows (`% R`)
   - Offline draft SQL ready (`step2c_2023_staged_import.sql`): **`551`** 2023 ICMR-AMRSN rows (`% S`)
   - **Combined verified unpublished pool ready for staging:** **`805` observations** (`90` R + `711` S + `4` I).
3. **Governance gates unchanged:** Gate **G2** (Migration `0006` + `verify_migration_0006.sql`), Gate **G3** (private admin bootstrap), and Gate **G4** (human verification & publishing) remain pending.
