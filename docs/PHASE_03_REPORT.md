# AMR Sentinel — Phase 3 Report

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 3 — Database Foundation (Supabase PostgreSQL)  
**Date:** 2026-12-30  
**Workspace:** `c:\Users\Win10\Desktop\Anti-Microbial Resistance`  
**Completion Status:** **COMPLETE — Code, Migrations & Build Verified; Live Database Execution Pending Manual Supabase Setup**

---

## 1. Files Created and Modified

### Created

- **SQL Migrations (`supabase/migrations/`):**
  - `supabase/migrations/20261230000001_initial_amr_schema.sql` (`17,112` bytes) — `pgcrypto` extension, `public.set_updated_at()` trigger function (`SET search_path = ''`), all 7 core tables, constraints, checks, stored generated `resistance_percentage`, and `updated_at` triggers.
  - `supabase/migrations/20261230000002_indexes_and_constraints.sql` (`2,836` bytes) — Composite normalized uniqueness index on `resistance_observations`, foreign-key indexes, dashboard/explorer filter indexes, partial published-verified index, and GIN index on `quality_flags`.
  - `supabase/migrations/20261230000003_rls_and_security.sql` (`5,599` bytes) — Enables Row Level Security on all 7 tables, revokes write privileges (`INSERT`, `UPDATE`, `DELETE`, `TRUNCATE`) from `anon`/`authenticated`, grants read-only `SELECT`, creates published-only `SELECT` policies, and defines the `security_invoker = true` view `public.published_resistance_observations`.
- **Supabase Server Integration (`src/lib/supabase/`):**
  - `src/lib/supabase/database.types.ts` — Strict TypeScript `Database` interface and row/enum types matching all 7 tables and the public view.
  - `src/lib/supabase/env.ts` — Zero-dependency strict environment variable validation (`getSupabasePublicConfig`, `getSupabaseServerConfig`, `assertServerContext`) with placeholder rejection and secret-safe messages.
  - `src/lib/supabase/server.ts` — Server-side `createSupabaseServerClient()` (anon key, RLS-enforced) and strictly server-only `createSupabaseServiceClient()` (service-role key, browser-guarded), plus `SupabaseConfigError` and `formatSupabaseError()`.
  - `src/lib/supabase/health.ts` — Safe, non-throwing `checkSupabaseConnection()` utility distinguishing `not_configured`, `invalid_config`, `schema_missing` (`42P01` / `PGRST205`), `connection_error`, and `connected`.
- **API Health Route:**
  - `src/app/api/health/database/route.ts` — Read-only `GET /api/health/database` (`dynamic = "force-dynamic"`, `Cache-Control: no-store, max-age=0`) returning sanitized connectivity metadata only.
- **Documentation:**
  - `docs/DATABASE_SCHEMA.md`
  - `docs/SUPABASE_SETUP.md`
  - `docs/PHASE_03_REPORT.md`

### Modified

- `package.json` and `package-lock.json` — Added `@supabase/supabase-js@2.121.0` only.
- `.env.example` — Updated Phase 3 Supabase variable documentation (placeholders only; no real credentials).
- `docs/PROJECT_SPEC.md` — Recorded Phase 3 database foundation and `@supabase/supabase-js`.
- `docs/BUILD_STATUS.md` — Updated Phase 3 status and verification checklist.
- `README.md` — Updated status line, tech stack, and documentation links.

No UI pages, layouts, design tokens, or Phase 1–2 components were modified.

---

## 2. Database Schema and Relationships

Full ER diagram, column details, and RLS matrix are documented in `docs/DATABASE_SCHEMA.md`.

### Tables Implemented

