# AMR Sentinel — Phase 04.2 Report: Data Cleaning and Standardization

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 04.2 — Data Cleaning and Standardization  
**Date:** 2026-12-30  
**Workspace:** `c:\Users\Win10\Desktop\Anti-Microbial Resistance`  
**Completion Status:** **COMPLETE — Ready for Review; STOPPED Before Phase 04.3**

---

## 1. Dataset Overview

**Raw source file (unmodified):** `data/raw/amr_india_master_2017_2024.csv`  
- **Size:** `1,379,873` bytes  
- **SHA-256:** `d12e4a5af60be1ef7b216330ecdaef81fdf3d4fd4681f9964f973d0906e4a80f`  
- **Columns (`15`):** `year`, `organism`, `antimicrobial`, `specimen_type`, `geography_level`, `geography_name`, `time_unit`, `time_period`, `n_tested`, `n_resistant`, `pct_resistant`, `interpretation_standard`, `source_pdf`, `source_page`, `notes`  
- **Data rows:** `9,289` (all rows have exactly `15` fields)  
- **Geography:** `100%` national-level `India` (`9,289` rows)  
- **Time unit:** `100%` `annual` (`year` equals `time_period` on all `9,289` rows)  
- **Year distribution:** `2023` (`1,905`), `2024` (`1,850`), `2022` (`1,499`), `2019` (`1,279`), `2021` (`1,124`), `2020` (`1,060`), `2017-18` (`472`), `2018` (`100`)  
- **Organism labels:** `23` non-empty unique labels + `1` blank label (`902` missing rows) = `24` distinct values total  
- **Antimicrobial labels:** `24` non-empty unique labels (`0` missing)  
- **Source PDFs (`8` ICMR-AMRSN annual reports):**
  1. `1720315291_annual_report_amr_jan2017-18.pdf` (`472` rows)
  2. `AMRSN_Annual_Report_2018_0.pdf` (`100` rows)
  3. `Final_AMRSN_Annual_Report_2019_29072020.pdf` (`1,279` rows)
  4. `AMRSN_annual_report_2020_1.pdf` (`1,060` rows)
  5. `AMR_Annual_Report_2021.pdf` (`1,124` rows)
  6. `AMRSN_Annual_Report_2022.pdf` (`1,499` rows)
  7. `1725536060_annual_report_2023.pdf` (`1,905` rows)
  8. `1763981012_icmramrsnannualreport2024.pdf` (`1,850` rows)

*Note: All source PDF filenames and integer page numbers (`NON_INT_SOURCE_PAGES = 0`) are present on 100% of rows.*

---

## 2. Validation Methodology

Implemented in a reusable, zero-dependency, deterministic ESM script: `scripts/data/clean_amr_india.mjs` (`npm run data:clean-india`).

1. **Strict RFC 4180 CSV parsing** (handles quoted fields, escaped quotes, embedded commas/newlines, and optional UTF-8 BOM).
2. **Header & structural verification** (exact 15 expected columns on every row).
3. **Three-pass validation & classification:**
   - **Pass 1:** Build exact 15-column duplicate counts and duplicate-key signatures `(year, organism, antimicrobial, specimen_type, source_pdf, source_page, notes)`.
   - **Pass 2:** Validate year formats, `notes` extraction artifacts and year conflicts, organism/antimicrobial/specimen mappings, integer count validity, range bounds, percentage consistency (`|calc - reported|`), zero-tested contradictions, exact/key duplicates, and susceptibility keyword risks.
   - **Pass 3:** Detect PostgreSQL natural-key collisions (`uidx_resistance_observations_natural_key`) among otherwise clean rows so `amr_india_master_cleaned.csv` contains **zero** duplicate DB keys.
4. **Disposition separation:**
   - `clean_candidate`: zero blocking flags, unique natural key, satisfies all Phase 3 PostgreSQL constraints.
   - `review_required`: one or more blocking flags; preserved intact with full raw traceability for manual inspection.
5. **No fabrication & no auto-publication:**
   - Missing counts/percentages remain empty strings (mapped to SQL `NULL`), never `0`.
   - Original `pct_resistant`, `source_pdf`, `source_page`, and `notes` are preserved verbatim.
   - Every output record has `data_quality_status = pending` and `is_published = false`.

---

## 3. Record Accounting Summary

