# AMR Sentinel — Phase 4.4 Report: Live Authentication Infrastructure & RBAC Architecture

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4.4 — Live Authentication Infrastructure & RBAC Planning  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **PLANNING COMPLETE — Awaiting Approval Before SQL Execution or Live Auth Implementation**

---

## Executive Summary

This architecture specification defines the complete live authentication, session management, Role-Based Access Control (RBAC), approval workflow, proposed Migration `0006` schema, safe initial admin provisioning, UI integration plan, testing matrix, and rollback procedure for **AMR Sentinel**.

It builds directly on:
- Existing live Supabase migrations `0001`–`0005` (read in full; **unmodified**).
- Existing Supabase server helpers (`src/lib/supabase/env.ts`, `src/lib/supabase/server.ts`, `src/lib/supabase/database.types.ts`).
- Existing Phase 4.2/4.3 mock UI components (`src/app/login`, `src/app/account`, `src/app/review`, `src/components/auth/*`, `src/components/review/*`).
- Next.js `16.5.3` `src/proxy.ts` convention verified in `node_modules/next/dist/docs/app/getting-started/proxy.md`.

### Strict Restrictions Honored
- **Planning only:** No SQL executed, no live Supabase changes, no migrations created or applied.
- **Pilot data protected:** All **`164`** staged 2023 pilot observations remain pending, ineligible, and unpublished.
- **Existing migrations untouched:** `0001`–`0005` were not modified.
- **No live auth implemented & no credentials exposed:** `.env.local` remains untouched.

---

## 1. Role Taxonomy & Reconciliation With Existing Mock UI

### Approved Role Model
| Principal | Stored in `public.user_roles`? | Purpose |
| --- | :---: | --- |
| **Anonymous (`anon`)** | No (`user = null`) | Public read-only access to explicitly published surveillance data (`published_resistance_observations`, `published_surveillance_observations`, published reference rows). |
| **`researcher`** | Yes (`'researcher'`) | Authenticated researcher account with own `/account` profile and future saved queries/export features. Same read scope as `anon` on surveillance data (published only). |
| **`curator`** | Yes (`'curator'`) | Inspects unpublished staging observations & unpublished reference records; performs audit-logged quality review transitions (`verified`, `flagged`, `excluded`) and proposes `publication_eligible`. Cannot publish or manage roles. |
| **`admin`** | Yes (`'admin'`) | All `curator` capabilities plus single-row publication approval (`is_published`), parent dataset/reference publication, and user role administration (with last-admin lockout safeguard). |

> **Reconciliation with Phase 4.2/4.3 mock UI:** `src/lib/mock/auth-preview.ts` and `src/components/auth/RoleBadge.tsx` currently include a 4th `viewer` badge. During Phase 4.5+ implementation, `viewer` will be removed from the authenticated role enum so the UI matches the 3 approved database roles (`researcher`, `curator`, `admin`), while unauthenticated sessions represent anonymous public access.

> **Default privilege for new authenticated users without a role row:** Any account in `auth.users` that has not yet been assigned a role row receives **zero elevated privileges** (strictly equivalent to `anon` on surveillance tables; can read/edit only their own `user_profiles` row).

---

## 2. Role Permission Matrix

