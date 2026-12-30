# AMR Sentinel — Phase 04.4 Report: Database Schema Enhancement & Source Re-Extraction Pilot

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 04.4 — Database Schema Enhancement & Source Re-Extraction Pilot  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Completion Status:** **COMPLETE — Ready for Review; No Live Database Writes Performed**

---

## Executive Summary

Phase 04.4 resolved the architectural root cause uncovered in Phase 04.3 by:

1. **Authoring Migration 0005** (`supabase/migrations/20261230000005_surveillance_schema_enhancements.sql`) — strictly additive, preserving migrations `0001`–`0004` untouched, adding explicit measure polarity (`resistant`, `susceptible`, `intermediate`, `non_susceptible` with **no** default to `resistant`), separate reported count/percentage fields with DB-enforced polarity isolation, multi-year periods, subnational regions, stratification labels, `specimen_scope`, organism phenotype hierarchy, table/page provenance, upgraded natural uniqueness index, and a strict `publication_eligible` gate.
2. **Updating TypeScript types** (`src/lib/supabase/database.types.ts`) to stay strictly synchronized with Migration 0005 while preserving backwards compatibility.
3. **Executing a clean, verbatim source re-extraction pilot** directly from `data/raw/1725536060_annual_report_2023.pdf` (SHA-256 `09c5afde7a7d1401d275993f60e97ae4b5f12630ba29497331429fa09430dbdc`) across **4 representative tables** (**`182`** rows extracted → **`164`** pilot validated + **`18`** quarantined), with **zero** reuse of `amr_india_master_2017_2024.csv` and **zero** `100 - S` conversions.

---

## 1. Schema Changes (Migration 0005)

File: `supabase/migrations/20261230000005_surveillance_schema_enhancements.sql`  
**Status:** Prepared only — **NOT** executed on live Supabase. Migrations `0001`–`0004` were **NOT** modified.

### `public.organisms` (Additive Columns & Constraint)
- `is_phenotype_subset boolean NOT NULL DEFAULT false` — distinguishes subsets like MRSA/MSSA from overall *S. aureus*.
- `parent_organism_id uuid NULL REFERENCES public.organisms(id) ON DELETE RESTRICT` (with `organisms_no_self_parent` check and partial index).

### `public.resistance_observations` (Additive Columns & Constraints)
1. **Explicit Measure Polarity (NO default to `resistant`):**
   - `reported_measure_type text NULL` (`CHECK` in `'resistant'`, `'susceptible'`, `'intermediate'`, `'non_susceptible'`).
   - `number_non_susceptible integer NULL` (`>= 0`).
   - `reported_numerator integer NULL` (`>= 0`, `<= number_tested`).
   - `reported_percentage numeric(6,3) NULL` (`0..100`).
   - `derived_reported_percentage numeric(6,3)` — stored generated column deriving `ROUND((reported_numerator / number_tested) * 100, 3)` when `number_tested > 0 AND reported_numerator IS NOT NULL`, else `reported_percentage`, else `NULL`.
   - **`obs_measure_polarity_isolation` CHECK:** physically prevents populating `number_resistant` or `reported_resistance_pct` whenever `reported_measure_type` is `'susceptible'`, `'intermediate'`, or `'non_susceptible'`.
2. **Multi-Year Surveillance Periods:**
   - `period_start_year smallint NULL`, `period_end_year smallint NULL`, `period_label text NULL`.
   - `surveillance_year` made nullable **only** when both `period_start_year` and `period_end_year` are provided (`obs_year_or_period_required` CHECK).
3. **Subnational Regions, Stratification & Specimen Scope:**
   - `subnational_region text NULL`, `stratification_label text NULL`, `specimen_scope text NULL`.
4. **Report, Table & Page Provenance:**
   - `source_report_name text NULL`, `source_table_ref text NULL`, `pdf_page integer NULL` (`> 0`), `printed_page text NULL`, `extraction_method text NULL` (`manual_verified`, `pdf_table_verified`, `api_ingested`, `automated_unverified`, `legacy_import`), `source_footnote text NULL`.
5. **Publication Eligibility Gate:**
   - `publication_eligible boolean NOT NULL DEFAULT false`.
   - **`obs_publication_gate` CHECK:** `is_published = false OR (publication_eligible = true AND data_quality_status = 'verified' AND reported_measure_type IS NOT NULL)`.
6. **Upgraded Natural Uniqueness Index:**
   - Replaces narrow `uidx_resistance_observations_natural_key` with `uidx_resistance_observations_v2_natural_key` covering `dataset_id`, `country_id`, `organism_id`, `antibiotic_id`, `surveillance_year`, `period_start_year`, `period_end_year`, `reported_measure_type`, `specimen_scope`/`specimen_category`, `care_setting`, `subnational_region`, `age_group`, and `stratification_label`.
