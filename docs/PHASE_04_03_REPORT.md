# AMR Sentinel — Phase 04.3 Report: Scientific Data Validation

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 04.3 — Scientific Data Validation  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Completion Status:** **COMPLETE — Critical Scientific Defect Identified; Live Import BLOCKED Until Source Re-Extraction & Schema Update**

---

## Executive Summary

**CRITICAL FINDING:** Direct verification against the available original source report (`data/raw/1725536060_annual_report_2023.pdf`, 244 pages) combined with cross-year biological plausibility checks across 2017–2024 proves that **`data/raw/amr_india_master_2017_2024.csv` contains systemic measure-polarity inversion (`% Susceptible` and `% Intermediate` stored inside `n_resistant` / `pct_resistant`) alongside row/column shifts, overwritten surveillance years, and dropped specimen metadata.**

Consequently, **0 of 9,289 rows** from the upstream master extract are safe to import directly into `public.resistance_observations` as verified resistance percentages (`% R`). All **`9,289`** rows have been deterministically quarantined in `data/processed/amr_india_quarantine.csv` with `publication_eligible = false` and `is_published = false`, and **no live Supabase database writes were performed**.

---

## 1. Local Source PDF Availability

Only **1 of the 8** ICMR-AMRSN annual report PDFs referenced by `amr_india_master_2017_2024.csv` is present locally in `data/raw/`:

| Source PDF | Present Locally | Rows | Phase 04.2 Clean | Phase 04.2 Review |
| --- | :---: | ---: | ---: | ---: |
| `1725536060_annual_report_2023.pdf` | **Yes** | `1,905` | `177` | `1,728` |
| `1763981012_icmramrsnannualreport2024.pdf` | No | `1,850` | `312` | `1,538` |
| `AMRSN_Annual_Report_2022.pdf` | No | `1,499` | `172` | `1,327` |
| `Final_AMRSN_Annual_Report_2019_29072020.pdf` | No | `1,279` | `136` | `1,143` |
| `AMR_Annual_Report_2021.pdf` | No | `1,124` | `145` | `979` |
| `AMRSN_annual_report_2020_1.pdf` | No | `1,060` | `247` | `813` |
| `1720315291_annual_report_amr_jan2017-18.pdf` | No | `472` | `0` | `472` |
| `AMRSN_Annual_Report_2018_0.pdf` | No | `100` | `9` | `91` |
| **Total** | **1 / 8** | **`9,289`** | **`1,198`** | **`8,091`** |

*Raw dataset immutability verified:* `data/raw/amr_india_master_2017_2024.csv` SHA-256 remains `d12e4a5af60be1ef7b216330ecdaef81fdf3d4fd4681f9964f973d0906e4a80f`.

---

## 2. Audit of the 1,198 Phase 04.2 Clean Candidate Records

Although all `1,198` rows passed Phase 04.2 structural and PostgreSQL-constraint checks, scientific auditing revealed fatal content issues:

### A. Verbatim PDF Verification (`1725536060_annual_report_2023.pdf` — `177` clean candidates)
Direct visual and text inspection of PDF pages `63`, `67`, `73`, `79`, `81`, `114`, `117`, `132`, and `133` confirmed that **every audited table reports `% Susceptibility` (or `% Intermediate` for Colistin)**, NOT `% Resistance`:

| Finding | CSV Row | PDF Page (Printed) | Source Table | CSV Stored As (`% R`) | Actual PDF Truth | Defect Codes |
| --- | ---: | --- | --- | --- | --- | --- |
| `PDF2023-003` | `6051` | `79` (`78`) | Table 3.3 (*K. pneumoniae*) | Cefotaxime `1119/6479` (`17.3%`) | `17.3%` **Susceptible** | `MEASURE_INVERSION_S_AS_R` |
| `PDF2023-004` | `6524` | `114` (`113`) | Table 4.1 (*A. baumannii*) | Meropenem Ward `491/3654` (`13.4%`) | `13.4%` **Susceptible** | `MEASURE_INVERSION_S_AS_R` |
| `PDF2023-005` | `6527` | `114` (`113`) | Table 4.1 (*A. baumannii*) | Colistin Ward `2385/2416` (`98.7%`) | `98.7%` **Intermediate** | `MEASURE_INVERSION_I_AS_R` |
| `PDF2023-006` | `6632` | `117` (`116`) | Table 4.4 (*P. aeruginosa*) | Colistin Ward `1351/1407` (`96.0%`) | `96.0%` **Intermediate** | `MEASURE_INVERSION_I_AS_R` |
| `PDF2023-007` | `6790` | `132` (`131`) | Table 5.1 (*Salmonella*, blood) | `Salmonella spp.` Ceftriaxone `96.8%` | *S. Typhi* `640/661` (`96.8%` **S**, blood) | `MEASURE_INVERSION_S_AS_R;DROPPED_COUNTS;DROPPED_SPECIMEN;ORGANISM_GENERALIZED` |
| `PDF2023-008` | `6794` | `132` (`131`) | Table 5.1 (*Salmonella*, blood) | `Salmonella spp.` Ciprofloxacin `2.1%` | *S. Typhi* `14/674` (`2.1%` **S**, blood) | `MEASURE_INVERSION_S_AS_R;DROPPED_COUNTS;DROPPED_SPECIMEN;ORGANISM_GENERALIZED` |
| `PDF2023-009` | `6797` | `132` (`131`) | Table 5.1 (*Salmonella*, blood) | `Salmonella spp.` Levofloxacin `6.9%` | *S. Paratyphi A* Levofloxacin `4/19` (`-`); **`6.9%` is Ciprofloxacin S%** | `MEASURE_INVERSION_S_AS_R;PCT_ROW_SHIFT;DROPPED_COUNTS;DROPPED_SPECIMEN;ORGANISM_GENERALIZED` |
| `PDF2023-010` | `6814` | `133` (`132`) | Table 5.2 (*S. Typhi*, blood) | Ampicillin National `222/233` (`95.98%`) | **Cefixime, North** `222/233` (`95.3%` **S**, blood) | `MEASURE_INVERSION_S_AS_R;DRUG_ROW_SHIFT;REGION_COLUMN_SHIFT;DROPPED_SPECIMEN` |
| `PDF2023-011` | `6833` | `133` (`132`) | Table 5.2 (*S. Typhi*, blood) | Ciprofloxacin National `10/47` (`21.28%`) | **Levofloxacin, North** `10/47` (`21.3%` **S**, blood) | `MEASURE_INVERSION_S_AS_R;DRUG_ROW_SHIFT;REGION_COLUMN_SHIFT;DROPPED_SPECIMEN` |
| `PDF2023-012` | `6836` | `133` (`132`) | Table 5.2 (*S. Typhi*, blood) | Ciprofloxacin North `0/7` (`0.0%`) | **Levofloxacin, Central** `0/7` (`-`, blood) | `MEASURE_INVERSION_S_AS_R;DRUG_ROW_SHIFT;REGION_COLUMN_SHIFT;DROPPED_SPECIMEN` |

Full evidence (13 findings including p. 67 `Table 2.14` and p. 81 `Table 3.6`) is stored in `data/processed/pdf_audit_2023_findings.csv`.

### B. Systemic Cross-Year Proof (`2017-18` through `2024`)
Median `pct_resistant` values in the raw master CSV confirm widespread polarity inversion **and** mixed polarity across years:

| Organism + Antibiotic | `2017-18` | `2018` | `2019` | `2020` | `2021` | `2022` | `2023` | `2024` | Interpretation |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| *S. aureus* + Vancomycin | **`0.0%`** | — | `100.0%` | `100.0%` | `100.0%` | `100.0%` | `100.0%` | `100.0%` | `2017-18` = R; `2019–2024` = **S** |
| *S. aureus* + Linezolid | — | — | `98.7%` | `99.5%` | `99.5%` | `98.7%` | `99.4%` | `99.2%` | **`% S`** stored as R |
| Colistin (all GNRs) | `30.0%` | — | `67.1%` | `93.3%` | `95.3%` | `96.8%` | `95.8%` | `96.9%` | Mixed in `2019`; **`% I`** (CLSI) in `2020–2024` |
| *E. coli* + Meropenem | — | — | `82.0%` | `73.2%` | `79.2%` | `68.8%` | `72.5%` | `69.8%` | **`% S`** stored as R |
| *S. Typhi* + Ceftriaxone | — | `98.0%` | `97.9%` | `99.3%` | — | `92.7%` | `97.2%` | `96.0%` | **`% S`** stored as R |
| *S. Typhi* + Chloramphenicol | — | `96.5%` | `95.4%` | `97.3%` | — | `95.0%` | `97.5%` | `95.4%` | **`% S`** stored as R |
| *S. Typhi* + Ciprofloxacin | — | `9.5%` | `7.2%` | `4.9%` | — | `3.0%` | `8.6%` | `1.2%` | **`% S`** stored as R |

**Why we did NOT auto-invert (`100 - pct`):**
1. `% R + % I + % S = 100%`, so `100 - % S` is **`% Non-Susceptible`**, NOT strictly `% Resistant`.
2. Colistin reports **`% Intermediate`**, not `% Susceptible`.
3. `2017-18` and `2019` show **mixed polarity** across tables.
4. Row/column shifts (verified on PDF pp. 67, 132, 133) corrupt drug, stratum, and organism bindings independently of polarity.

### C. Additional Subtle Risks Found Inside the `1,198` Phase 04.2 Clean Candidates
- `organism_notes_mismatch`: `18` rows (e.g., row `4390` `Shigella` with note `Salmonella Typhimurium Faecal`; rows `6786–6798` `Salmonella spp.` with note `Salmonella Typhi`)
- `non_canonical_stratified_by`: `87` rows (including truncated OCR labels like `Year -`, `ear-2018`, `E.`, `Staphylococcu`)
- `mrsa_mssa_phenotype_subsets`: `52` rows (`MRSA`: `19`, `MSSA`: `33` — must not be double-counted with `S. aureus`)
- `specimen_code_in_notes`: `28` rows (e.g., `LRT`, `MA`, `Faeces`)
- `small_denominator_lt_30`: `14` rows
- `ambiguous_staph`: `9` rows
- `rounding_diff_0_5_to_1pp`: `5` rows
- `geo_subnational_in_notes`: `3` rows (`North` rows `6804`/`6836`, `Central` row `8629`)

---

## 3. Classification of All 9,289 Rows (Primary Root Cause)

Mutually exclusive classification across the entire raw dataset (`1,198` Phase 04.2 clean + `8,091` Phase 04.2 flagged = **`9,289`**):

| Primary Root Cause | Row Count | Share |
| --- | ---: | ---: |
| `db_natural_key_collision_only` | `2,248` | `24.20%` |
| `year_conflict_multiyear_table` | `1,921` | `20.68%` |
| `measure_polarity_unverified_or_inverted` *(Phase 04.2 clean candidates)* | `1,198` | `12.90%` |
| `missing_organism` | `899` | `9.68%` |
| `table_header_extraction_artifact` (`Unnamed:` / truncated `Year-`) | `838` | `9.02%` |
| `percentage_discrepancy_gt_1pp` | `614` | `6.61%` |
| `duplicate_key_conflicting_values` | `517` | `5.57%` |
| `multi_year_period_2017_18` | `340` | `3.66%` |
| `inferred_counts_not_observed` | `214` | `2.30%` |
| `incomplete_count_pair` | `170` | `1.83%` |
| `non_integer_count_extraction_error` | `148` | `1.59%` |
| `zero_denominator_unusable` | `89` | `0.96%` |
| `resistant_exceeds_tested` | `58` | `0.62%` |
| `exact_duplicate_row` | `19` | `0.20%` |
| `invalid_numeric_or_pct_range` | `16` | `0.17%` |
| **Total** | **`9,289`** | **`100.00%`** |