| Capability / Resource | Anonymous (`anon`) | `researcher` | `curator` | `admin` | Enforcement Layer |
| --- | :---: | :---: | :---: | :---: | --- |
| Read published observations & views (`is_published = true`, `publication_eligible = true`, `verified`) | Allow | Allow | Allow | Allow | Existing RLS `0005` + `security_invoker` views |
| Read published reference rows (`countries`, `regions`, `organisms`, `antibiotics`, `data_sources`, `datasets`) | Allow | Allow | Allow | Allow | Existing RLS `0003`/`0004` |
| Read unpublished staging rows (including the `164` pilot rows) | Deny (`0` rows) | Deny (`0` rows) | Allow | Allow | Additive `0006` SELECT policy (`has_role`) |
| Read unpublished reference rows & draft datasets | Deny (`0` rows) | Deny (`0` rows) | Allow | Allow | Additive `0006` SELECT policy (`has_role`) |
| Direct `INSERT` / `UPDATE` / `DELETE` on `resistance_observations` or reference tables | Deny (`42501`) | Deny (`42501`) | Deny (`42501`) | Deny (`42501`) | Existing `REVOKE` from `0003`/`0004` retained |
| Change observation `data_quality_status` (`pending`/`verified`/`flagged`/`excluded`) | Deny | Deny | Allow (via RPC) | Allow (via RPC) | `curator_review_observation()` + mandatory rationale + `audit_events` |
| Toggle `publication_eligible` (on `verified` row with non-NULL `reported_measure_type`) | Deny | Deny | Allow (via RPC) | Allow (via RPC) | `curator_review_observation()` + mandatory rationale + `audit_events` |
| Edit raw scientific measurements (`n`, `N`, `%`, polarity, footnotes, source refs) | Deny | Deny | Deny | Deny *(separate future pipeline)* | Column immutability enforced by omitting direct `UPDATE` |
| Set `is_published = true` / `false` on an observation | Deny | Deny | Deny | Allow (via RPC) | `admin_set_observation_publication()` + `obs_publication_gate` + `audit_events` |
| Publish parent `dataset` / reference records | Deny | Deny | Deny | Allow (via RPC) | `admin_set_dataset_publication()` *(or Phase 4.6 RPC)* + `audit_events` |
| Read/update own `user_profiles` (`display_name`, `institution`) | Deny | Allow (own) | Allow (own) | Allow (own) | `user_profiles` RLS (`auth.uid() = user_id`) |
| Read own `user_roles` | Deny | Allow (own) | Allow (own) | Allow (all) | `user_roles` RLS |
| Modify `user_roles` (grant/revoke) | Deny | Deny | Deny | Allow (via RPC) | `admin_set_user_role()` + last-admin safeguard + `audit_events` |
| Read `audit_events` | Deny | Deny | Allow (obs/dataset events) | Allow (all events) | `audit_events` RLS (append-only; zero `UPDATE`/`DELETE`) |
| Access `/account` route | Redirect `/login` | Allow | Allow | Allow | `proxy.ts` + Server Component `getUser()` |
| Access `/review` route | Redirect `/login` | `403` state | Allow | Allow | `proxy.ts` + Server Component `requireRole()` + RLS |

### Key Security Design Decision: Narrow RPCs Instead of Broad Table `UPDATE`
Because Migrations `0003` and `0004` already revoke `INSERT`/`UPDATE`/`DELETE`/`TRUNCATE` on all 7 core tables from `anon` and `authenticated`, **Migration `0006` intentionally keeps those write revokes in place**. All curation, publishing, and role mutations flow exclusively through audited `SECURITY DEFINER` RPC functions (`SET search_path = ''`) that:
1. Verify `auth.uid()` is non-null.
2. Verify `public.has_role(...)` (or `is_admin()`).
3. Require a non-blank `p_rationale` (`length(btrim(p_rationale)) >= 5`).
4. Enforce state-machine invariants (`obs_publication_gate`, non-null `reported_measure_type`, last-admin guard).
5. Atomically insert an append-only row into `public.audit_events` inside the same PostgreSQL transaction.

This prevents a curator JWT (even via direct PostgREST calls) from tampering with raw scientific measurements, bypassing audit logging, or flipping `is_published`.

---

## 3. Authentication & Session Architecture (Next.js `16.5.3` App Router)

### 3.1 Minimal Dependency Addition
- Add **`@supabase/ssr`** (keeping existing `@supabase/supabase-js@2.121.0`).
- **No service-role key required** for normal user login, profile management, curation, or publishing! All authorized actions execute under the caller's verified JWT cookie and PostgreSQL RLS/RPCs. Keep `SUPABASE_SERVICE_ROLE_KEY` server-only (and absent from browser bundles).

### 3.2 File Layout (Planned — Not Yet Created)
- `src/lib/supabase/client.ts` — `createBrowserClient<Database>(url, anonKey)` using public env vars only (for client-side password sign-in/sign-out/reset triggers).
- `src/lib/supabase/server-auth.ts` — request-scoped `createServerClient<Database>(url, anonKey, { cookies })` reading/writing cookies via `next/headers`, plus Data Access Layer helpers:
  - `getCurrentUser()`: calls `supabase.auth.getUser()` (never trusting `getSession()` alone on the server).
  - `getCurrentUserContext()`: returns `{ user, profile, roles }` or `null`.
  - `requireAuthenticatedUser(nextPath)`: redirects to `/login?next=...` if unauthenticated.
  - `requireRole(allowedRoles)`: checks `roles`; renders a safe `403 Forbidden` state or throws typed error for Server Actions.
