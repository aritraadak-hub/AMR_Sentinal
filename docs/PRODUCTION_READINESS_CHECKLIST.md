# AMR Sentinel — Production Readiness, Backup & Gate G2–G4 Checklist

**Last updated:** 2026-12-31  
**Current state:** All offline software, read-only RLS integrations (`14` routes), `18` automated test suites, and preflight `P1`–`P5` are **READY / VERIFIED**. Live Step 2A/2D staging, Migrations `0006`–`0007`, publishing (`G4`), and public deployment remain **PENDING MANUAL APPROVAL**.

> No credentials, private emails, tokens, or live database passwords appear in this document.

---

## 1. Environment Variable Matrix

Configure these in **Vercel Project Settings → Environment Variables** (never commit `.env.local`).

| Variable | Visibility | Required | Purpose |
| --- | :---: | :---: | --- |
| `NEXT_PUBLIC_SITE_URL` | Public | Yes (prod) | Canonical site origin (e.g. `https://<your-domain>`). |
| `NEXT_PUBLIC_SUPABASE_URL` | Public | Yes | Supabase project URL (`https://<ref>.supabase.co`). |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Public | Yes | Public anon key; all reads enforce PostgreSQL RLS. |
| `SUPABASE_SERVICE_ROLE_KEY` | **Server-only** | Optional (future admin CLI) | **Never** prefix with `NEXT_PUBLIC_`; never expose to client bundles. |

---

## 2. Vercel Deployment Checklist