### Phase 04.3 Disposition Summary
| Status | Count |
| --- | ---: |
| `quarantined_structural_and_polarity_risk` | `7,859` |
| `quarantined_susceptibility_polarity_risk` | `1,081` |
| `quarantined_pdf_verified_defect` | `330` |
| `quarantined_exact_duplicate` | `19` |
| **`amr_india_validated_ready.csv`** | **`0`** |

### Recoverability Tier Summary
| Tier | Count |
| --- | ---: |
| `requires_missing_source_pdf` (7 reports absent from `data/raw/`) | `7,365` |
| `requires_reextraction_from_local_pdf` (`1725536060_annual_report_2023.pdf`) | `1,905` |
| `exclude_duplicate` | `19` |

### Measure Polarity Classification
| Classification | Count |
| --- | ---: |
| `suspected_susceptible_inversion` | `8,197` |
| `mixed_or_unclear_2017_18` | `472` |
| `confirmed_susceptible_in_pdf` | `307` |
| `suspected_intermediate_clsi` | `290` |
| `confirmed_intermediate_in_pdf` | `23` |

---

## 4. Root-Cause Confirmation of Year Conflicts & Discrepancies

- **Year conflicts (`2,345` flagged / `1,921` primary root cause):** Confirmed verbatim on `1725536060_annual_report_2023.pdf` p. 81 (`Table 3.6: Yearly susceptibility trend of E. coli isolated from all samples (except faeces and urine)`). The table has 7 columns (`Year-2017`–`Year-2023`), and the upstream extractor stamped the report publication year (`2023`) onto all columns.
- **Percentage discrepancies (`1,088` raw / `614` primary root cause):** Confirmed verbatim on PDF p. 67 (`Table 2.14: % Susceptibility of Enterococcus faecalis isolates from urine`, rows `5707`–`5708`). Row-shifted percentage extraction combined with dropped drug labels and shifted column headers (`Unnamed: 2` = `OPD`, `Enterococcus faecalis` = `Ward`, `Unnamed: 4` = `ICU`) created massive discrepancies.
- **Duplicate natural keys (`2,248` primary root cause):** Caused by unparsed sub-strata (`North`, `South`, `West`, `Central`, `LRT`, organism names, and retrospective `Year-YYYY` columns) omitted from the database uniqueness key.

---

## 5. Proposed Database Schema Improvements (NOT Applied)

Before importing any cleanly re-extracted ICMR-AMRSN data in a future phase, the schema should be extended via an approved migration:

1. **Explicit Measure Polarity & Reported Metrics (CRITICAL):**
   - `reported_measure_type text NOT NULL DEFAULT 'resistant' CHECK (reported_measure_type IN ('resistant', 'susceptible', 'intermediate', 'non_susceptible'))`
   - `number_non_susceptible integer NULL CHECK (number_non_susceptible IS NULL OR number_non_susceptible >= 0)`
   - Keep `resistance_percentage` **strictly `NULL`** when only `% S` or `% I` is reported (never conflate `% S` or `% I` with `% R`), and add optional `reported_susceptibility_pct` / `reported_intermediate_pct` or a normalized `reported_pct` + `reported_numerator` pair.
2. **Multi-Year Period Support (for `2017-18`):**
   - `period_start_year smallint NULL`, `period_end_year smallint NULL`, `period_label text NULL` (preserving `2017-18` explicitly without coercing to a single year).