| Category | Row Count | Share |
| --- | ---: | ---: |
| **Original raw rows** | `9,289` | `100.00%` |
| **Clean candidates (`amr_india_master_cleaned.csv`)** | **`1,198`** | **`12.90%`** |
| **Flagged for review (`amr_india_master_review.csv`)** | **`8,091`** | **`87.10%`** |
| **Unaccounted / dropped rows** | **`0`** | **`0.00%`** |

### Breakdown of `1,198` Clean Candidate Rows
- **By year:** `2024` (`312`), `2020` (`247`), `2023` (`177`), `2022` (`172`), `2021` (`145`), `2019` (`136`), `2018` (`9`) — `2017-18` excluded pending period policy decision.
- **Counts vs. percentage-only:** `561` rows with valid integer `number_tested > 0` and `number_resistant`; `637` rows with `reported_resistance_pct` only (counts preserved as empty/`NULL`).
- **Specimen populated:** `253` rows (remaining `945` preserved as empty/`NULL`).
- **Breakpoint standard populated (`CLSI`):** `51` rows (remaining `1,147` preserved as empty/`NULL`).
- **Care setting:** `(empty)` (`499`), `all` (`234`), `ward` (`167`), `icu` (`156`), `opd` (`142`).
- **Unique DB natural keys:** `1,198` (0 collisions).

---

## 4. Blocking & Warning Flags Summary

### Blocking Flags (Route Row to `amr_india_master_review.csv`)

| Flag | Count | Notes |
| --- | ---: | --- |
| `YEAR_NOTES_CONFLICT` | `2,345` | `notes` states `Year-YYYY` or `Year YYYY` differing from `year` column (retrospective multi-year tables inside annual reports) |
| `DB_NATURAL_KEY_COLLISION` | `2,248` | Otherwise-clean rows that collide on `uidx_resistance_observations_natural_key` due to unparsed sub-strata in `notes` |
| `PCT_DISCREPANCY_GT_1PP` | `1,000` | `|calc - reported| > 1.0` pp among valid integer counts (`number_tested > 0`, `0 <= nr <= nt`) |
| `MISSING_ORGANISM` | `902` | Empty `organism` — violates `organism_id NOT NULL` FK |
| `DUPLICATE_KEY_CONFLICT` | `781` | Same `(year, organism, antimicrobial, specimen_type, source_pdf, source_page, notes)` with conflicting numeric values |
| `UNNAMED_ARTIFACT_IN_NOTES` | `731` | Contains pandas/table extraction artifact `Unnamed: N` |
| `MULTI_YEAR_PERIOD` | `472` | `year = "2017-18"` — preserved verbatim; not coerced to a single year |
| `COUNTS_INFERRED_IN_NOTES` | `444` | Source `notes` marks counts as inferred rather than directly reported |
| `INCOMPLETE_YEAR_LABEL_IN_NOTES` | `283` | Truncated labels such as `Year-` or `Year-.1` |
| `RESISTANT_EXCEEDS_TESTED` | `207` | `n_resistant > n_tested` (impossible count pair) |
| `RESISTANT_WITHOUT_TESTED` | `206` | `n_resistant` present while `n_tested` is missing |
| `NON_INTEGER_COUNT` | `160` | Non-integer float in `n_tested` (`146`) or `n_resistant` (`140`) — likely % extracted as counts |
| `ZERO_TESTED_WITH_PCT` | `95` | `n_tested = 0` alongside non-empty `pct_resistant` |
| `ZERO_TESTED_NO_DATA` | `58` | `n_tested = 0`, `n_resistant = 0`, `pct_resistant` empty |
| `PCT_OUT_OF_RANGE` | `30` | `pct_resistant > 100` (e.g., `156700.0` PDF extraction error in 2021 report p. 101) |
| `EXACT_DUPLICATE_ROW` | `19` | Extra identical copies across all 15 columns (14 groups, 33 total rows) |
| `SUSCEPTIBLE_KEYWORD_IN_NOTES` | `14` | Mentions `susceptible` (risk of `% S` vs `% R` mix-up, e.g., row 3901 `Co-trimoxazole`) |

*Note: A single row can carry multiple blocking flags, so counts sum above `8,091`.*

### Notable Non-Blocking Warning Flags