7. **Hardened RLS & Views:**
   - Tightened `resistance_observations_select_published` policy to require `publication_eligible = true AND reported_measure_type IS NOT NULL`.
   - Updated `public.published_resistance_observations` (`security_invoker = true`) to strictly filter `reported_measure_type = 'resistant'` so `% S` / `% I` rows can never leak into R-only queries.
   - Added `public.published_surveillance_observations` (`security_invoker = true`) exposing all verified, publication-eligible multi-measure fields.

---

## 2. Migration Instructions (Manual — Do Not Auto-Execute)

1. Confirm migrations `0001`–`0004` have already been applied in Supabase.
2. Open **Supabase Dashboard → SQL Editor → New query**.
3. Copy the full contents of `supabase/migrations/20261230000005_surveillance_schema_enhancements.sql` and click **Run**.
   - Wrapped in `BEGIN; ... COMMIT;` so any error rolls back atomically.
4. Verify in SQL Editor:
   - Check new columns on `public.organisms` and `public.resistance_observations`.
   - Confirm `uidx_resistance_observations_v2_natural_key` exists in `pg_indexes`.
   - Confirm both `published_resistance_observations` and `published_surveillance_observations` views report `security_invoker = true`.
   - Test inserting a row with `reported_measure_type = 'susceptible'` and non-null `number_resistant` → must fail with `obs_measure_polarity_isolation`.
   - Test inserting a row with `is_published = true` and `publication_eligible = false` → must fail with `obs_publication_gate`.
5. Run `supabase gen types typescript` (optional once linked) to cross-check `src/lib/supabase/database.types.ts`.

---

## 3. Pilot Extraction Results (`1725536060_annual_report_2023.pdf`)

**Source file SHA-256 (verified unmodified):** `09c5afde7a7d1401d275993f60e97ae4b5f12630ba29497331429fa09430dbdc`

### Tables Extracted Verbatim

| Table | PDF Page (Printed) | Organism | Scope / Stratification | Measure Type(s) | Total | Validated | Quarantined |
| --- | --- | --- | --- | --- | ---: | ---: | ---: |
| `Table 4.1` | `114` (`113`) | *A. baumannii* | `all_except_faeces` × (`all`, `opd`, `ward`, `icu`) | `susceptible` (`32`), `intermediate` (`4`, Colistin*) | `36` | **`36`** | `0` |
| `Table 3.7` | `82` (`81`) | *K. pneumoniae* | `all_except_faeces_urine` × years `2017–2023` | `susceptible` | `70` | **`65`** | `5` |
| `Table 5.1` | `132` (`131`) | *S. Typhi*, *S. Paratyphi A* | `blood` (`national`) | `susceptible` | `22` | **`21`** | `1` |
| `Table 5.2` | `133` (`132`) | *S. Typhi* | `blood` × (`national`, `north`, `south`, `west`, `central`, `east`) | `susceptible` | `54` | **`42`** | `12` |
| **Total** | — | — | — | — | **`182`** | **`164`** | **`18`** |

### Exact Row Counts & Flags
- **Pilot validated (`data/processed/pilot_2023_validated.csv`):** **`164`** rows
  - By measure: `susceptible` (`160`), `intermediate` (`4`, Colistin*)
  - `number_resistant` & `reported_resistance_pct`: **empty on 100% of rows** (strict polarity isolation)
  - `is_published`: **`false`**; `publication_eligible`: **`false`**; `data_quality_status`: **`pending`**
  - Warnings preserved: `SMALL_DENOMINATOR_LT_30` (`35`), `REPORTED_PCT_SUPPRESSED_IN_PDF` (`30` — stored as empty/`NULL`, never `0`), `TAXONOMY_FOOTNOTE_GENUS_VS_SPECIES` (`4` — `Table 4.1` Colistin* footnote references *Acinetobacter spp.*)
- **Pilot quarantined (`data/processed/pilot_2023_quarantine.csv`):** **`18`** rows *(1 row — Table 3.7 Cefazolin 2018 `*0/0` — carries 2 blocking flags)*
  - `DUPLICATE_NATURAL_KEY_CROSS_TABLE`: **`9`** (`Table 5.2` `national` replicates `Table 5.1` *S. Typhi* blood rows — automatically caught and deduplicated!)
  - `UNEXPLAINED_ASTERISK_FOOTNOTE`: **`5`** (`Table 3.7` Cefazolin `2017–2021` marked `*` without printed footnote text on PDF p. 82)
  - `ZERO_DENOMINATOR`: **`5`** (`0/0` cells across Tables `3.7`, `5.1`, and `5.2`)

---

## 4. Source Verification Evidence

