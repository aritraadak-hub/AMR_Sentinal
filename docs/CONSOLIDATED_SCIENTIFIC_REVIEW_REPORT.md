# AMR Sentinel — Consolidated Scientific Review Report (`805` Validated Observations)

**Date prepared:** 2026-12-31  
**Gate:** **Gate G2 — Scientific Review & Human Approval**  
**Status:** **PENDING QUALIFIED HUMAN SIGN-OFF (Zero observations published; `is_published = false`)**

> This report consolidates all PDF-verified aggregate surveillance observations prepared for AMR Sentinel so a human reviewer can approve or reject them in one pass before Gate G4 publication. **No values have been fabricated, no missing values have been converted to zero, no susceptibility values (`% S`) have been converted into resistance (`% R`), and zero patient-level datasets have been processed.**

---

## 1. Exact Reconciliation of the `805`-Row Verified Pool

| Batch | Source Report & Tables | Live / Staging State | Year Span | `% R` | `% S` | `% I` | `% NS` | Total | `n < 30` | Blank/Suppressed `%` | Published |
| --- | --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Pilot 2023** | `1725536060_annual_report_2023.pdf` (`Tables 3.7, 4.1, 5.1, 5.2`) | **Confirmed live** (`P1`–`P5`, `2026-12-31`) | `2017–2023` (`2017:9, 2018:9, 2019:9, 2020:9, 2021:9, 2022:10, 2023:109`) | `0` | `160` | `4` | `0` | **164** | `31` | `26` | **0** |
| **Step 2A (NARS-Net)** | `amr37.pdf` (pp. 24/29), `amr36.pdf` (pp. 25/33), `amr35.pdf` (pp. 24/29) | **Confirmed live** (`A1`–`A6` ALL PASS, `2026-12-31`) | `2019–2021` (`2019:36, 2020:24, 2021:30`) | `90` | `0` | `0` | `0` | **90** | `0` | `0` | **0** |
| **Step 2C/2D (ICMR-AMRSN 2023)** | `1725536060_annual_report_2023.pdf` (`Tables 3.10, 3.11, 7.3, 7.9`) | **Confirmed live** (`U1`–`U8` ALL PASS, `2026-12-31`) | `2017–2023` (`2017:2, 2018:2, 2019:2, 2020:2, 2021:2, 2022:2, 2023:539`) | `0` | `551` | `0` | `0` | **551** | `2` | `0` | **0** |
| **Remaining to Stage** | None (all `805` verified rows live) | **Step 2F closed** | — | `0` | `0` | `0` | `0` | **0** | `0` | `0` | **0** |
| **Total Verified Pool** | **`0` natural-key collisions** | **`805` live (unpublished)** | **`2017–2023`** | **90** | **711** | **4** | **0** | **805** | **33** | **26** | **0** |

*Per-table breakdown for Step 2D (`551` `% S` rows):* `Table 3.10 = 173`, `Table 3.11 = 172`, `Table 7.3 = 192`, `Table 7.9 (MRSA) = 14`.  
*Automated pipeline proof:* `npm run test:pipeline` (`4/4` pass) reads all `3` CSVs strictly read-only, confirms `805/805` are blocked while pending/unpublished, adapts cleanly to `R=90, S=711, I=4, NS=0` when simulated published, blocks mixed `R+S` pooling, and preserves provenance and non-demo labels in CSV/JSON exports.

---

## 2. Scientific Integrity Checks & Machine-Verified Provenance Evidence

**Fresh deterministic CSV audit (`2026-12-31`, across all `3` validated CSVs & `3` quarantine CSVs):**