- `MISSING_INTERPRETATION_STANDARD`: `9,086` (97.81%)
- `MISSING_SPECIMEN_TYPE`: `8,807` (94.81%)
- `NON_STANDARD_STRATUM_IN_NOTES`: `6,960`
- `MISSING_COUNTS_PCT_ONLY`: `4,143`
- `CARE_SETTING_EXTRACTED_FROM_NOTES`: `1,847`
- `ORGANISM_STANDARDIZED_GENUS`: `1,298`
- `ORGANISM_STANDARDIZED_SEROVAR`: `522`
- `ORGANISM_PHENOTYPE_SUBSET`: `510` (`Mrsa`: `249`, `Mssa`: `261`)
- `YEAR_CONFIRMED_BY_NOTES`: `508`
- `ORGANISM_STANDARDIZED_GROUP`: `469` (`Cons`)
- `ORGANISM_AMBIGUOUS_GENUS`: `252` (`Staph`)
- `ORGANISM_MERGED_SYNONYM`: `137` (`Shigella` → `shigella-spp`)
- `ORGANISM_EXACT_GENUS`: `124`
- `PCT_ROUNDING_DIFF_0_5_TO_1PP`: `37`
- `POSSIBLE_S_R_INVERSION`: `35`
- `HAS_EXACT_DUPLICATE_IN_RAW`: `14`
- `DUPLICATE_KEY_IDENTICAL_VALUES`: `7`
- `PCT_NOT_REPORTED_DERIVED_FROM_COUNTS`: `7`
- `ANTIMICROBIAL_SYNONYM_MAPPED`: `1` (`Co-trimoxazole` → `trimethoprim-sulfamethoxazole`)

---

## 5. Detailed Analysis of Key Findings

### Duplicate Analysis
| Key Definition | Unique Keys | Duplicate Groups | Extra Rows | Total Rows in Groups |
| --- | ---: | ---: | ---: | ---: |
| Exact all 15 columns | `9,270` | `14` | `19` | `33` |
| `(year, organism, antimicrobial, specimen_type, source_pdf, source_page, notes)` | `8,827` | `337` | `462` | `799` |
| `(year, organism, antimicrobial, specimen_type, notes)` | `7,941` | `999` | `1,348` | `2,347` |
| `(year, organism, antimicrobial, specimen_type, source_pdf)` | `1,371` | `902` | `7,918` | `8,820` |

- Matches the preliminary finding of **`462` extra duplicate-key rows** under `(year, organism, antimicrobial, specimen_type, source_pdf, source_page, notes)`.
- Among `amr_india_master_cleaned.csv`, `2,248` otherwise-clean rows had **no** quality defects other than colliding on the current DB unique index `uidx_resistance_observations_natural_key` because `notes` carries unparsed sub-strata such as `North` (`64`), `West` (`59`), `South` (`53`), `LRT` (`64`), `CoNS` (`102`), `S. aureus` (`94`), `Pseudomonas` (`73`), `Klebsiella` (`47`), `Acinetobacter` (`44`), `ICU` (`177`), `OPD` (`129`), and `Year-YYYY` (`164+`).

### Missing Value Analysis
- `organism`: `902` (9.71%)
- `specimen_type`: `8,807` (94.81%)
- `n_tested`: `4,349` (46.82%) — matches preliminary count exactly (`4,349`)
- `n_resistant`: `4,143` (44.60%) (`206` rows have `n_resistant` without `n_tested`; `0` rows have `n_tested` without `n_resistant`)
- `pct_resistant`: `228` (2.45%)
- `interpretation_standard`: `9,086` (97.81%; remaining `203` are `CLSI`)
- `notes`: `65` (0.70%)
- **Rows missing all three numeric fields:** `0`
- **Negative numeric values:** `0`; **Non-numeric strings:** `0`

### Percentage Discrepancy Analysis
- **Raw comparable rows (`n_tested > 0`, `n_resistant` & `pct_resistant` present):** `4,635`
  - `|diff| <= 0.5` pp: `3,510`
  - `0.5 < |diff| <= 1.0` pp: `37`
  - **`|diff| > 1.0` pp: `1,088`** — matches preliminary report exactly (`1,088`)!
  - `|diff| > 5.0` pp: `907`
  - `|diff| > 10.0` pp: `785`
  - `|diff| > 50.0` pp: `284`
  - Possible S/R inversion (`|(100 - calc) - pct| <= 1.5` and `|calc - 50| > 5`): `35` rows (flagged only, **never** auto-inverted).