3. **Subnational & Stratification Uniqueness Support:**
   - `subnational_region text NULL` (e.g., `north`, `south`, `east`, `west`, `central`)
   - `stratification_label text NULL`
   - Include both (coalesced) in `uidx_resistance_observations_natural_key`.
4. **Specimen Scope Fidelity:**
   - Support structured specimen scopes such as `all_except_faeces_urine`, `pus_exudate`, `lrt`, `blood`, `urine`, `csf`, `faeces`.
5. **Taxonomic / Phenotype Hierarchy (`public.organisms`):**
   - `is_phenotype_subset boolean NOT NULL DEFAULT false`
   - `parent_organism_id uuid NULL REFERENCES public.organisms(id) ON DELETE RESTRICT` (so `MRSA`/`MSSA` link to `S. aureus` and are never double-counted).
6. **Table-Level Provenance:**
   - `source_table_ref text NULL` (e.g., `Table 5.1`), `printed_page text NULL`, `extraction_method text NULL` (`manual_verified`, `pdf_table_verified`, `automated_unverified`).

---

## 6. Generated Files & Scripts

| File | Description | Rows |
| --- | --- | ---: |
| `scripts/data/validate_phase043.mjs` | Deterministic Phase 04.3 validation & quarantine script | — |
| `scripts/data/validate_phase043.test.mjs` | Automated integrity, immutability & determinism tests | — |
| `data/processed/amr_india_validated_ready.csv` | Import-ready verified `% R` records | **`0`** |
| `data/processed/amr_india_quarantine.csv` | Full quarantined dataset with exact root cause & polarity tags | **`9,289`** |
| `data/processed/pdf_audit_2023_findings.csv` | Verbatim visual/text evidence from 2023 source PDF | **`13`** |
| `docs/PHASE_04_03_REPORT.md` | This report | — |

Modified: `package.json` (added `data:validate-043`, `data:test-043`), `docs/BUILD_STATUS.md`.  
**Unchanged:** `data/raw/*` (including `.dta` files — untouched), Phase 04.2 CSVs, `.env.local`, Supabase live database, and all Phase 1–3 UI/server code.

---

## 7. Validation & Verification Results

| Check | Command | Exit Code | Result |
| --- | --- | ---: | --- |
| Phase 04.3 validator | `npm run data:validate-043` | `0` | `0` ready + `9,289` quarantined (`13` PDF findings) |
| Phase 04.2 tests | `npm run data:test-india` | `0` | **5/5 passed** |
| Phase 04.3 tests | `npm run data:test-043` | `0` | **5/5 passed** (raw SHA-256 unchanged, determinism, full accounting, zero published/verified rows, exact PDF findings & local PDF match) |
| ESLint | `npm run lint` | `0` | **0 errors, 0 warnings** |
| TypeScript | `npm run typecheck` | `0` | **0 errors** |
| Production Build | `npm run build` | `0` | **11 static routes + dynamic `/api/health/database`** |

---

## 8. Recommended Path Forward (Do NOT Import Yet)

1. **Approve the schema enhancement migration** adding `reported_measure_type`, `period_start_year`/`period_end_year`, `subnational_region`, `stratification_label`, `is_phenotype_subset`, and `source_table_ref`.
2. **Acquire the 7 missing ICMR-AMRSN annual report PDFs** (`2017-18`, `2018`, `2019`, `2020`, `2021`, `2022`, `2024`) into `data/raw/`.
3. **Re-extract verified tables directly from the original PDFs** (starting with `1725536060_annual_report_2023.pdf`, which is already local!), preserving exact `% S` / `% I` / `% R` polarity, specimen caption, stratum, counts, and actual data year — never reusing the corrupted `amr_india_master_2017_2024.csv`.
4. **Only after clean re-extraction & manual spot-checking**, proceed to **live database import**.

---

**Phase 04.3 Status:** Complete, tested, and ready to commit/push. No live database writes were performed. Work is **STOPPED** awaiting your explicit approval.
