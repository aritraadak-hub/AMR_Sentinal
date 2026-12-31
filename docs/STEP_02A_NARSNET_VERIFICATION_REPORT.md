# AMR Sentinel — Step 2A Report: NARS-Net Resistance (`% R`) PDF Verification & Offline Staging

**Date:** 2026-12-31  
**Baseline Commit:** `5f20077`  
**Script:** `scripts/data/verify_narsnet_step2a.mjs` (`npm run data:verify-step2a`)  
**Tests:** `scripts/data/verify_narsnet_step2a.test.mjs` (`npm run data:test-step2a`)  
**Status:** **COMPLETE (Offline Verification & Staging Only) — Zero Raw Files Modified; Zero Live Supabase Writes; Zero Records Published; Gate G2 Pending**

---

## Executive Summary

All **`92` Step 1 `ready_candidate` resistance (`% R`) rows** from `data/raw/narsnet_trends.csv` were cross-checked cell-by-cell against **high-resolution rendered page images** of the **6 source tables** across **3 local NARS-Net India annual report PDFs** (`amr37.pdf`, `amr36.pdf`, `amr35.pdf`).

- **PDF digit match:** **`92 / 92`** rows match the exact printed numerator, denominator, and `% R` in the source PDFs (`0` extraction/transcription errors).
- **Validated & staged offline (`narsnet_step2a_validated.csv`):** **`90` rows** (`49` *Escherichia coli*, `41` *Staphylococcus aureus*; years `2019`–`2021`; `20` antibiotics; `0` small-sample `n < 30` rows; `0` duplicate natural keys; all `diff <= 0.25 pp`).
- **Quarantined after visual source audit (`narsnet_step2a_quarantine.csv`):** **`2` rows** — both from `2019 | amr37.pdf | Table 6` (*E. coli* **Nitrofurantoin**) due to an **internal discrepancy printed inside the source PDF table itself**.
- **Publication & safety posture:** **100%** of staged rows carry `reported_measure_type = 'resistant'`, `data_quality_status = 'pending'`, `publication_eligible = false`, `is_published = false`. `--apply` / `--live` flags are strictly refused.

---

## 1. Source PDF & Raw CSV Checksum Verification

| File | SHA-256 (Verified Unchanged) |
| --- | --- |
| `data/raw/narsnet_trends.csv` | `131c7cf33ee7661baf0fb3537b9732e5cdeffdea0087187297cb3343c772f4a4` |
| `data/raw/amr37.pdf` (2019 report) | `6056c836ea739dd02cfc0af39295a49c41bffd4da31cfe302085b53a19fd3097` |
| `data/raw/amr36.pdf` (2020 report) | `159858e8674efc6ee4c800a34ef494ddc7d3e88a920f54e4c867a65aba2ec9ad` |
| `data/raw/amr35.pdf` (2021 report) | `976a985af372cbd2f59a5afb7381a6a68edb0bcca33e95b98bc0b3deea306785` |

---

## 2. Per-Table Visual PDF Verification Matrix (`92` → `90` Validated + `2` Quarantined)

| Year | PDF File | Table Ref | PDF Page | Printed Page | Table Caption | Candidates | Validated | Quarantined | Source Audit Notes |
| :---: | --- | --- | :---: | :---: | --- | ---: | ---: | ---: | --- |
| `2019` | `amr37.pdf` | `Table 4` | `24` | `14` | *Resistance profile of Staphylococcus aureus* | `14` | **`14`** | `0` | Minor cross-column sum variance vs composite (`cefoxitin` `2,965 + 4,031 = 6,996` vs printed `6,994`). |
| `2019` | `amr37.pdf` | `Table 6` | `29` | `19` | *Resistance profile of E. coli* | `24` | **`22`** | **`2`** | `PA+OSBF` and `Blood` greyed out for nitrofurantoin; composite (`2,026/16,741`) disagrees with Urine (`2,042/16,741`). Colistin footnote: BMD (CLSI M02/M100). |
| `2020` | `amr36.pdf` | `Table 5` | `25` | `21` | *Resistance profile of Staphylococcus aureus (N= 9,639)* | `14` | **`14`** | `0` | COVID-19 lowered volume; excluded `doxycycline` Blood cell (`24/2,638` beside `12%`) confirmed erroneous in PDF. |
| `2020` | `amr36.pdf` | `Table 8` | `33` | `29` | *Specimen wise resistance profile of E. coli (N=17,271 )* | `10` | **`10`** | `0` | Specimen-wise only (composite column omitted). Colistin tested via BMD (p. 28 printed / PDF p. 32). |
| `2021` | `amr35.pdf` | `Table 4` | `24` | `15` | *Resistance profile observed in Staphylococcus aureus* | `13` | **`13`** | `0` | `PA` and `OSBF` split into separate columns; `teicoplanin` added. |
| `2021` | `amr35.pdf` | `Table 6` | `29` | `20` | *Resistance profile of Escherichia coli* | `17` | **`17`** | `0` | Known corrupted Blood sub-column and 2 Urine repeated-denominator cells excluded in Step 1. Blank Urine colistin `% R` excluded in Step 1. Colistin-resistant isolates confirmed at AMR-NRL, NCDC (p. 19 printed / PDF p. 28). |
| **Total** | **3 PDFs** | **6 Tables** | — | — | — | **`92`** | **`90`** | **`2`** | **`92/92` exact PDF cell matches** |

### Validated Breakdown (`90` Rows)