- **Why script reports `PCT_DISCREPANCY_GT_1PP = 1,000`:** `88` of the `1,088` rows also had non-integer counts or `n_resistant > n_tested`, so the script did not derive a percentage from invalid count pairs and instead flagged them with `NON_INTEGER_COUNT` and/or `RESISTANT_EXCEEDS_TESTED`.
- **Top affected reports (`>1pp`):** `2023` (`367`), `2019` (`289`), `2024` (`164`), `2022` (`129`), `2021` (`117`), `2020` (`17`), `2018` (`3`), `2017-18` (`2`).

---

## 6. Standardization Decisions

1. **2017–18 multi-year period (`472` rows):** **Not** silently converted to `2017` or `2018`. Preserved verbatim in `original_year`, split into `surveillance_year_start = 2017` and `surveillance_year_end = 2018`, `surveillance_year` left empty, and quarantined with `MULTI_YEAR_PERIOD`.
2. **Organism nomenclature (`organism_reference.csv`):**
   - `Shigella` merged with `Shigella spp.` (`shigella-spp`).
   - Genus-level labels (`Klebsiella`, `Acinetobacter`, `Enterobacter`, `Citrobacter`, `Enterococcus`, `Vibrio`, `Salmonella spp.`) kept distinct from species (`K. pneumoniae`, `A. baumannii`, etc.).
   - Phenotype subsets `Mrsa` and `Mssa` tagged `is_phenotype_subset = true` so future analytics do not double-count them with overall `S. aureus`.
   - Ambiguous `Staph` tagged `mapping_status = ambiguous_genus`.
   - `ncbi_taxon_id` and `who_priority_tier` intentionally left blank for authoritative verification in Phase 04.3 (no guessed external IDs).
3. **Antimicrobial nomenclature (`antibiotic_reference.csv`):**
   - Synonym `Co-trimoxazole` (`1` row) mapped to `trimethoprim-sulfamethoxazole` (`Trimethoprim-sulfamethoxazole`); raw row remains quarantined due to `SUSCEPTIBLE_KEYWORD_IN_NOTES` and `RESISTANT_WITHOUT_TESTED`.
   - `atc_code`, `aware_category`, and `who_essential` intentionally left blank for authoritative WHO ATC/AWaRe verification in Phase 04.3.
4. **Care setting extraction:** Only exact unambiguous leading phrases (`stratified by ICU`, `OPD`, `Ward`, `Total`/`National`/`All Specimens`) are mapped to `care_setting` (`icu`, `opd`, `ward`, `all`), always preserving full `original_notes`.
5. **Derived percentage preview:** `derived_resistance_pct_preview` mirrors PostgreSQL's generated column formula (`ROUND((number_resistant / number_tested) * 100, 3)` when `number_tested > 0` and `number_resistant` is known, else `reported_resistance_pct`, else empty/`NULL`). During DB import, `resistance_percentage` must **not** be supplied directly.
6. **Zero external metadata guessing:** `official_url`, `license_name`, and `citation_text` in `source_reference.csv` remain blank pending verification against source PDFs in Phase 04.3.

---

## 7. Database Mapping

| Cleaned / Reference Output | Target Table | Key Mapping Notes |
| --- | --- | --- |
| Constant `IND` / `India` | `public.countries` | `iso3_code = 'IND'`, `name = 'India'`, `is_published = false` |
| `organism_reference.csv` | `public.organisms` | `code`, `scientific_name`, `common_name`, `taxonomic_rank`, `gram_status`; `ncbi_taxon_id` / `who_priority_tier` left `NULL` |
| `antibiotic_reference.csv` | `public.antibiotics` | Deduplicated to `23` unique canonical `code` rows (`Co-trimoxazole` merges into `trimethoprim-sulfamethoxazole`) |
| `source_reference.csv` | `public.data_sources` | Single issuing organization row `code = 'icmr-amrsn'` (`source_type = 'national_surveillance'`) |
| `source_reference.csv` | `public.datasets` | `8` dataset rows keyed by `dataset_slug`, `status = 'draft'`, `validation_status = 'pending'`, `is_published = false` |
| `amr_india_master_cleaned.csv` | `public.resistance_observations` | Resolve FKs (`dataset_id`, `country_id`, `organism_id`, `antibiotic_id`); omit generated `resistance_percentage` on insert; map empty strings to `NULL`; keep `data_quality_status = 'pending'`, `is_published = false`; store `original_notes` and extra provenance in `provenance_notes` / `metadata` |

