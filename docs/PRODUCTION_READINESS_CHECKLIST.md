# AMR Sentinel — Production Readiness, Backup & Gate G2–G4 Checklist

**Last updated:** 2026-12-31  
**Current state:** **Step 2F & Gates G2–G4 CLOSED (`2026-12-31`) — Migrations `0001`–`0008` live & verified; ALL `805` observations published live (`90` R + `711` S + `4` I, `4` datasets, `7` organisms, `35` antibiotics, `2` sources, India; `41/41` live real-data Playwright QA PASS).** Only **Vercel deployment** and **manual NVDA/VoiceOver QA** remain.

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

## 2. Vercel Deployment Checklist (Beginner-Friendly Web Dashboard Path)

- [x] `next.config.ts` sets `poweredByHeader: false` and baseline security headers (`X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, `X-Frame-Options: DENY`, `Permissions-Policy`).
- [x] `npm run lint`, `npm run typecheck`, `npm run build` pass cleanly on `Next.js 16.5.3` / `React 19.3.1` / TypeScript strict.
- [x] All `14` routes + `/api/health/database` + `/robots.txt` + `/sitemap.xml` render HTTP `200` with **`805` live published rows** (`41/41` live Playwright QA PASS, `0` hydration errors).
- [x] Public self-signup disabled in Supabase Auth (`HD-3`).
- [ ] In **Vercel → Add New → Project**, import `aritraadak-hub/AMR_Sentinal`, branch `main` (auto-detected Next.js, build command `npm run build`).
- [ ] Add **only these 3 Environment Variables** (leave `SUPABASE_SERVICE_ROLE_KEY` and `CRON_SECRET` out of Vercel for now since the public site is strictly read-only RLS):
  1. `NEXT_PUBLIC_SITE_URL` *(e.g. `https://<your-project>.vercel.app`)*
  2. `NEXT_PUBLIC_SUPABASE_URL` *(from Supabase Dashboard → Project Settings → API)*
  3. `NEXT_PUBLIC_SUPABASE_ANON_KEY` *(from Supabase Dashboard → Project Settings → API)*
- [ ] Click **Deploy**, wait for green build, then smoke-test: `/`, `/dashboard` (`805` rows, `R=90`, `S=711`, `I=4`), `/explorer`, `/trends`, `/map`, `/datasets` (`4`), `/organisms` (`7`), `/antibiotics` (`35`), `/api/health/database` (`"status":"connected"`), `/robots.txt`, `/sitemap.xml`.
- [ ] Complete manual **NVDA / VoiceOver** checks per [MANUAL_SCREEN_READER_CHECKLIST.md](MANUAL_SCREEN_READER_CHECKLIST.md) and enable TOTP MFA (`D7`) on your Supabase admin account.

---

## 3. Database Backup, Recovery & Scoped Rollback Plan

### Before running live SQL
- Verify Supabase automated daily backups / Point-in-Time Recovery (PITR) status in **Supabase Dashboard → Database → Backups** (or take a manual `pg_dump` schema + data snapshot offline before running Migrations `0006`–`0007`).
- Because anon-key RLS cannot inspect unpublished rows, **check the current unpublished counts first** (`P2` / `P4` in `pre_step2f_preflight.sql`, or `D6` / `C1`) before running either staging import — never rerun blindly if an outcome is unclear.
- Run every import/migration file inside Supabase SQL Editor directly from the unmodified repo file whose SHA-256 checksum matches [STEP_02F_CONTROLLED_STAGING_RUNBOOK.md](STEP_02F_CONTROLLED_STAGING_RUNBOOK.md).

### Scoped Rollbacks (Only if an unexpected issue occurs after commit)

| Change | Safe Scoped Rollback Action |
| --- | --- |
| **Step 2A (`90` `% R` rows)** | All `90` rows are inserted inside a single `BEGIN ... COMMIT` transaction and auto-rollback on assertion failure. After commit, delete strictly by `dataset_slug IN ('narsnet-india-annual-report-2019','narsnet-india-annual-report-2020','narsnet-india-annual-report-2021') AND extraction_method = 'pdf_table_verified' AND is_published = false` (confirm exact row count `= 90` before removing). |
| **Step 2D (`551` `% S` rows)** | Single `BEGIN ... COMMIT` transaction. After commit, delete strictly by `source_table_ref IN ('Table 3.10','Table 3.11','Table 7.3','Table 7.9') AND reported_measure_type = 'susceptible' AND is_published = false` (confirm exact row count `= 551` first — never touch pilot `Tables 3.7, 4.1, 5.1, 5.2`). |
| **Migration `0006` (Auth/RBAC)** | Restore from pre-migration backup OR drop only `0006` functions, triggers (`on_auth_user_created`, `trg_user_profiles_set_updated_at`), and tables (`audit_events`, `user_roles`, `user_profiles`) — never touch `0001`–`0005` tables or observations. |
| **Migration `0007` (D1 Publish RPCs)** | `DROP FUNCTION IF EXISTS public.admin_set_reference_publication(...);` / `admin_set_dataset_publication(...)` / `review_dataset_publish_readiness(...)`. Zero schema/table alterations. |
| **Accidental Public Exposure** | Immediately set `is_published = false` on the affected dataset/reference/observation row; RLS public views (`published_surveillance_observations`, `published_resistance_observations`) hide it immediately on next read. |

---

## 4. Remaining Release Gates (In Exact Order)

### Gate G2 — Scientific Review & Auth/RBAC Readiness *(Pending)*
Complete **both** tracks before enabling publication:

**Track A — Scientific & Data Quality Review (`805`-row verified pool; full evidence in [CONSOLIDATED_SCIENTIFIC_REVIEW_REPORT.md](CONSOLIDATED_SCIENTIFIC_REVIEW_REPORT.md)):**
- [ ] **Polarity integrity:** Confirm `% R` (`90` NARS-Net rows), `% S` (`160` pilot + `551` Step 2D = `711` rows), and `% I` (`4` pilot rows) are strictly separated; zero `% S` rows were inverted to `% R` (`100 - % S`).
- [ ] **Quarantine exclusion:** Confirm `0` quarantined rows entered the database (`18` pilot + `2` Step 2A 2019 Table 6 Nitrofurantoin + `61` Step 2C/2D suppressed/zero-denom/PDF printing errors).
- [ ] **PDF printing errors excluded:** Confirm `S2C-RC-358` (`T3.11 RC7` levofloxacin `1/16`), `S2C-RC-498` (`T7.3 RC2` tigecycline `2/3`), and `S2C-RC-529` (`T7.3 RC3` teicoplanin `1/1`) are absent (`C3 = 0`).
- [ ] **Small-sample (`n < 30`) & suppressed-`%` flags:** Confirm all **`33` validated `n < 30` rows** (`31` pilot 2023 + `2` Step 2C: `RC1` `0/1` and `RC19` `0/2` Tigecycline) and **`26` blank/suppressed `reported_percentage` pilot rows** display honest warnings / `NULL` (never coerced to `0%`).
- [ ] **MRSA hierarchy:** Confirm `mrsa` links to `parent_organism_id` = `staphylococcus-aureus`, `is_phenotype_subset = true`, and `ncbi_taxon_id = NULL` (`C5`).
- [ ] **Reference metadata honesty:** Confirm reused/unverified ATC, taxon ID, AWaRe, and route-dependent fields (`fosfomycin` AWaRe/EML, `erythromycin`/`oxacillin`/`tetracycline` EML) remain `NULL` rather than invented.
- [ ] **Natural key uniqueness:** Confirm `C2 = 0` duplicate natural key groups across all 13 expressions of `uidx_resistance_observations_v2_natural_key`.
- [ ] **Provenance completeness:** Confirm every observation carries `source_report_name`, `source_table_ref`, `pdf_page`, `printed_page`, `specimen_scope`, and `source_row_ref`.

**Track B — Auth/RBAC & D1 Migration Readiness — DONE & VERIFIED LIVE (`2026-12-31`):**
- [x] Disable public self-signup (`HD-3`) in Supabase Auth.
- [x] Execute `20261230000006_auth_and_roles.sql` and verify with `verify_migration_0006.sql` (`V1`–`V13` ALL PASS; `V13=805/711/4/90`, `0` pub/elig/non-pending/views/test users).
- [x] Execute `20261230000007_reference_publish_rpcs.sql` and verify with `verify_migration_0007.sql` (`R1`–`R5` ALL PASS; all 3 RPCs `anon_can_exec=false`, `auth_can_exec=true`).

### Gate G3 — Private Administrator Setup — **CLOSED (`2026-12-31`)**
- [x] Private admin account created & `'admin'` role assigned (non-PII verification: `profile_count = 1`, `admin_role_count = 1`, `published_observations = 0`; zero PII stored in Git).
- [ ] Enable TOTP MFA/recovery on admin account (`D7`) before granting additional curator/admin accounts.

### Gate G4 — Controlled Publication — **CLOSED (`2026-12-31`)**
- [x] Applied forward patch `20261230000008_fix_reference_publish_rpc_found.sql` & re-verified `verify_migration_0007.sql`.
- [x] Published all **`805` verified observations** (`90` R, `711` S, `4` I), **`4`** datasets, **`7`** organisms, **`35`** antibiotics, **`2`** sources, and India.
- [x] Verified live anon RLS counts (`published_surveillance_observations = 805`, `published_resistance_observations = 90`) and **`41/41` live real-data Playwright QA** across all 7 data-backed routes + `/api/health/database`, `/robots.txt`, `/sitemap.xml`.

### Deployment Gate — Vercel Preview & Production *(Pending)*
- [ ] Set `NEXT_PUBLIC_SITE_URL`, `NEXT_PUBLIC_SUPABASE_URL`, and `NEXT_PUBLIC_SUPABASE_ANON_KEY` in Vercel (keep `SUPABASE_SERVICE_ROLE_KEY` server-only).
- [ ] Deploy Vercel Preview build, run smoke tests across all 14 routes + `/api/health/database`, confirm zero console/404/leak errors, then promote to Production.
- [ ] Complete manual NVDA/VoiceOver checks per [MANUAL_SCREEN_READER_CHECKLIST.md](MANUAL_SCREEN_READER_CHECKLIST.md).

---

## 5. Final Release Acceptance Checklist

### Automated Checks (Verified Offline)
- [x] `18` automated unit/data/pipeline/migration/a11y test suites green
- [x] `npm run lint` — 0 errors, 0 warnings
- [x] `npm run typecheck` — 0 errors
- [x] `npm run build` — production build succeeds (`14` routes)
- [x] Headless Playwright responsive & accessibility check across all `14` routes (`390px` mobile & `1280px` desktop)

### Manual / Live Items (Explicitly Pending)
- [x] Run `narsnet_step2a_staged_import.sql` (`90` `% R`) in Supabase SQL Editor (`A1`–`A6` ALL PASS, `2026-12-31`)
- [x] Run `step2d_icmr_2023_import_draft.sql` (`551` `% S`) in Supabase SQL Editor (`U1`–`U8` ALL PASS, `2026-12-31`)
- [x] Verify combined `805` unpublished rows (`post_combined_805_unified.sql`: `U1`–`U8` ALL PASS, `0` published, `0` public-view rows)
- [ ] Disable public self-signup (`HD-3`) & run Migrations `0006` + `0007` + verify scripts
- [ ] Bootstrap private admin account (`Gate G3`)
- [ ] Approve & publish verified observations and parent references (`Gate G4`)
- [ ] Complete manual NVDA (Windows) and/or VoiceOver (macOS/iOS) checks per [MANUAL_SCREEN_READER_CHECKLIST.md](MANUAL_SCREEN_READER_CHECKLIST.md)
- [ ] Obtain missing `AMRSN_Annual_Report_2022.pdf` and `1763981012_icmramrsnannualreport2024.pdf` if expanding beyond the `805`-row pool