- `src/lib/auth/redirects.ts` — strict `sanitizeNextPath(raw)` allowing only internal relative paths (`/^\/(?!\/)/`) to prevent open redirects.
- `src/proxy.ts` — **Next.js 16 Proxy** (replaces `middleware.ts`, per `node_modules/next/dist/docs/app/getting-started/proxy.md`):
  - Refreshes Supabase auth cookies on matching requests.
  - Performs **optimistic** redirects only: unauthenticated requests to `/account` or `/review` redirect to `/login?next=<path>`.
  - Excludes static assets (`_next/static`, `_next/image`, `favicon.ico`, image extensions).
  - Never used as the sole authorization boundary.
- `src/app/auth/callback/route.ts` — handles PKCE code exchange (`exchangeCodeForSession`) for invite acceptance and password-recovery links, then redirects via `sanitizeNextPath()`.
- `src/app/actions/auth.ts` & `src/app/actions/curation.ts` — Server Actions validating input, invoking `supabase.auth` / RPCs, revalidating paths, and returning typed safe errors (zero leaked stack traces or secrets).

### 3.3 Authentication & Session Lifecycle Flow

```mermaid
sequenceDiagram
  actor U as Researcher / Curator / Admin
  participant B as Browser
  participant P as Next.js src/proxy.ts
  participant S as Server Component / Action
  participant A as Supabase Auth
  participant D as PostgreSQL (RLS & RPCs)

  U->>B: Open /login & submit email + password
  B->>S: Server Action signInWithPassword()
  S->>A: Verify credentials (invite-only, signup disabled)
  A-->>S: Access + Refresh JWT cookies (HttpOnly, SameSite=Lax, Secure in prod)
  S-->>B: Set cookies + redirect via sanitizeNextPath()
  B->>P: Request /review
  P->>A: Refresh session cookie if expiring (optimistic check)
  P->>S: Forward request with refreshed cookie headers
  S->>A: supabase.auth.getUser() (authoritative server check)
  S->>D: Query staging rows / call RPC with user JWT
  D->>D: Evaluate RLS has_role() & atomic audit_events insert
  D-->>S: Authorized rows or 42501/error
  S-->>B: Render role-gated page
```

### 3.4 Cookie & Auth Provider Settings (Supabase Dashboard)
- **Disable public signups** (*Authentication → Providers → Email → Allow new users to sign up = OFF*).
- **Confirm email** enabled for invited accounts.
- **Site URL & Redirect URLs:** configure `http://localhost:3000/auth/callback` (dev) and exact production Vercel origin `https://<domain>/auth/callback` (no wildcards in prod).
- **Password policy:** minimum length `12` characters recommended; require non-enumerating errors (`"Invalid email or password."`, `"If an account matches this email, a reset link has been sent."`).
- **MFA (TOTP):** recommended for `admin` accounts once initial auth flow is verified (or Phase 8 hardening).

---

## 4. Proposed Migration `0006` Schema Design

**Planned path (not created yet):** `supabase/migrations/20261230000006_auth_and_roles.sql`  
**Compatibility:** Additive, single `BEGIN ... COMMIT` transaction, reuses existing `public.set_updated_at()` from Migration `0004`, leaves Migrations `0001`–`0005` untouched, and does **not** alter any of the `164` staged pilot rows.

### 4.1 New Tables