- [x] `next.config.ts` sets `poweredByHeader: false` and baseline security headers (`X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, `X-Frame-Options: DENY`, `Permissions-Policy`).
- [x] `npm run lint`, `npm run typecheck`, `npm run build` pass cleanly on `Next.js 16.5.3` / `React 19.3.1` / TypeScript strict.
- [x] All `14` routes render HTTP `200` with honest empty states when `0` rows are published.
- [ ] Configure the 3 required `NEXT_PUBLIC_*` env vars in Vercel (Production + Preview).
- [ ] Confirm public self-signup is disabled in Supabase Auth (`HD-3`) before enabling live auth UI.
- [ ] Deploy preview build first and smoke-test `/`, `/dashboard`, `/explorer`, `/trends`, `/map`, `/datasets`, `/organisms`, `/antibiotics`, `/methodology`.
- [ ] Confirm zero console errors, zero `404`s, and zero unpublished rows leaked before attaching a production domain.

---

## 3. Database Backup, Recovery & Scoped Rollback Plan

### Before running live SQL
- Verify Supabase automated daily backups / Point-in-Time Recovery (PITR) status in **Supabase Dashboard → Database → Backups** (or take a manual `pg_dump` schema + data snapshot offline before running Migrations `0006`–`0007`).
- Run every import/migration file inside Supabase SQL Editor directly from the unmodified repo file whose SHA-256 checksum matches [STEP_02F_CONTROLLED_STAGING_RUNBOOK.md](STEP_02F_CONTROLLED_STAGING_RUNBOOK.md).

### Scoped Rollbacks (Only if an unexpected issue occurs after commit)

| Change | Safe Scoped Rollback Action |
| --- | --- |
| **Step 2A (`90` `% R` rows)** | All `90` rows are inserted inside a single `BEGIN ... COMMIT` transaction and auto-rollback on assertion failure. After commit, delete strictly by `dataset_slug IN ('narsnet-india-annual-report-2019','narsnet-india-annual-report-2020','narsnet-india-annual-report-2021') AND extraction_method = 'pdf_table_verified' AND is_published = false` (confirm exact row count `= 90` before removing). |
| **Step 2D (`551` `% S` rows)** | Single `BEGIN ... COMMIT` transaction. After commit, delete strictly by `source_table_ref IN ('Table 3.10','Table 3.11','Table 7.3','Table 7.9') AND reported_measure_type = 'susceptible' AND is_published = false` (confirm exact row count `= 551` first — never touch pilot `Tables 3.7, 4.1, 5.1, 5.2`). |
| **Migration `0006` (Auth/RBAC)** | Restore from pre-migration backup OR drop only `0006` functions, triggers, and tables (`audit_events`, `user_roles`, `profiles`) — never touch `0001`–`0005` tables or observations. |
| **Migration `0007` (D1 Publish RPCs)** | `DROP FUNCTION IF EXISTS public.admin_set_reference_publication(...);` / `admin_set_dataset_publication(...)` / `review_dataset_publish_readiness(...)`. Zero schema/table alterations. |
| **Accidental Public Exposure** | Immediately set `is_published = false` on the affected dataset/reference/observation row; RLS public views (`published_surveillance_observations`, `published_resistance_observations`) hide it immediately on next read. |

---

## 4. Gate G2 — Scientific & Data Quality Review Checklist

Use this checklist before promoting any of the **`805` verified observations** out of `pending`:

- [ ] **Polarity integrity:** Confirm `% R` (`90` NARS-Net rows), `% S` (`160` pilot + `551` Step 2D = `711` rows), and `% I` (`4` pilot rows) are strictly separated; zero `% S` rows were inverted to `% R` (`100 - % S`).
- [ ] **Quarantine exclusion:** Confirm `0` quarantined rows entered the database (`18` pilot + `2` Step 2A 2019 Table 6 Nitrofurantoin + `61` Step 2C/2D suppressed/zero-denom/PDF printing errors).
- [ ] **PDF printing errors excluded:** Confirm `S2C-RC-358` (`T3.11 RC7` levofloxacin `1/16`), `S2C-RC-498` (`T7.3 RC2` tigecycline `2/3`), and `S2C-RC-529` (`T7.3 RC3` teicoplanin `1/1`) are absent (`C3 = 0`).
- [ ] **Small-sample flags:** Confirm the `2` validated `n < 30` rows (`RC1` `0/1` and `RC19` `0/2` Tigecycline) display explicit small-sample warnings when viewed.
- [ ] **MRSA hierarchy:** Confirm `mrsa` links to `parent_organism_id` = `staphylococcus-aureus`, `is_phenotype_subset = true`, and `ncbi_taxon_id = NULL` (`C5`).
- [ ] **Reference metadata honesty:** Confirm reused/unverified ATC, taxon ID, AWaRe, and route-dependent fields (`fosfomycin` AWaRe/EML, `erythromycin`/`oxacillin`/`tetracycline` EML) remain `NULL` rather than invented.
- [ ] **Natural key uniqueness:** Confirm `C2 = 0` duplicate natural key groups across all 13 expressions of `uidx_resistance_observations_v2_natural_key`.
- [ ] **Provenance completeness:** Confirm every observation carries `source_report_name`, `source_table_ref`, `pdf_page`, `printed_page`, `specimen_scope`, and `source_row_ref`.

---

## 5. Final Release Acceptance Checklist

### Automated Checks (Verified Offline)
- [x] `18` automated unit/data/pipeline/migration/a11y test suites green
- [x] `npm run lint` — 0 errors, 0 warnings
- [x] `npm run typecheck` — 0 errors
- [x] `npm run build` — production build succeeds (`14` routes)
- [x] Headless Playwright responsive & accessibility check across all `14` routes (`390px` mobile & `1280px` desktop)

### Manual / Live Items (Explicitly Pending)
- [ ] Run `narsnet_step2a_staged_import.sql` (`90` `% R`) in Supabase SQL Editor
- [ ] Run `step2d_icmr_2023_import_draft.sql` (`551` `% S`) in Supabase SQL Editor
- [ ] Run `post_step2d_import_verify.sql` (`D1`–`D7`) and `post_combined_805_verify.sql` (`C1`–`C6`)
- [ ] Disable public self-signup (`HD-3`) & run Migrations `0006` + `0007` + verify scripts
- [ ] Bootstrap private admin account (`Gate G3`)
- [ ] Approve & publish verified observations and parent references (`Gate G4`)
- [ ] Complete manual NVDA (Windows) and/or VoiceOver (macOS/iOS) checks per [MANUAL_SCREEN_READER_CHECKLIST.md](MANUAL_SCREEN_READER_CHECKLIST.md)
- [ ] Obtain missing `AMRSN_Annual_Report_2022.pdf` and `1763981012_icmramrsnannualreport2024.pdf` if expanding beyond the `805`-row pool
