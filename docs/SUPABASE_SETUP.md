# AMR Sentinel — Supabase Setup Guide

This guide explains how to provision a Supabase PostgreSQL project, apply the version-controlled AMR Sentinel migrations, configure local environment variables, and verify database connectivity.

> **Security:** Never commit `.env.local`, API keys, database passwords, or `SUPABASE_SERVICE_ROLE_KEY` to version control. Never prefix `SUPABASE_SERVICE_ROLE_KEY` with `NEXT_PUBLIC_`.

---

## 1. Create a Supabase Project

1. Sign in to [https://supabase.com/dashboard](https://supabase.com/dashboard).
2. Click **New project**.
3. Choose your organization and configure:
   - **Name:** `amr-sentinel-dev` (use separate projects or branches for staging/production later).
   - **Database Password:** Generate and store a strong password in a password manager.
   - **Region:** Select the region closest to your development or deployment target.
   - **PostgreSQL version:** Use the default supported release (PostgreSQL 15 or newer is required for `security_invoker = true` on views).
4. Wait for the project provisioning to complete.

---

## 2. Configure Local Environment Variables

1. Copy `.env.example` to `.env.local`:

   ```powershell
   Copy-Item .env.example .env.local
   ```

   On macOS/Linux:

   ```bash
   cp .env.example .env.local
   ```

2. Open **Supabase Dashboard → Project Settings → API** and populate `.env.local`:

   | Variable | Where to find it | Exposure |
   | --- | --- | --- |
   | `NEXT_PUBLIC_SITE_URL` | `http://localhost:3000` for local development | Public |
   | `NEXT_PUBLIC_SUPABASE_URL` | Project URL (`https://<ref>.supabase.co`) | Public |
   | `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Project `anon` / `public` key | Public (RLS-enforced) |
   | `SUPABASE_SERVICE_ROLE_KEY` | Project `service_role` key | **Server-only secret** |
   | `CRON_SECRET` | Generate when configuring Supabase Cron in Phase 5+ | **Server-only secret** |

3. Confirm `.env.local` is ignored by Git:

   ```bash
   git status
   ```

   `.env.local` must **never** appear as untracked or staged.

---

## 3. Apply Database Migrations

Apply the three migrations in exact numerical order:

1. `supabase/migrations/20261230000001_initial_amr_schema.sql`
2. `supabase/migrations/20261230000002_indexes_and_constraints.sql`
3. `supabase/migrations/20261230000003_rls_and_security.sql`

### Option A — Supabase CLI (Recommended)

Install the Supabase CLI if not already available, then link and push:

```bash
# Authenticate with Supabase
supabase login

# Link this repository to your remote Supabase project
supabase link --project-ref <your-project-ref>

# Push all pending migrations in supabase/migrations/
supabase db push
```

Optional — verify local/remote diff and inspect Security Advisor warnings:

```bash
supabase db diff
```

### Option B — Supabase SQL Editor (No CLI Required)

1. Open **Supabase Dashboard → SQL Editor → New query**.
2. Paste and execute the entire contents of `20261230000001_initial_amr_schema.sql`.
3. Paste and execute `20261230000002_indexes_and_constraints.sql`.
4. Paste and execute `20261230000003_rls_and_security.sql`.
5. Confirm all 7 tables and the `published_resistance_observations` view appear in **Table Editor / Database → Tables**.

---

## 4. Verify RLS & Schema Security

After applying migrations:

1. Open **Database → Advisors → Security Advisor** in Supabase Dashboard. Confirm there are no critical warnings (all 7 tables have RLS enabled; `set_updated_at()` sets `search_path = ''`; `published_resistance_observations` uses `security_invoker = true`).
2. Confirm anonymous access cannot write or read unpublished data using SQL Editor or a test `anon` client query:
   - `INSERT` as `anon` must fail with a permission / RLS error.
   - `SELECT` on tables containing only `is_published = false` rows must return `0` rows for `anon`.

---

## 5. Verify Next.js Connection Locally

1. Start the development server:

   ```bash
   npm run dev
   ```

2. Request the read-only health endpoint:

   ```powershell
   Invoke-RestMethod http://localhost:3000/api/health/database
   ```

   Expected JSON response statuses:
   - `200` + `"status": "connected"`: Environment variables are valid, Supabase is reachable, and the `datasets` table exists.
   - `503` + `"status": "not_configured"`: `.env.local` is missing or empty.
   - `503` + `"status": "invalid_config"`: One or more variables contain placeholders or an invalid URL/key.
   - `503` + `"status": "schema_missing"`: Supabase connected, but migrations have not been applied yet (`42P01` / `PGRST205`).
   - `503` + `"status": "connection_error"`: Network, credential, or PostgREST failure.

---

## 6. Regenerating TypeScript Types (Optional After Schema Changes)

When the remote project is linked and migrations are applied, you can verify or regenerate `src/lib/supabase/database.types.ts` directly from the live schema:

```bash
supabase gen types typescript --project-id <your-project-ref> > src/lib/supabase/database.types.ts
```

Re-run `npm run typecheck` and `npm run lint` after regenerating types.