#### `public.user_profiles`
| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `user_id` | `uuid` | `PK`, `REFERENCES auth.users(id) ON DELETE CASCADE` | 1:1 with Supabase Auth user |
| `display_name` | `text` | `NOT NULL`, `CHECK (btrim(display_name) <> '' AND char_length(display_name) <= 100)` | Editable by owner |
| `institution` | `text` | `NULL`, `CHECK (institution IS NULL OR char_length(institution) <= 160)` | Optional affiliation |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT timezone('utc', now())` | Immutable creation time |
| `updated_at` | `timestamptz` | `NOT NULL DEFAULT timezone('utc', now())` | Maintained by existing `public.set_updated_at()` trigger |

#### `public.user_roles`
| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `user_id` | `uuid` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Composite PK part 1 |
| `role` | `text` | `NOT NULL`, `CHECK (role IN ('researcher', 'curator', 'admin'))` | Composite PK part 2 |
| `granted_by` | `uuid` | `NULL`, `REFERENCES auth.users(id) ON DELETE SET NULL` | `NULL` only for initial manual SQL bootstrap |
| `granted_at` | `timestamptz` | `NOT NULL DEFAULT timezone('utc', now())` | Grant timestamp |

*Primary key:* `(user_id, role)`. *Index:* `idx_user_roles_role ON public.user_roles (role)` for fast admin counts.

#### `public.audit_events` *(Append-Only)*
| Column | Type | Constraints | Notes |
| --- | --- | --- | --- |
| `id` | `uuid` | `PK`, `DEFAULT gen_random_uuid()` | Immutable event ID |
| `actor_id` | `uuid` | `NULL`, `REFERENCES auth.users(id) ON DELETE SET NULL` | Caller (`auth.uid()`), `NULL` for manual bootstrap |
| `entity_type` | `text` | `NOT NULL`, `CHECK (entity_type IN ('observation', 'dataset', 'reference', 'user_role', 'user_profile'))` | Audited target type |
| `entity_id` | `text` | `NOT NULL`, `CHECK (btrim(entity_id) <> '')` | UUID or key string |
| `action` | `text` | `NOT NULL`, `CHECK (btrim(action) <> '')` | e.g., `review_status_changed`, `publication_toggled`, `role_granted`, `initial_admin_bootstrap` |
| `previous_state` | `jsonb` | `NULL`, `CHECK (previous_state IS NULL OR jsonb_typeof(previous_state) = 'object')` | Before snapshot |
| `next_state` | `jsonb` | `NOT NULL`, `CHECK (jsonb_typeof(next_state) = 'object')` | After snapshot |
| `rationale` | `text` | `NOT NULL`, `CHECK (char_length(btrim(rationale)) >= 5)` | Mandatory justification note |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT timezone('utc', now())` | UTC timestamp |

*Indexes:* `idx_audit_events_entity (entity_type, entity_id, created_at DESC)`, `idx_audit_events_actor (actor_id, created_at DESC)`.

### 4.2 Role Helper Functions (`SECURITY DEFINER`, `SET search_path = ''`)
- `public.has_role(p_role text) RETURNS boolean` (`STABLE`): checks `EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = p_role)`. Revoke execute from `PUBLIC`, grant to `authenticated`.
- `public.has_any_role(p_roles text[]) RETURNS boolean` (`STABLE`): checks `role = ANY(p_roles)` for the current `auth.uid()`.
- *Why `SECURITY DEFINER`?* Prevents infinite RLS recursion when policies on `user_roles` or `resistance_observations` inspect `public.user_roles`. Always pinned with `SET search_path = ''` and fully schema-qualified table names.

### 4.3 Optional Profile Auto-Provisioning Trigger
- `public.handle_new_auth_user()` trigger `AFTER INSERT ON auth.users` inserting a minimal `public.user_profiles` row (defaulting `display_name` from `raw_user_meta_data->>'display_name'` or safe fallback `'AMR Researcher'`). **Never inserts into `public.user_roles`**—roles are always granted explicitly.

### 4.4 RLS Policies & Privileges Summary
- **`user_profiles`:** RLS enabled. `SELECT`/`UPDATE` own row (`auth.uid() = user_id`), `admin` may `SELECT` all profiles. `INSERT`/`DELETE` revoked from `anon`/`authenticated` (created via trigger or admin flow).
- **`user_roles`:** RLS enabled. `SELECT` own rows or all rows if `has_role('admin')`. **All direct `INSERT`/`UPDATE`/`DELETE` revoked** from `anon`/`authenticated` (mutations strictly via `admin_set_user_role()` RPC).
- **`audit_events`:** RLS enabled. `SELECT` allowed to `admin` (all) and `curator` (where `entity_type IN ('observation', 'dataset', 'reference')`). **All direct `INSERT`/`UPDATE`/`DELETE`/`TRUNCATE` revoked** from `anon`/`authenticated` (append-only via RPCs; zero deletion/editing!).
- **Existing 7 surveillance/reference tables:** Existing `SELECT` published policies **unchanged**; add permissive `FOR SELECT TO authenticated` policies gated by `public.has_any_role(ARRAY['curator', 'admin'])` so curators/admins can inspect unpublished staging rows and their unpublished reference metadata (`countries`, `data_sources`, `datasets`, `organisms`, `antibiotics`). All write revokes retained.