- Every cell in `scripts/data/pilot_2023_source_tables.mjs` was transcribed directly from the PDF text/image output of `1725536060_annual_report_2023.pdf` (pages `82`, `114`, `132`, and `133`).
- Automated rounding verification confirmed **every** validated row with a printed percentage matches `ROUND((reported_numerator / number_tested) * 100, 3)` within `<= 0.25` percentage points (zero row/column shift errors!).
- Multi-year trend columns in `Table 3.7` (`2017`–`2023`) are stamped with their **true surveillance year** rather than the report publication year (`2023`).
- `Table 5.1` vs `Table 5.2` overlap on national *S. Typhi* blood isolates was detected identically by `uidx_resistance_observations_v2_natural_key`, preventing double-counting.

---

## 5. Generated Files & Scripts

| File | Purpose |
| --- | --- |
| `supabase/migrations/20261230000005_surveillance_schema_enhancements.sql` | Additive Migration 0005 (not executed) |
| `src/lib/supabase/database.types.ts` | Updated TypeScript interfaces for v2 columns, `organisms` hierarchy, and `published_surveillance_observations` view |
| `scripts/data/pilot_2023_source_tables.mjs` | Immutable verbatim transcription of 4 tables from 2023 PDF (`182` rows) |
| `scripts/data/extract_pilot_2023.mjs` | Deterministic pilot validator & CSV generator |
| `scripts/data/extract_pilot_2023.test.mjs` | 6 automated tests covering polarity, counts, dup keys, provenance, periods & PDF integrity |
| `data/processed/pilot_2023_validated.csv` | `164` validated unpublished pilot records (`S` + `I`) |
| `data/processed/pilot_2023_quarantine.csv` | `18` quarantined pilot records with blocking reasons |
| `docs/PHASE_04_04_REPORT.md` | This report |

Modified: `package.json` (added `data:pilot-2023`, `data:test-pilot-2023`), `docs/BUILD_STATUS.md`.  
**Unchanged:** migrations `0001`–`0004`, `data/raw/*` (including `.dta` files), `.env.local`, live Supabase database, and all Phase 1–3 UI routes.

---

## 6. Validation & Build Results

| Check | Command | Exit Code | Result |
| --- | --- | ---: | --- |
| Pilot extractor | `npm run data:pilot-2023` | `0` | `182` extracted → `164` validated + `18` quarantined |
| Pilot tests | `npm run data:test-pilot-2023` | `0` | **6/6 passed** (PDF SHA-256 unchanged, determinism, polarity isolation, cross-table dedup/zero-den/asterisk quarantine, 2017–2023 year check, Colistin `intermediate` check) |
| Phase 04.2 tests | `npm run data:test-india` | `0` | **5/5 passed** |
| Phase 04.3 tests | `npm run data:test-043` | `0` | **5/5 passed** |
| ESLint | `npm run lint` | `0` | **0 errors, 0 warnings** |
| TypeScript | `npm run typecheck` | `0` | **0 errors** |
| Production Build | `npm run build` | `0` | **11 static routes + dynamic `/api/health/database`** |

---

## 7. Remaining Limitations & Recommended Next Phase

1. **Migration 0005 not yet executed on live Supabase:** Must be applied manually in Supabase SQL Editor and verified before any import.
2. **Missing 7 source PDFs:** Only the 2023 ICMR-AMRSN PDF is currently present locally; reports for `2017-18`, `2018`, `2019`, `2020`, `2021`, `2022`, and `2024` must be obtained before full multi-year re-extraction.
3. **Reference enrichment still pending:** `ncbi_taxon_id`, `who_priority_tier`, `atc_code`, `aware_category`, and `minocycline` / `cefazolin` / `cefixime` / `ofloxacin` / `pefloxacin` entries must be added to `antibiotic_reference.csv` and verified against WHO ATC/AWaRe before importing the pilot rows (note: `Table 4.1` includes `Minocycline`, `Table 3.7` includes `Cefazolin`, and `Table 5.1/5.2` include `Cefixime`, `Ofloxacin`, `Pefloxacin`, which were absent from the legacy master CSV's 24 antimicrobials!).
4. **Unexplained `*` footnote in `Table 3.7`:** Check adjacent pages in the 2023 PDF if the `Cefazolin` `*` footnote text needs resolution.
5. **Recommended Next Phase (Phase 04.5):**
   - Manually apply and verify Migration `0005` in Supabase.
   - Update reference CSVs with the 5 newly recovered drugs (`cefazolin`, `cefixime`, `minocycline`, `ofloxacin`, `pefloxacin`), `salmonella-paratyphi-a`, and verified metadata.
   - Run a staged, **unpublished** pilot import of the `164` verified 2023 rows (explicitly keeping `is_published = false`, `publication_eligible = false`).
   - Continue clean table-by-table extraction of the remaining 2023 tables and acquired historical reports.

---

**Phase 04.4 Status:** Complete, tested, and ready for commit/push. No live database writes were performed. Work is **STOPPED** awaiting your explicit approval.
