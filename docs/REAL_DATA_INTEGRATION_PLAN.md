# AMR Sentinel — Real-Data Inventory & Integration Plan

**Date:** 2026-12-31  
**Baseline Commit:** `7d1464d`  
**Status:** **PLAN READY — Zero Live DB Writes; Zero Records Published; Gate G2 Pending**

---

## 1. Original Datasets Already Available in the Repository (`data/`)

There are **`69` tracked files** under `data/`: **`56` raw files** (`data/raw/`) and **`13` processed/validation files** (`data/processed/`).

### Raw Files (`data/raw/` — `56` files)
| Category | Count | Files / Scope |
| --- | ---: | --- |
| **Aggregate CSV tables** | **8** | `amr_india_master_2017_2024.csv` (`9,289` rows), `amr_rc_trends.csv` (`1,365`), `amr_trends.csv` (`1,286`), `amr_data_geocoded.csv` (`840`), `narsnet_trends.csv` (`649`), `amr_data_real.csv` (`157`), `consolidated_amr_its_data.csv` (`120`), `hospital_locations.csv` (`14`) |
| **Supporting JSON files** | **12** | `amr_trends.json`, `amr_rc_trends.json`, `narsnet_trends.json`, `comparability_matrix.json`, `extraction_report.json`, `narsnet_extraction_report.json`, `narsnet_panel.json`, `narsnet_revisions.json`, `rc_extraction_report.json`, `rc_panel.json`, `rc_revisions.json`, `revisions.json` |
| **Source PDF reports** | **31** | `1725536060_annual_report_2023.pdf` *(4 tables re-extracted)*, `1769334124_Annual-report2016-17.pdf`, 4 WHO PDFs (`9789240027336-eng.pdf`, `9789240062702-eng.pdf`, `9789240108127-eng.pdf`, `9789240116337-eng.pdf`), `B09585-eng.pdf`, `National Antimicrobial Consumption (NACNET) Surveillance Report 2025.pdf`, `SemiAnnual_Bulletin_January-June_2026.pdf`, `INDA Study Info.pdf`, `1751628348_AMR_Meta data_indivisual_2025_Swati_evening_4-july-2025.pdf`, and `amr20.pdf`–`amr39.pdf` + `amr301.pdf` |
| **Individual patient-level Stata files** | **4** | `1751622124_patient_repos.dta`, `1751622145_hospital_repos.dta`, `1751622161_sample_repos.dta`, `1751622178_susceptibility_repos.dta` — **EXCLUDED** (patient-level data; must NOT enter aggregate public surveillance tables) |
| **Genomic metadata text** | **1** | `PRJEB107017_AssemblyDetails.txt` — **Out of scope** for aggregate AST tables |

---

## 2. What Is Imported vs. Still Missing in Live Supabase

| Dataset / Source | Status in Live Supabase | Notes |
| --- | :---: | --- |
| **2023 Annual Report Pilot (`pilot_2023_validated.csv`)** | **Imported — UNPUBLISHED (`164` rows)** | `Table 3.7` (`65` S), `Table 4.1` (`4` I *Colistin\** + `32` S), `Table 5.1` (`21` S), `Table 5.2` (`42` S). Total: **`160` `susceptible` + `4` `intermediate`, `0` `resistant`**. All `164` rows are `pending`, `publication_eligible = false`, `is_published = false`. Parent dataset & reference rows (`1` country, `1` data source, `1` dataset, `4` organisms, `21` antibiotics) are also unpublished. |
| **2023 Pilot Quarantine (`pilot_2023_quarantine.csv`)** | **Excluded (`18` rows)** | Ambiguous/asterisk/zero-denominator rows kept outside Supabase. |
| **`amr_india_master_2017_2024.csv`** | **NOT imported (`9,289` rows quarantined)** | `0` rows in `amr_india_validated_ready.csv`; `13` confirmed defects logged in `pdf_audit_2023_findings.csv`. Must be re-extracted from original PDFs, never imported blindly. |
| **Other 7 raw CSVs (`amr_trends`, `amr_rc_trends`, `narsnet_trends`, `amr_data_geocoded`, `amr_data_real`, `consolidated_amr_its_data`, `hospital_locations`)** | **NOT audited or imported** | Need offline schema/polarity/provenance/duplicate audit before staging. |
| **Remaining 30 PDFs & remaining tables in 2023 PDF** | **NOT extracted** | Only 4 tables of `1725536060_annual_report_2023.pdf` have been re-extracted so far. |
| **4 `.dta` patient-level files** | **Explicitly excluded** | Aggregate surveillance schema prohibits patient-level records. |

---

## 3. Why Dashboard, Explorer, Map & Trends Still Display Demo Data