### 4.5 Transactional `SECURITY DEFINER` RPCs
1. `public.curator_review_observation(p_observation_id uuid, p_next_status text, p_publication_eligible boolean, p_rationale text)`
   - Allowed roles: `curator`, `admin`.
   - Validates `p_next_status IN ('pending', 'verified', 'flagged', 'excluded')`.
   - Enforces: `p_publication_eligible = true` requires `p_next_status = 'verified'` and `reported_measure_type IS NOT NULL`.
   - Rejects changing `publication_eligible` to `false` on an already-published row (must unpublish first as `admin`).
   - Updates only `data_quality_status`, `publication_eligible`, and `updated_at` — **never modifies `is_published` or raw measurements**.
   - Atomically appends to `public.audit_events`.
2. `public.admin_set_observation_publication(p_observation_id uuid, p_is_published boolean, p_rationale text)`
   - Allowed roles: `admin` only.
   - If `p_is_published = true`, asserts `data_quality_status = 'verified'`, `publication_eligible = true`, `reported_measure_type IS NOT NULL` (also guarded by existing `obs_publication_gate` CHECK constraint).
   - Updates `is_published` and atomically appends to `public.audit_events`.
   - *Reminder:* Parent `datasets.is_published` & `status = 'published'` and published reference rows are **still** required before any observation appears to `anon` / `researcher`.
3. `public.admin_set_user_role(p_target_user_id uuid, p_role text, p_enabled boolean, p_rationale text)`
   - Allowed roles: `admin` only.
   - Validates `p_role IN ('researcher', 'curator', 'admin')`.
   - **Last-admin safeguard:** refuses to revoke `'admin'` if doing so would leave `0` rows with `role = 'admin'`.
   - Inserts or deletes the `(user_id, role)` row and atomically appends to `public.audit_events`.

---

## 5. Curation & Publication Approval Workflow

```mermaid
flowchart LR
  P["pending (unpublished, ineligible)"] -->|"Curator: Verify + rationale"| V["verified (ineligible)"]
  P -->|"Curator: Flag + rationale"| F["flagged (ineligible)"]
  P -->|"Curator: Exclude + rationale"| E["excluded (ineligible)"]
  F -->|"Curator: Resolve & Verify"| V
  F -->|"Curator: Exclude"| E
  V -->|"Curator: Mark Eligible (measure type != NULL)"| VE["verified + publication_eligible = true"]
  VE -->|"Admin only: Publish single row + rationale"| PUB["is_published = true (visible only if dataset & refs published)"]
  PUB -->|"Admin only: Unpublish + rationale"| VE
```

- **No bulk publish** in initial live release: forces deliberate scientific verification of every row (especially `S`/`I` polarity and `n < 30` / suppressed `%` rows).
- **Quarantined rows stay isolated:** The `18` pilot quarantine rows and `9,289` legacy master CSV rows are not in Supabase and cannot enter this workflow.

---

## 6. Safe Initial Administrator Provisioning

1. **No bootstrap API endpoint** and **no default seeded password**.
2. **Step A (Supabase Dashboard):** Go to *Authentication → Settings* and disable public signups. Go to *Authentication → Users → Add user / Invite* and create the project owner's admin account with a strong unique password. Copy the generated `user_id` UUID (never commit it).
3. **Step B (One-time manual SQL in Supabase SQL Editor):** Insert the initial `'admin'` row and matching audit event atomically, guarded against accidental re-runs:
   ```sql
   -- Template only — DO NOT execute during Phase 4.4
   BEGIN;
     INSERT INTO public.user_profiles (user_id, display_name, institution)
     VALUES ('<ADMIN_UUID>', '<ADMIN_NAME>', '<INSTITUTION>')
     ON CONFLICT (user_id) DO NOTHING;

     INSERT INTO public.user_roles (user_id, role, granted_by)
     VALUES ('<ADMIN_UUID>', 'admin', NULL)
     ON CONFLICT (user_id, role) DO NOTHING;

     INSERT INTO public.audit_events (
       actor_id, entity_type, entity_id, action, previous_state, next_state, rationale
     ) VALUES (
       NULL, 'user_role', '<ADMIN_UUID>', 'initial_admin_bootstrap',
       NULL, jsonb_build_object('role', 'admin'),
       'Manual initial administrator provisioning via Supabase SQL Editor.'
     );
   COMMIT;
   ```