1. **`public.regions`** — Geographic / public health regions (`who`, `un_m49`, `world_bank`, `custom`) with self-referencing nullable `parent_region_id`.
2. **`public.countries`** — ISO 3166 reference records (`iso3_code`, nullable `iso2_code`, nullable `numeric_code`, `name`, optional `region_id -> regions.id`).
3. **`public.organisms`** — Standardized microbial taxonomy (`code`, `scientific_name`, `taxonomic_rank`, nullable `gram_status`, nullable `ncbi_taxon_id`, nullable `who_priority_tier`).
4. **`public.antibiotics`** — Standardized antimicrobial agents (`code`, `name`, nullable `antibiotic_class`, nullable `subclass`, nullable `atc_code`, nullable `aware_category`, nullable `who_essential`).
5. **`public.data_sources`** — Authoritative issuing organizations / surveillance networks (`code`, `name`, `acronym`, `source_type`, validated `http(s)` URLs, licensing and citation templates).
6. **`public.datasets`** — Versioned dataset releases (`data_source_id -> data_sources.id`, `slug`, `title`, `version`, year range, `status`, `validation_status`, `checksum_sha256`, `record_count`, `ingested_at`, `published_at`, `is_published`, `metadata`). Enforces `is_published = false OR (status = 'published' AND published_at IS NOT NULL)`.
7. **`public.resistance_observations`** — Aggregate surveillance observations only (no patient-level records or PII):
   - Foreign keys (`ON DELETE RESTRICT`): `dataset_id`, `country_id`, `organism_id`, `antibiotic_id`.
   - Stratification: `surveillance_year` (`1900..2100`), nullable `specimen_category`, nullable `care_setting`, nullable `age_group`.
   - Aggregate counts (nullable, `NULL` preserved): `number_tested`, `number_resistant`, `number_intermediate`, `number_susceptible`, with cross-count `CHECK` constraints.
   - `reported_resistance_pct` (`0..100`, nullable) for sources reporting percentages without counts.
   - **`resistance_percentage`** — PostgreSQL `GENERATED ALWAYS AS (...) STORED` column deriving `ROUND((number_resistant::numeric / number_tested::numeric) * 100, 3)` when `number_tested > 0` and `number_resistant IS NOT NULL`, otherwise falling back to `reported_resistance_pct` (or `NULL`).
   - Quality & provenance: `breakpoint_standard`, `breakpoint_version`, `data_quality_status` (`pending`, `verified`, `flagged`, `excluded`), `quality_flags`, `source_row_ref`, `provenance_notes`, `metadata`, `is_published`.
   - Composite unique index (`uidx_resistance_observations_natural_key`) normalizing nullable stratification fields via `COALESCE(lower(btrim(...)), '')`.

### View & Access Control

- **`public.published_resistance_observations`** — Read-only view created with `WITH (security_invoker = true)` joining published, verified observations with published reference and provenance metadata.
- **Row Level Security:** Enabled on all 7 tables. Write privileges (`INSERT`, `UPDATE`, `DELETE`, `TRUNCATE`) explicitly revoked from `anon` and `authenticated`; read-only `SELECT` granted and restricted strictly to explicitly published records (and for observations, requiring `data_quality_status = 'verified'` AND a published parent dataset).

---

## 3. Migration Instructions

Apply the three migrations in exact numerical order (full instructions in `docs/SUPABASE_SETUP.md`):

1. `supabase/migrations/20261230000001_initial_amr_schema.sql`
2. `supabase/migrations/20261230000002_indexes_and_constraints.sql`
3. `supabase/migrations/20261230000003_rls_and_security.sql`

- **Via Supabase CLI (recommended):**
  ```bash
  supabase login
  supabase link --project-ref <your-project-ref>
  supabase db push
  ```
- **Via Supabase SQL Editor:** Execute each file sequentially in a new query tab.

---

## 4. Environment Variables Required

See `.env.example` (placeholders only — no real credentials committed):

| Variable | Required in Phase 3 | Scope | Notes |
| --- | --- | --- | --- |
| `NEXT_PUBLIC_SITE_URL` | Optional | Public | Default `http://localhost:3000` |
| `NEXT_PUBLIC_SUPABASE_URL` | Yes (for live DB) | Public | Supabase Project URL (`https://<ref>.supabase.co`) |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Yes (for live DB) | Public | RLS-enforced anon/public key |
| `SUPABASE_SERVICE_ROLE_KEY` | Server ingestion only | **Server-only secret** | Never prefix with `NEXT_PUBLIC_`; never expose to browser |
| `CRON_SECRET` | Phase 5+ | **Server-only secret** | Reserved for future Supabase Cron routes |

---

## 5. Validation Results

### Executed Checks (Passed)