1. **Zero published rows exist in Supabase:** Both public read-only views (`published_resistance_observations` and `published_surveillance_observations`) currently return **`0` rows** because all `164` staged pilot rows are `pending`, `publication_eligible = false`, and `is_published = false` (and their parent `datasets`/reference rows are also unpublished).
2. **UI workspaces are intentionally wired to `DEMO_OBSERVATIONS`:** `DashboardWorkspace`, `ExplorerWorkspace`, `TrendsWorkspace`, and `MapWorkspace` import synthetic placeholder fixtures (`src/lib/mock/dashboard-demo.ts`) so the platform never leaks unpublished data or shows blank broken screens while approval gates are open.
3. **No live read query / server data-loader is wired yet:** `src/lib/dashboard/adapter.ts` is already built and unit-tested (`6/6`), ready to transform rows from `published_surveillance_observations`, **but** pages do not query Supabase yet until approved data is actually published.
4. **Even once published, the current pilot has `0` `% R` rows:** All `164` pilot rows are `% S` (`160`) and `% I` (`4`). The `R`/`S`/`I`/`NS` mode selector (already built!) ensures they appear strictly under **Susceptible (S)** and **Intermediate (I)** — never mislabelled as resistance.

---

## 4. What Remains Before Approved Real Data Can Be Displayed

1. **Complete offline audit of your other original CSVs** *(safe right now — zero live DB changes!)*: Audit `amr_trends.csv`, `amr_rc_trends.csv`, `narsnet_trends.csv`, `amr_data_geocoded.csv`, `amr_data_real.csv`, `consolidated_amr_its_data.csv`, and `hospital_locations.csv` (plus matching JSON extraction reports) to verify measure polarity (`R`/`S`/`I`/`NS`), denominators, duplicate keys, source PDF traceability, and missingness.
2. **Finish Gate G2 (or test on a scratch Supabase project first):** Apply Migration `0006` + `verify_migration_0006.sql` (`V1`–`V13`) and turn off public self-signup (`HD-3`).
3. **Finish Gate G3:** Provision your private initial `admin` account (`HD-2`) and run the one-time bootstrap SQL so you can sign in to `/review`.
4. **Verify & approve real data (Gate G4):** Personally review the `164` pilot rows (and any newly audited CSV/PDF batches) against their original source PDFs.
5. **Add parent dataset & reference publishing RPCs (`D1`):** Under Decision `D1`, parent `datasets`, `data_sources`, `countries`, `organisms`, and `antibiotics` must also be marked `is_published = true` (and `datasets.status = 'published'`) before `published_surveillance_observations` returns rows!
6. **Connect the read-only live loader in the UI:** Add a server-side query calling `published_surveillance_observations` → `adaptPublishedObservations()` so Dashboard, Explorer, Trends, and Map switch cleanly from `Synthetic Demo` to **`Verified Published Data`** (automatically falling back to an honest empty state if `0` rows are published).

---

## 5. Step-by-Step Real-Data Integration Plan

| Step | Action | Touches Live DB? | Needs Gate? |
| --- | --- | :---: | :---: |
| **Step 1 (Safe Now — Offline)** | Audit the **7 unaudited raw CSVs** + JSON metadata in `data/raw/` (`amr_trends`, `amr_rc_trends`, `narsnet_trends`, `amr_data_geocoded`, `amr_data_real`, `consolidated_amr_its_data`, `hospital_locations`) using a deterministic offline Node audit script. Produce an exact **keep / quarantine / needs-PDF-check** report without modifying raw files. | **No** | **None** |
| **Step 2 (Safe Now — Offline)** | Wire a **read-only data source toggle** (`Verified Published` vs. `Synthetic Demo`) backed by a typed server loader (`published_surveillance_observations` → `adaptPublishedObservations()`), keeping **default = empty honest state** when `0` published rows exist. | Read-only only (or off by default) | **None** |
| **Step 3 (Live — Solo Safe)** | Test Migration `0006` + `verify_migration_0006.sql` on a disposable scratch Supabase project, then apply to main Supabase (**Gate G2**). | **Yes** | **Gate G2** |
| **Step 4 (Live)** | Invite private `admin` account, run one-time bootstrap SQL (**Gate G3**), and connect live `/login` + `/review`. | **Yes** | **Gate G3** |
| **Step 5 (Live Publishing)** | Verify & explicitly publish approved observations + parent dataset/reference rows (`D1` publish RPCs) (**Gate G4**). Immediately, real verified data appears in `/dashboard`, `/explorer`, `/trends`, and `/map` under the matching `R`/`S`/`I`/`NS` mode! | **Yes** | **Gate G4** |

---

## 6. Strict Safety Rules Preserved
- **Zero** live Supabase modifications, **zero** Migration `0006` execution, **zero** pilot records published.
- **Zero** conversion of susceptibility (`% S`) into resistance (`% R`).
- **Zero** patient-level `.dta` data loaded into aggregate surveillance tables.
- All unpublished and quarantined observations remain strictly hidden.