4. **Step C (Verify & Harden):** Sign in via `/login`, confirm `/account` shows `Admin` and `/review` loads the `164` unpublished staging rows (still `0` published!), then enroll MFA (TOTP) in a future hardening step.

---

## 7. Integration Plan With Existing Mock UI

| Existing File | Planned Phase 4.5+ Change |
| --- | --- |
| `src/components/auth/RoleBadge.tsx` | Remove `viewer` variant; support exact 3 roles: `researcher`, `curator`, `admin`. |
| `src/lib/mock/auth-preview.ts` | Remove once live Server Component queries replace mock profile/rows (keep test fixtures isolated in test files if needed). |
| `src/app/login/page.tsx` & `LoginForm.tsx` | Wire to real `signInWithPassword` and `resetPasswordForEmail` Server Actions, preserve `?next=` via `sanitizeNextPath()`, remove preview disclaimers once live. |
| `src/app/account/page.tsx` & `AccountProfileForm.tsx` | Load live `user_profiles` + `user_roles` via `requireAuthenticatedUser("/account")`; wire `Save changes` to profile update Server Action; wire `Sign out` to `signOut()`. |
| `src/components/auth/UserMenu.tsx`, `AppShell.tsx`, `AppSidebar.tsx`, `MobileNavigation.tsx` | Accept server-fetched `userSummary: { displayName, email, initials, roles } | null` from `src/app/layout.tsx` (or `(shell)/layout.tsx` if route-group split is adopted). Logged-out users see `Sign in`; `Curation` nav group renders only when roles include `curator` or `admin`. |
| `src/app/review/page.tsx`, `ReviewWorkspace.tsx`, `ProvenanceDrawer.tsx` | Gate via `requireRole(['curator', 'admin'])`; replace 5 mock rows with server-paginated queries against live staging tables (`164` pilot rows, still unpublished!); wire `ProvenanceDrawer` action buttons to `curator_review_observation` / `admin_set_observation_publication` RPCs with mandatory rationale + confirmation modal; bind `AuditTimeline` to `public.audit_events`. |
| `src/lib/supabase/database.types.ts` | Add TypeScript definitions for `user_profiles`, `user_roles`, `audit_events`, and the 3 RPC functions. |

---

## 8. Implementation Milestones (Post-Approval)

| Milestone | Scope | Gate Before Proceeding |
| --- | --- | --- |
| **M1 — Draft Migration `0006` & Verification SQL** | Write `supabase/migrations/20261230000006_auth_and_roles.sql` and `supabase/verification/verify_migration_0006.sql` (read-only + rolled-back negative tests). | User review & manual execution in Supabase SQL Editor. |
| **M2 — Verify `0006` & Bootstrap First Admin** | Run `verify_migration_0006.sql`; confirm all `164` rows remain unpublished and `anon` sees `0`; manually provision initial `admin`. | CSV verification results confirmed. |
| **M3 — Auth Core (`@supabase/ssr` + `proxy.ts`)** | Install `@supabase/ssr`; add `client.ts`, `server-auth.ts`, `redirects.ts` (+ unit tests), `src/proxy.ts`, `/auth/callback`, Server Actions. | `lint`, `typecheck`, `build`, redirect tests pass. |
| **M4 — Wire `/login`, `/account`, Navigation Shell** | Replace mock user menu/sidebar/drawer/forms with real server-fetched session state; remove `viewer` role badge; keep `AppShell` responsive. | Manual login/edit/sign-out/logout QA passed. |
| **M5 — Wire Read-Only `/review` Staging Viewer** | Connect `/review` to real staging query (read-only first!) for `curator`/`admin` only; verify `anon`/`researcher` blocked; inspect `164` pilot rows. | Confirm `0` rows published & `0` mutations. |
| **M6 — Enable Audited Curation & Admin Publish RPCs** | Enable `ProvenanceDrawer` transitions + admin single-row publish modal + `AuditTimeline` backed by `audit_events`. | End-to-end RBAC & audit tests pass (`docs/PHASE_04_AUTH_REPORT.md`). |

---

## 9. Verification & Negative Testing Checklist