| Provenance / Scope Metric | Verified Value |
| --- | --- |
| Total / unique natural keys | **`805` / `805`** (`0` duplicates across all 3 batches) |
| Distinct organisms | **`7`** (`acinetobacter-baumannii`, `escherichia-coli`, `klebsiella-pneumoniae`, `mrsa`, `salmonella-paratyphi-a`, `salmonella-typhi`, `staphylococcus-aureus`) |
| Distinct antimicrobial agents | **`35`** |
| Distinct specimen scopes | **`10`** (`all_except_faeces`, `all_except_faeces_urine`, `all_samples`, `blood`, `blood+pus_aspirate+osbf`, `blood+urine+pus_aspirate+osbf`, `osbf`, `pus_aspirate`, `pus_aspirate+osbf`, `urine`) |
| Distinct care settings | **`4`** (`all`, `icu`, `opd`, `ward`) |
| Distinct subnational / regional labels | **`27`** |
| Primary source PDFs | **`4`** (`1725536060_annual_report_2023.pdf`, `amr35.pdf`, `amr36.pdf`, `amr37.pdf`) |
| Source tables | **`12`** (`Table 3.7`, `3.10`, `3.11`, `4`, `4.1`, `5`, `5.1`, `5.2`, `6`, `7.3`, `7.9`, `8`) |
| Surveillance year span | **`2017–2023`** (`7` distinct years) |
| Missing `source_report_name` / `source_table_ref` / `pdf_page` / `printed_page` / `specimen_scope` / `source_row_ref` | **`0` / `0` / `0` / `0` / `0` / `0`** |
| Quarantine CSV rows (`18` pilot + `2` Step 2A + `61` Step 2C/2D) | **`81` rows — `0` `source_row_ref` overlap** with validated `805` rows |

1. **Strict Measure Polarity Separation:**
   - All `90` NARS-Net observations store `reported_measure_type = 'resistant'` with `number_resistant` and `reported_resistance_pct` populated verbatim.
   - All `711` susceptible observations (`160` pilot + `551` Step 2D) store `reported_measure_type = 'susceptible'` with `number_resistant = NULL` and `reported_resistance_pct = NULL` (`0` resistance-column leaks).
   - All `4` intermediate pilot observations store `reported_measure_type = 'intermediate'` with resistance and susceptibility columns `NULL`.
2. **Small-Sample (`n < 30`) & Suppressed Percentage Handling:**
   - **`33` small-sample rows** (`31` pilot 2023 + `2` Step 2C: `RC1` `0/1` and `RC19` `0/2` Tigecycline) are retained with valid `n/N` denominators and flagged visually as `n<30` across Dashboard, Explorer, Trends, and Map.
   - **`26` pilot 2023 rows** carry blank/suppressed `reported_percentage` in the source PDF; `ExplorerWorkspace` displays an explicit `% suppressed in PDF` badge whenever a row falls back to derived `n/N` preview.
   - **`0` zero-denominator rows** exist inside the `805`-row pool.
3. **Authoritative Organism & Antimicrobial Reference Metadata:**
   - `escherichia-coli` → NCBI Taxon ID **`562`**; `staphylococcus-aureus` → NCBI Taxon ID **`1280`** (`who_priority_tier = NULL` where unverified).
   - `mrsa` → `is_phenotype_subset = true`, `parent_organism_id = staphylococcus-aureus`, `ncbi_taxon_id = NULL` (prevents double-counting or invented taxonomy).
   - `14` newly verified WHOCC ATC / WHO eEML antibiotics (`10` Step 2A + `4` Step 2D); route-dependent or unverified fields (`fosfomycin` AWaRe/EML; `erythromycin`, `oxacillin`, `tetracycline` EML; `10` reused pilot antibiotics) remain **`NULL`**.
4. **Source Provenance Completeness:**
   - Every row preserves `source_report_name`, `source_table_ref`, `pdf_page`, `printed_page`, `specimen_scope`, `care_setting`, `subnational_region`, and `source_row_ref` linking back to the exact PDF table cell.

---

## 3. Quarantined & Excluded Records (Strictly Outside Public Tables)