### Proposed Schema Consideration (NOT Modified in Phase 04.2)
To avoid losing `2,248` otherwise-clean observations that represent legitimate sub-strata (e.g., `North`/`South`/`East`/`West` regional slices, `LRT` specimens, or multi-year tables inside annual reports), **Phase 04.3** should decide between:
1. Extracting verified `subnational_region` / `specimen_category` (`LRT`) / corrected `surveillance_year` from source PDFs, and/or
2. Adding a nullable `stratification_label text` (and optionally `period_start_year`/`period_end_year` for `2017-18`) to `resistance_observations` and `uidx_resistance_observations_natural_key`.

---

## 8. Generated Files

| File | Bytes | Rows (excl. header) |
| --- | ---: | ---: |
| `data/processed/amr_india_master_cleaned.csv` | `782,789` | `1,198` |
| `data/processed/amr_india_master_review.csv` | `5,801,693` | `8,091` |
| `data/processed/organism_reference.csv` | `4,281` | `23` |
| `data/processed/antibiotic_reference.csv` | `2,496` | `24` (`23` unique canonical codes) |
| `data/processed/source_reference.csv` | `3,168` | `8` |
| `scripts/data/clean_amr_india.mjs` | — | Reusable validator/cleaner |
| `scripts/data/clean_amr_india.test.mjs` | — | Automated integrity/determinism tests |
| `docs/PHASE_04_02_REPORT.md` | — | This report |

Modified: `package.json` (added `data:clean-india` and `data:test-india` scripts only).  
**Untouched:** `data/raw/amr_india_master_2017_2024.csv` (verified by SHA-256), `.env.local`, all `.dta` files, all database tables, and all Phase 1–3 UI/server code.

---

## 9. Validation & Verification Results

| Check | Command | Exit Code | Result |
| --- | --- | ---: | --- |
| Cleaning run | `node scripts/data/clean_amr_india.mjs` | `0` | `9,289` raw → `1,198` clean + `8,091` review |
| Data test suite | `npm run data:test-india` | `0` | **5/5 passed**: raw SHA-256 unchanged, byte-identical determinism across 2 fresh temp runs & committed CSVs, exact row accounting (`9,289`), PostgreSQL constraint & FK compliance on all `1,198` cleaned rows, reference label totals verified |
| ESLint | `npm run lint` | `0` | **0 errors, 0 warnings** |
| TypeScript | `npm run typecheck` | `0` | **0 errors** |
| Production Build | `npm run build` | `0` | **11 static routes + dynamic `/api/health/database`** |

---

## 10. Remaining Scientific Uncertainties & Recommendations for Phase 04.3

1. **PDF table re-extraction / manual audit:** The high quarantine rate (`87.10%`) reflects genuine upstream extraction defects (`Year-YYYY` mismatches, `Unnamed:` headers, `%` extracted into count columns, `pct > 100`, `nr > nt`, missing organism names, and `susceptible` labels). Prioritizing re-verification of the 2021, 2023, and 2024 PDFs will yield the largest recovery of high-confidence observations.
2. **2017–18 period policy:** Decide whether to represent multi-year periods explicitly (`period_start_year`/`period_end_year`) or keep `2017-18` out of single-year trend series.
3. **Subgroup stratification schema decision:** Decide whether to introduce a nullable `stratification_label` / `subnational_region` field before importing the `2,248` `DB_NATURAL_KEY_COLLISION` rows.
4. **Authoritative reference enrichment:** Verify `ncbi_taxon_id`, `who_priority_tier`, `atc_code`, `aware_category`, `who_essential`, official report URLs, licenses, and citation texts from primary authoritative registries before importing reference tables.
5. **Conservative staged import:** Import only approved reference tables + `clean_candidate` observations into Supabase with `data_quality_status = 'pending'` and `is_published = false` first, then review and verify before any publication flag is enabled.

---

**Phase 04.2 Status:** Complete and verified. No database writes, migrations, or `.env.local` modifications were performed. Work is **STOPPED** awaiting your explicit approval before proceeding to **Phase 04.3 — Reference Data Preparation and Database Import**.