### Database / RLS Negative Tests (to run in Supabase SQL Editor inside `BEGIN ... ROLLBACK`)
- [ ] `anon` `SELECT count(*) FROM public.resistance_observations` returns **`0`** (all `164` pilot rows invisible).
- [ ] `anon` `SELECT count(*) FROM public.published_surveillance_observations` returns **`0`**.
- [ ] `researcher` JWT `SELECT count(*) FROM public.resistance_observations` returns **`0`**.
- [ ] `researcher` calling `curator_review_observation(...)` raises permission denied.
- [ ] `researcher` or `curator` direct `UPDATE public.resistance_observations` / `INSERT INTO public.user_roles` raises `42501`.
- [ ] `curator` JWT `SELECT count(*) FROM public.resistance_observations` returns **`164`** (and sees unpublished reference metadata).
- [ ] `curator` calling `admin_set_observation_publication(...)` raises permission denied.
- [ ] `curator` calling `admin_set_user_role(...)` raises permission denied.
- [ ] `curator` calling `curator_review_observation(...)` with blank rationale (`''` or `'ok'`) fails validation.
- [ ] `curator` calling `curator_review_observation(...)` with `p_publication_eligible = true` and `p_next_status = 'pending'` fails validation.
- [ ] `admin` calling `admin_set_user_role(...)` to remove the sole remaining `'admin'` fails last-admin guard.
- [ ] Valid `curator_review_observation(...)` inside `BEGIN ... ROLLBACK` updates status and writes matching `audit_events` row atomically, then rolls back cleanly so `164` rows remain `pending` / unpublished.

### Application & Security Checks
- [ ] `sanitizeNextPath()` rejects `https://evil.example`, `//evil.example`, `javascript:...`, and accepts `/account`, `/review?page=2`.
- [ ] Opening `/account` or `/review` logged out redirects to `/login?next=...`.
- [ ] Opening `/review` as `researcher` returns `403` state without leaking staging counts or rows.
- [ ] `SUPABASE_SERVICE_ROLE_KEY` never appears in client bundles (`grep` / build inspection).
- [ ] `npm run lint`, `npm run typecheck`, `npm run build`, and all `22` data tests remain green.

---

## 10. Rollback Procedure (Migration `0006`)

If Migration `0006` needs to be reverted before production use, execute in Supabase SQL Editor (non-destructive to Migrations `0001`–`0005` and the `164` pilot observations):

```sql
BEGIN;
  -- 1. Drop RPC functions
  DROP FUNCTION IF EXISTS public.admin_set_user_role(uuid, text, boolean, text);
  DROP FUNCTION IF EXISTS public.admin_set_observation_publication(uuid, boolean, text);
  DROP FUNCTION IF EXISTS public.curator_review_observation(uuid, text, boolean, text);

  -- 2. Drop additive curator/admin SELECT policies on existing 7 tables
  DROP POLICY IF EXISTS resistance_observations_select_staging_roles ON public.resistance_observations;
  DROP POLICY IF EXISTS datasets_select_staging_roles ON public.datasets;
  DROP POLICY IF EXISTS data_sources_select_staging_roles ON public.data_sources;
  DROP POLICY IF EXISTS countries_select_staging_roles ON public.countries;
  DROP POLICY IF EXISTS regions_select_staging_roles ON public.regions;
  DROP POLICY IF EXISTS organisms_select_staging_roles ON public.organisms;
  DROP POLICY IF EXISTS antibiotics_select_staging_roles ON public.antibiotics;

  -- 3. Drop auth trigger & helper functions
  DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
  DROP FUNCTION IF EXISTS public.handle_new_auth_user();
  DROP FUNCTION IF EXISTS public.has_any_role(text[]);
  DROP FUNCTION IF EXISTS public.has_role(text);

  -- 4. Drop new RBAC & audit tables (does NOT touch auth.users or AMR tables)
  DROP TABLE IF EXISTS public.audit_events;
  DROP TABLE IF EXISTS public.user_roles;
  DROP TABLE IF EXISTS public.user_profiles;

  NOTIFY pgrst, 'reload schema';
COMMIT;
```

**Application rollback:** Revert the Git commit(s) for M3–M6 to restore presentation-only state; uninstall `@supabase/ssr` if reverting M3. Verify `GET /api/health/database` and confirm `published_surveillance_observations` returns `0` rows.

---

**Phase 4.4 Status:** **PLANNING COMPLETE.** Zero SQL executed, zero live database changes, zero published observations, and migrations `0001`–`0005` untouched. Work is **STOPPED** awaiting your approval to proceed to **Milestone 1 (Draft Migration `0006` SQL & Verification Script)**.