| Excluded Group | Row Count | Reason Excluded |
| --- | ---: | --- |
| Pilot 2023 quarantine | **18** | Exact CSV breakdown: `9` `DUPLICATE_NATURAL_KEY_CROSS_TABLE`, `4` `UNEXPLAINED_ASTERISK_FOOTNOTE`, `4` `ZERO_DENOMINATOR`, `1` `UNEXPLAINED_ASTERISK_FOOTNOTE;ZERO_DENOMINATOR` |
| Step 2A NARS-Net quarantine | **2** | `NARS2A-021`/`L381` (`2,026/16,741`) & `NARS2A-038`/`L384` (`2,042/16,741`) — 2019 `Table 6` Nitrofurantoin internal source discrepancy (diff = `16`, identical `N = 16,741`) |
| Step 2C/2D ICMR-AMRSN 2023 quarantine | **61** | Exact disjoint breakdown: `32` `pct_suppressed_in_source`, `14` `zero_denominator`, `12` `zero_denominator;pct_suppressed_in_source`, **`3` `pct_diff_gt_1pp` PDF printing errors** (`6.25 pp`, `66.667 pp`, `100 pp`: `S2C-RC-358` `T3.11 RC7` levofloxacin `1/16`, `S2C-RC-498` `T7.3 RC2` tigecycline `2/3`, `S2C-RC-529` `T7.3 RC3` teicoplanin `1/1`) |
| `amr_india_master_2017_2024.csv` (legacy master) | **9,289** | Unverified legacy compilation with conflicts/duplicates; pending full PDF re-extraction |
| `amr_data_real.csv` & `consolidated_amr_its_data.csv` | **277** | `157 + 120` rows missing year, denominator, or verifiable primary source |
| Missing 2022 & 2024 ICMR-AMRSN PDFs | **1,619** | Blocked pending local acquisition of `AMRSN_Annual_Report_2022.pdf` & `1763981012_icmramrsnannualreport2024.pdf` |
| Patient-level Stata `.dta` files | **4 files** | **Strictly excluded** — AMR Sentinel publishes aggregate surveillance summaries only |

---

## 4. Gate G2 Checklist — Automated Checks vs. Human Reviewer Decisions

### A. Automated / Technical Checks (Verified — `U1`–`U8` & `18` Offline Suites)
- [x] **Row reconciliation (`U1`–`U4`):** `164` pilot (`160` S + `4` I) + `90` Step 2A (`90` R) + `551` Step 2D (`551` S) = **`805` total live rows** (`0` published, `0` eligible, `0` non-pending).
- [x] **Polarity & count consistency (`U5`):** `0` non-resistant rows with `number_resistant`/`reported_resistance_pct` populated; `0` resistant mismatches; `0` null measure types; `0` zero/null denominators.
- [x] **Quarantine & natural-key uniqueness (`U6`):** `0` `2019` Nitrofurantoin leaks; `0` known PDF-error leaks; `0` duplicate v2 natural-key groups.
- [x] **MRSA hierarchy & unpublished refs (`U7`):** `mrsa → staphylococcus-aureus`, `ncbi_taxon_id = NULL`, `0` published reference rows.
- [x] **Public-view isolation (`U8`):** `0` rows visible in `published_resistance_observations` and `published_surveillance_observations`.
- [x] **Offline pipeline regression (`test:pipeline`):** `4/4` pass (`33` small-sample `n < 30` rows, `26` suppressed-`%` pilot rows, strict `R/S/I/NS` isolation).

### B. Decisions Requiring a Qualified Human Reviewer (Pending — NOT Complete)
| Review Item | Evidence to Inspect | Reviewer | Date | Decision |
| --- | --- | --- | --- | :---: |
| Confirm scientific validity of all `805` live rows against original PDFs | `post_combined_805_unified.sql` + source PDFs | *(Pending)* | *(Pending)* | `[ ] Pending` |
| Confirm acceptance of `33` small-sample (`n < 30`) & `26` suppressed-`%` pilot rows with UI warnings | Explorer & Dashboard UI badges | *(Pending)* | *(Pending)* | `[ ] Pending` |
| Confirm exclusion of `18` pilot + `2` Step 2A + `61` Step 2C/2D + `9,289` master CSV + `277` unverified CSVs + `4` `.dta` files | Section 3 above | *(Pending)* | *(Pending)* | `[ ] Pending` |
| Confirm `NULL` unverified ATC / AWaRe / EML / `mrsa` taxon metadata is acceptable (no inferred codes) | Reference CSVs & `U7` | *(Pending)* | *(Pending)* | `[ ] Pending` |
| Confirm Migration `0006` & `0007` RLS / RBAC security posture (incl. disabling public self-signup `HD-3`) | `20261230000006_auth_and_roles.sql`, `20261230000007_reference_publish_rpcs.sql` | *(Pending)* | *(Pending)* | `[ ] Pending` |
| Authorize **Gate G4** publication of reviewed datasets, references & observations | Explicit reviewer confirmation | *(Pending)* | *(Pending)* | `[ ] Pending` |
