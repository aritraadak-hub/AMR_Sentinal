# AMR Sentinel — Repository Audit & Scientific Readiness Assessment

**Audit date:** 2027-01-01  
**Baseline commit:** `188926c` (`origin/main`)  
**Evidence policy:** Every statement below is grounded strictly in repository files, database migrations, automated test output, and verified live RLS responses. Zero completion percentages or model metrics are invented.

---

## 1. Repository Audit

### A. Completed & Verified Functionality
- **Live PostgreSQL / Supabase schema (`0001`–`0008`):** 7 core surveillance tables, auth/RBAC tables (`user_profiles`, `user_roles`, `audit_events`), RLS enabled, `security_invoker` public views, and audited publication RPCs (`0008` fixed the `FOUND` PL/pgSQL bug).
- **Verified published surveillance pool (`805` aggregate rows):** `90` `% R` (NARS-Net India `2019–2021`), `711` `% S` (ICMR-AMRSN `2023` + retrospective `2017–2022`), `4` `% I` (Colistin pilot), `0` `% NS`; `4` datasets, `2` primary sources, `1` country (`India`), `7` organisms (incl. `MRSA` phenotype subset linked to `S. aureus`), and `35` antibiotics.
- **Scientific aggregation engine:** Strict `R`/`S`/`I`/`NS` polarity isolation (`100 − % S` never derived), weighted pooling (`Σ numerator / Σ tested × 100`), null/zero denominators preserved as `—`, missing-year trend gaps, small-sample (`n < 30`) warnings (`33` live rows), suppressed-`%` PDF badges (`26` pilot rows), and formula-safe CSV/JSON exports + honest APA/BibTeX/plain citations.
- **Real-data-only portal & SSR auth:** `@supabase/ssr` + Next.js 16 `src/proxy.ts` gating detailed routes to authenticated accounts while leaving `/`, `/about`, and `/methodology` public; `/login`, `/signup` (`Viewer`/`Researcher`; never grants `admin`), `/admin-login` (`admin`/`curator` role verification), `/account` (live `user_profiles` update + sign-out), and `/review` (live read-only governance snapshot for staff).
- **New research-oriented workspace sections:** `/arg-analysis`, `/model-evaluation`, `/uncertainty`, `/sampling`, and `/reports` with explicit `Observed Data`, `Assembly Metadata`, `Model Output`, and `Not Yet Evaluated` evidence badges.

### B. Partially Implemented Functionality
- **Longitudinal continuity:** `2022` and `2024` ICMR-AMRSN annual PDFs are missing locally, blocking `1,619` candidate rows.
- **Genomic metadata (`PRJEB107017`):** `26` contig-level assembly accessions exist in `data/raw/PRJEB107017_AssemblyDetails.txt` (exposed read-only on `/arg-analysis`), **not** ingested into Supabase and **not** annotated with ARG genes.
- **Geospatial linkage:** `data/raw/hospital_locations.csv` lists `14` hospital coordinates, **not** imported into Supabase and **not** mapped to anonymized `RC1–RC21` codes.
- **Public self-signup (`HD-3`):** `/signup` UI and handler are complete, while Supabase Dashboard currently keeps public email signup **disabled** by design.
- **Admin console (`/review`):** Shows live RLS counts and dataset table; mutations remain governed through audited SQL RPCs rather than browser buttons.
- **Experiment manifests (`/reports`):** Generates and downloads a real JSON manifest for the `805`-row observational baseline; experimental runs have not yet been executed.

### C. Non-Functional / Missing Research Components
- **ARG gene extraction & bioinformatics pipeline:** No FASTA contigs, sequencing reads, CARD/ResFinder/AMRFinderPlus outputs, or resistance-gene matrices exist.
- **Environmental AMR metadata:** No wastewater, river, soil, sediment, physicochemical (pH, temperature, BOD/COD), or antimicrobial residue data exist.
- **Predictive modeling & cross-validation:** No training scripts, baseline vs. candidate model evaluations, or spatial/temporal block-CV splits exist.
- **Calibration & predictive uncertainty:** No reliability diagrams, ECE, Brier scores, or Bayesian/conformal intervals exist.
- **Sampling strategy & budget optimization:** No sampling cost table, environmental sampling frame, or adaptive vs. uniform simulation scripts exist.
- **Authenticated live browser QA & Vercel deployment:** Full signed-in click-through and manual NVDA/VoiceOver screen-reader verification remain pending.

### D. Remaining Demo / Legacy Files in Repository
- **Zero user-facing pages** import synthetic demo datasets.
- `src/lib/mock/dashboard-demo.ts` and `src/lib/mock/library-demo.ts` have **zero** imports in `src/app/` or `src/components/` (`library-demo.ts` is kept solely for `src/lib/mock/library-demo.test.mjs`).
- `src/components/review/MeasurePolarityBadge.tsx` is still actively imported by `ExplorerWorkspace.tsx` (type-only import from `@/lib/mock/auth-preview`).
- `src/components/review/AuditTimeline.tsx`, `ProvenanceDrawer.tsx`, `ReviewStatusBadge.tsx`, and `ReviewWorkspace.tsx` are unrouted legacy preview components kept intact to avoid breaking existing references.

---

## 2. Dataset Fitness Assessment (Environmental AMR Research Questions)

| Research Capability | Supported Today? | Honest Reason |
| --- | :---: | --- |
| Institutional clinical AMR description (`India`, `2017–2023`, `805` rows) | **Yes** | Verified live published rows with PDF page/table provenance and strict polarity isolation. |
| ARG gene presence/absence or metagenomic resistance profiling | **No** | `PRJEB107017` has 26 accession rows only; no FASTA/annotation outputs exist. |
| Environmental reservoir inference (wastewater/river/soil) | **No** | All published rows are clinical/hospital aggregate reports. |
| Spatial risk mapping with real lat/lon site inference | **No** | `RC1–RC21` codes are anonymized; `14` raw hospital coordinates are unlinked. |
| Predictive model evaluation (AUROC, PR-AUC, block CV) | **No** | No covariates, no continuous 2022/2024 panel, and no trained models exist. |
| Model calibration & predictive intervals (ECE, Brier, PICP) | **No** | Observational `n<30` uncertainty is live; model calibration is **Not yet evaluated**. |
| Adaptive sampling & budget–performance optimization | **No** | No site coordinates, environmental sampling frame, or assay cost vector exist. |

---

## 3. Recommended Next Scientific Milestones

1. **Deploy & verify authenticated experience:** Deploy current commit to Vercel with the 3 `NEXT_PUBLIC_*` variables, complete signed-in browser QA across all research modules, and complete manual NVDA/VoiceOver checks.
2. **Close temporal data gap:** Place `AMRSN_Annual_Report_2022.pdf` and `1763981012_icmramrsnannualreport2024.pdf` into `data/raw/` to verify the remaining `1,619` observations.
3. **Execute real ARG pipeline:** Fetch FASTA contigs for `PRJEB107017`, run pinned AMRFinderPlus/CARD with archived DB checksums, attach verified environmental matrix metadata, and ingest into dedicated genomic tables separate from clinical AST rows.
4. **Build reproducible modeling & evaluation pipeline:** Only after verified covariates and continuous panels exist, run prespecified leave-one-centre-out and forward-year CV scripts, archive predictions + seeds + git SHA, and register verified results in `VERIFIED_EXPERIMENTS` on `/model-evaluation`, `/uncertainty`, `/sampling`, and `/reports`.