- **By year:** `2019`: **`36`**, `2020`: **`24`**, `2021`: **`30`**
- **By organism:** *Escherichia coli*: **`49`**, *Staphylococcus aureus*: **`41`**
- **By specimen scope:** `blood`: `21`, `pus_aspirate+osbf`: `17`, `blood+pus_aspirate+osbf`: `13`, `urine`: `12`, `pus_aspirate`: `11`, `osbf`: `10`, `blood+urine+pus_aspirate+osbf`: `6`
- **Small samples (`n < 30`):** **`0`**
- **Measure polarity:** `100%` `resistant` (`number_resistant = reported_numerator`, `reported_resistance_pct = reported_percentage`; **zero** S/I → R conversions).

---

## 3. Quarantined Records (`2` Rows)

| Record ID | CSV Line | Source | Organism / Antibiotic | Specimen Scope | Printed Counts (`% R`) | Blocking Reason |
| --- | ---: | --- | --- | --- | --- | --- |
| `NARS2A-021` | `381` | `amr37.pdf` PDF p. `29` (printed p. `19`), `Table 6` | *E. coli* / Nitrofurantoin | `blood+urine+pus_aspirate+osbf` | `2,026 / 16,741` (`12%`) | `source_internal_composite_discrepancy` — identical denominator (`16,741`) to Urine row with numerator differing by `16` (`2,026` vs `2,042`) while `PA+OSBF` and `Blood` are greyed out. |
| `NARS2A-038` | `384` | `amr37.pdf` PDF p. `29` (printed p. `19`), `Table 6` | *E. coli* / Nitrofurantoin | `urine` | `2,042 / 16,741` (`12%`) | Paired with `NARS2A-021`; neither cell is modified or assumed correct without NCDC errata. |

---

## 4. Reference Metadata Check (`data/processed/narsnet_step2a_reference_check.csv`)

Zero ATC codes, NCBI Taxonomy IDs, or WHO AWaRe categories were invented. All external identifiers remain blank pending authoritative WHOCC / NCBI Taxonomy verification (matching Phase 04.5 standards).

- **New data source (`1`):** `narsnet` (*National Antimicrobial Resistance Surveillance Network — NARS-Net India*; distinct from `icmr-amrsn` pilot).
- **New organisms (`2`):** `escherichia-coli`, `staphylococcus-aureus` (`0` overlap with the 4 pilot organisms).
- **Existing pilot antibiotics (`10`):** `ampicillin`, `cefepime`, `cefotaxime`, `ciprofloxacin`, `colistin`, `ertapenem`, `imipenem`, `meropenem`, `piperacillin-tazobactam`, `trimethoprim-sulfamethoxazole` *(raw CSV label `cotrimoxazole`; printed as `TMP/SMX`, `TMP / SMX`, or `Trimethoprim/Sulfamethoxazole`)*.
- **New antibiotics vs pilot (`10`):** `cefoxitin`, `cefuroxime`, `clindamycin`, `doxycycline`, `erythromycin`, `fosfomycin`, `gentamicin`, `linezolid`, `nitrofurantoin`, `teicoplanin`.

---

## 5. Generated Offline Artifacts

| File | Rows | Purpose |
| --- | ---: | --- |
| `scripts/data/verify_narsnet_step2a.mjs` | — | Deterministic SHA-256-guarded validator & offline stager (`--apply` blocked) |
| `scripts/data/verify_narsnet_step2a.test.mjs` | `6` tests | Row accounting, polarity isolation, quarantine guard, reference check, determinism, `--apply` refusal |
| `data/processed/narsnet_step2a_validated.csv` | `90` | Offline-staged `% R` candidates (`pending`, `publication_eligible = false`, `is_published = false`) |
| `data/processed/narsnet_step2a_quarantine.csv` | `2` | Source-internal Nitrofurantoin discrepancy pair excluded from staging |
| `data/processed/narsnet_step2a_reference_check.csv` | `23` | `1` data source + `2` organisms + `20` antibiotics mapped against pilot references |
| `data/processed/narsnet_step2a_summary.json` | — | Machine-readable verification matrix, SHA-256 hashes, and counts |

---

## 6. Known Limitations & Next Steps

1. **Panel & column-layout caveats:** All `2019` and `2021` staged rows carry `narsnet_panel_changed` / `narsnet_specimen_columns_changed` informational flags preserved in `warning_flags` (`PA+OSBF` merged in 2019–2020, split in 2021). Cross-year comparisons must preserve specimen scope labels verbatim.
2. **Reference metadata verification still needed before SQL staging:** Verify NCBI Taxonomy IDs for the `2` organisms and WHOCC ATC / WHO AWaRe / EML status for the `10` new antibiotics (plus the remaining `10` pilot antibiotics still marked `pending_external_verification`).
3. **Recommended next offline actions:**
   - **Step 2A-SQL (if you want `% R` staged next):** Verify those `2` organism + `10` antibiotic reference IDs from NCBI/WHOCC and generate an unpublished, rollback-safe `narsnet_step2a_staged_import.sql` (mirroring `pilot_2023_staged_import.sql`).
   - **Step 2B (wire read-only live loader):** Connect `published_surveillance_observations` → `adaptPublishedObservations()` alongside `DEMO_OBSERVATIONS` so approved published rows render automatically on `/dashboard`, `/explorer`, `/trends`, and `/map`.
   - **Step 2C (unlock `amr_rc_trends` / `amr_trends`):** Add `AMRSN_Annual_Report_2022.pdf` and `1763981012_icmramrsnannualreport2024.pdf` to `data/raw/` if available locally, and cross-check the `537` local 2023 `amr_rc_trends.csv` `% S` candidates.
4. **Gates unchanged:** Live Supabase untouched, Migration `0006` not executed, Gate G2 still pending, and all `164` live 2023 pilot observations remain unpublished.