| Check | Command / Action | Exit / HTTP | Result |
| --- | --- | --- | --- |
| Dependency install | `npm install @supabase/supabase-js --no-audit --no-fund` | `0` | Installed `@supabase/supabase-js@2.121.0` cleanly |
| ESLint | `npm run lint` (`eslint .`) | `0` | Passed — **0 errors, 0 warnings** |
| TypeScript | `npm run typecheck` (`next typegen && tsc --noEmit`) | `0` | Passed — **0 errors** |
| Production Build | `npm run build` (`next build`) | `0` | Passed — Turbopack compiled in `14.4s`, TypeScript in `16.5s`, 11 static routes + dynamic `ƒ /api/health/database` |
| Route regression | `GET /` and `GET /dashboard` (`next start --port 3000`) | `200` | Existing Phase 1–2 routes serve cleanly |
| DB health endpoint (unconfigured) | `GET /api/health/database` | `503` | Returned `{"status":"not_configured","configured":false,"schemaReady":false,"latencyMs":null,"message":"Missing environment variable(s): NEXT_PUBLIC_SUPABASE_URL, NEXT_PUBLIC_SUPABASE_ANON_KEY.","checkedAt":"2026-12-30T05:44:01.910Z"}` with `Cache-Control: no-store, max-age=0` |
| Secret hygiene | `git status -s` | Clean | No `.env.local` or secrets present; only `.env.example` modified |
| Server cleanup | `Get-NetTCPConnection -LocalPort 3000` | Free | Port `3000` released cleanly |

### Pending / Not Executed Checks

| Check | Status | Reason |
| --- | --- | --- |
| SQL migration execution against PostgreSQL | **Pending (Not Executed)** | Neither `supabase`, `psql`, `docker`, nor `pg_isready` is installed locally, and no `.env.local` or remote Supabase project exists yet |
| Live RLS & `anon` write-denial verification | **Pending (Not Executed)** | Requires a live Supabase/PostgreSQL development database with migrations applied |
| `GET /api/health/database` connected (`200`) check | **Pending (Not Executed)** | Requires valid `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` in `.env.local` |
| `supabase gen types` comparison against live schema | **Pending (Not Executed)** | Requires linked Supabase project |

---

## 6. Remaining Manual Setup Steps

1. Create a Supabase development project (PostgreSQL 15+ recommended/default).
2. Copy `.env.example` to `.env.local` and populate `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`, and (when needed) `SUPABASE_SERVICE_ROLE_KEY`.
3. Apply all three migrations in `supabase/migrations/` in numerical order via Supabase CLI or SQL Editor.
4. Review **Database → Advisors → Security Advisor** in the Supabase Dashboard.
5. Verify RLS policies against real draft vs. published test rows in a dev project (and confirm `anon` writes fail).
6. Run `npm run dev` and request `http://localhost:3000/api/health/database` to confirm `HTTP 200` and `"status": "connected"`.
7. Optionally regenerate `src/lib/supabase/database.types.ts` via `supabase gen types typescript` to cross-verify handwritten types against the live schema.

---

## 7. Known Limitations

1. **No live database verified yet:** SQL migrations were carefully authored and reviewed for PostgreSQL 15+/Supabase compatibility, but have **not** yet been executed against a live PostgreSQL server because local CLI/Docker tooling and Supabase credentials are absent.
2. **No curator/admin Auth policies yet:** Write access is intentionally locked down for `anon` and `authenticated`. Role-based Auth and write policies belong to Phase 4.
3. **No seed data or dataset ingestion:** Zero fabricated rows or external AMR datasets were loaded; Phase 3 provides schema and client foundation only.
4. **No UI data binding:** Dashboard KPI cards, map, explorer, trends, datasets, and research views continue to render honest empty states (`—`) until future phases connect verified published data.
5. **Hand-authored `database.types.ts`:** Types match the SQL migrations directly and compile strictly with `@supabase/supabase-js@2.121.0`; re-verify with `supabase gen types` after live migration application.
6. **Health endpoint uses `datasets` table check:** `checkSupabaseConnection()` checks connectivity and schema existence via a `HEAD` count on `public.datasets`, which does not individually inspect every column or RLS policy.

---

**Phase 3 Status:** Complete pending manual Supabase project setup and live migration verification. Work is **STOPPED** here awaiting your explicit approval before proceeding to Phase 4.
