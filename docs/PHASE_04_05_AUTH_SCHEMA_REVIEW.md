# AMR Sentinel — Phase 4.5 Report: Authentication Schema Review

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4.5 — Authentication Schema Documentation *(Documentation & Pre-Implementation Review)*  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **DOCUMENTATION COMPLETE — Awaiting Review & Decision Sign-Off Before Drafting Migration `0006`**

---

## Executive Summary

This document consolidates the table-level specification, entity relationships, RLS/privilege model, expected verification outcomes, and open design decisions for the proposed **Migration `0006`** authentication, RBAC, and audit schema defined in `docs/PHASE_04_04_AUTH_ARCHITECTURE_REPORT.md`.

### Restrictions Honored
- **Documentation only:** Zero SQL executed, zero migration files created.
- **Existing migrations preserved:** `0001`–`0005` unmodified.
- **Live database & staging data untouched:** All **`164`** live 2023 pilot observations remain `pending`, `publication_eligible = false`, and `is_published = false`.
- **No credentials exposed.**

---

## 1. Proposed Table Specifications (Migration `0006`)

All three tables reside in the `public` schema, enable Row Level Security (RLS), and integrate cleanly with Supabase's managed `auth.users` table and existing `public.set_updated_at()` trigger function (Migration `0004`).

### 1.1 `public.user_profiles`

Stores non-sensitive researcher/curator profile metadata linked 1:1 with `auth.users`. Email addresses and credentials remain exclusively in `auth.users`.

| Column | Type | Nullable | Default | Constraints & Notes |
| --- | --- | :---: | --- | --- |
| `user_id` | `uuid` | No | — | `PK`, `FK → auth.users(id) ON DELETE CASCADE` |
| `display_name` | `text` | No | — | `CHECK (btrim(display_name) <> '' AND char_length(display_name) <= 100)` |
| `institution` | `text` | Yes | `NULL` | `CHECK (institution IS NULL OR char_length(institution) <= 160)` |
| `created_at` | `timestamptz` | No | `timezone('utc', now())` | Immutable creation timestamp |
| `updated_at` | `timestamptz` | No | `timezone('utc', now())` | Maintained by `trg_user_profiles_set_updated_at` → `public.set_updated_at()` |

- **Grants:** `REVOKE INSERT, UPDATE, DELETE, TRUNCATE FROM anon, authenticated; GRANT SELECT, UPDATE (display_name, institution) ON public.user_profiles TO authenticated;` *(column-level `UPDATE` prevents modifying `user_id` or `created_at`!)*.
- **RLS Policies:**
  - `user_profiles_select_own`: `FOR SELECT TO authenticated USING (auth.uid() = user_id)`.
  - `user_profiles_select_admin`: `FOR SELECT TO authenticated USING (public.has_role('admin'))`.
  - `user_profiles_update_own`: `FOR UPDATE TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id)`.
- **Zero anonymous access.**

### 1.2 `public.user_roles`

Stores explicit RBAC assignments for the three authenticated roles (`researcher`, `curator`, `admin`). Users with zero rows receive no elevated privileges (equivalent to public read-only access on surveillance tables).

| Column | Type | Nullable | Default | Constraints & Notes |
| --- | --- | :---: | --- | --- |
| `user_id` | `uuid` | No | — | Composite `PK (1/2)`, `FK → auth.users(id) ON DELETE CASCADE` |
| `role` | `text` | No | — | Composite `PK (2/2)`, `CHECK (role IN ('researcher', 'curator', 'admin'))` |
| `granted_by` | `uuid` | Yes | `NULL` | `FK → auth.users(id) ON DELETE SET NULL` (`NULL` only for manual initial admin bootstrap) |
| `granted_at` | `timestamptz` | No | `timezone('utc', now())` | UTC timestamp of role grant |

- **Indexes:**
  - Primary key btree on `(user_id, role)`.
  - `idx_user_roles_role` on `(role)` (supports fast last-admin count verification).
- **Grants:** `REVOKE INSERT, UPDATE, DELETE, TRUNCATE FROM anon, authenticated; GRANT SELECT ON public.user_roles TO authenticated;` *(all mutations restricted strictly to `public.admin_set_user_role()` RPC)*.
- **RLS Policies:**
  - `user_roles_select_own`: `FOR SELECT TO authenticated USING (auth.uid() = user_id)`.
  - `user_roles_select_admin`: `FOR SELECT TO authenticated USING (public.has_role('admin'))`.
- **Zero self-escalation:** No `INSERT`, `UPDATE`, or `DELETE` policy exists for `authenticated`.

### 1.3 `public.audit_events` *(Append-Only)*

Immutable audit trail recording every curation review transition, publication toggle, role grant/revocation, and manual initial admin bootstrap.

| Column | Type | Nullable | Default | Constraints & Notes |
| --- | --- | :---: | --- | --- |
| `id` | `uuid` | No | `gen_random_uuid()` | `PK` |
| `actor_id` | `uuid` | Yes | `NULL` | `FK → auth.users(id) ON DELETE SET NULL` (`NULL` only for manual SQL bootstrap) |
| `entity_type` | `text` | No | — | `CHECK (entity_type IN ('observation', 'dataset', 'reference', 'user_role', 'user_profile'))` |
| `entity_id` | `text` | No | — | `CHECK (btrim(entity_id) <> '')` |
| `action` | `text` | No | — | `CHECK (btrim(action) <> '')` |
| `previous_state` | `jsonb` | Yes | `NULL` | `CHECK (previous_state IS NULL OR jsonb_typeof(previous_state) = 'object')` |
| `next_state` | `jsonb` | No | — | `CHECK (jsonb_typeof(next_state) = 'object')` |
| `rationale` | `text` | No | — | `CHECK (char_length(btrim(rationale)) >= 5)` |
| `created_at` | `timestamptz` | No | `timezone('utc', now())` | UTC event timestamp |

- **Indexes:**
  - `idx_audit_events_entity` on `(entity_type, entity_id, created_at DESC)` — backs `AuditTimeline` queries per observation/dataset.
  - `idx_audit_events_actor` on `(actor_id, created_at DESC)` — supports actor activity review.
- **Grants:** `REVOKE INSERT, UPDATE, DELETE, TRUNCATE FROM anon, authenticated; GRANT SELECT ON public.audit_events TO authenticated;` *(inserts occur exclusively inside `SECURITY DEFINER` RPCs; updates and deletes are disallowed for all client roles)*.
- **RLS Policies:**
  - `audit_events_select_admin`: `FOR SELECT TO authenticated USING (public.has_role('admin'))`.
  - `audit_events_select_curator_data`: `FOR SELECT TO authenticated USING (public.has_role('curator') AND entity_type IN ('observation', 'dataset', 'reference'))`.

---

## 2. Entity Relationships & Existing Schema Integration

```mermaid
erDiagram
  AUTH_USERS ||--o| USER_PROFILES : "1:1 profile (ON DELETE CASCADE)"
  AUTH_USERS ||--o{ USER_ROLES : "assigned roles (ON DELETE CASCADE)"
  AUTH_USERS o|--o{ USER_ROLES : "granted_by (ON DELETE SET NULL)"
  AUTH_USERS o|--o{ AUDIT_EVENTS : "actor_id (ON DELETE SET NULL)"

  USER_ROLES }o..|| RESISTANCE_OBSERVATIONS : "has_any_role(curator,admin) SELECT staging"
  USER_ROLES }o..|| DATASETS : "has_any_role(curator,admin) SELECT draft"
  USER_ROLES }o..|| DATA_SOURCES : "has_any_role(curator,admin) SELECT unpublished"
  USER_ROLES }o..|| COUNTRIES : "has_any_role(curator,admin) SELECT unpublished"
  USER_ROLES }o..|| REGIONS : "has_any_role(curator,admin) SELECT unpublished"
  USER_ROLES }o..|| ORGANISMS : "has_any_role(curator,admin) SELECT unpublished"
  USER_ROLES }o..|| ANTIBIOTICS : "has_any_role(curator,admin) SELECT unpublished"

  AUDIT_EVENTS }o..|| RESISTANCE_OBSERVATIONS : "entity_id when entity_type=observation"
  AUDIT_EVENTS }o..|| DATASETS : "entity_id when entity_type=dataset"
  AUDIT_EVENTS }o..|| USER_ROLES : "entity_id when entity_type=user_role"

  AUTH_USERS {
    uuid id PK
    text email
  }
  USER_PROFILES {
    uuid user_id PK, FK
    text display_name
    text institution
    timestamptz created_at
    timestamptz updated_at
  }
  USER_ROLES {
    uuid user_id PK, FK
    text role PK
    uuid granted_by FK
    timestamptz granted_at
  }
  AUDIT_EVENTS {
    uuid id PK
    uuid actor_id FK
    text entity_type
    text entity_id
    text action
    jsonb previous_state
    jsonb next_state
    text rationale
    timestamptz created_at
  }
```

### Key Integration Notes With Migrations `0001`–`0005`
1. **No foreign keys added to existing AMR tables** — preserves `0001`–`0005` untouched and ensures `audit_events` remains intact even if an audited record or user is later archived/deleted (`entity_id` is `text`, `actor_id` uses `ON DELETE SET NULL`).
2. **Existing write revokes preserved:** All 7 existing AMR/reference tables remain `SELECT`-only for `anon` and `authenticated`; writes occur solely via audited RPCs (`curator_review_observation`, `admin_set_observation_publication`, `admin_set_user_role`).
3. **Existing `obs_publication_gate` respected:** No RPC can publish an observation unless `data_quality_status = 'verified'`, `publication_eligible = true`, and `reported_measure_type IS NOT NULL`.
4. **Reuses existing trigger function:** `public.user_profiles` attaches to `public.set_updated_at()` created in Migration `0004` (`SET search_path = ''`).
5. **Non-recursive role checks:** `public.has_role(text)` and `public.has_any_role(text[])` use `SECURITY DEFINER` with `SET search_path = ''` and `EXECUTE` revoked from `PUBLIC` (granted only to `authenticated`).

---

## 3. Expected Verification Results Matrix (Post-Migration `0006`)

All negative/mutation tests must run inside `BEGIN ... ROLLBACK;` blocks (or read-only role-switched queries) so zero test rows persist and the `164` pilot observations remain untouched.

| ID | Verification Category | Check / Query Target | Expected Result |
| --- | --- | --- | --- |
| **V1** | Structural | Tables `user_profiles`, `user_roles`, `audit_events` exist in `public` | **3/3 present**, RLS enabled (`relrowsecurity = true`) |
| **V2** | Constraints | `CHECK` constraints (`role`, `entity_type`, `display_name`, `rationale >= 5`, `jsonb_typeof`) | **All active & validated** (`convalidated = true`) |
| **V3** | Indexes & Trigger | `idx_user_roles_role`, `idx_audit_events_entity`, `idx_audit_events_actor`, `trg_user_profiles_set_updated_at` | **All present** |
| **V4** | Functions & RPCs | `has_role`, `has_any_role`, `curator_review_observation`, `admin_set_observation_publication`, `admin_set_user_role` | **All `SECURITY DEFINER`, `search_path=''`**, `PUBLIC` execute revoked |
| **V5** | Privileges | `information_schema.role_table_grants` for `anon` / `authenticated` | `anon`: **0 grants** on new tables; `authenticated`: `SELECT` only (`UPDATE(display_name, institution)` on `user_profiles`); **0 writes** on all 7 AMR tables |
| **V6** | Anonymous Isolation | `anon` `SELECT count(*)` on `resistance_observations` & `published_surveillance_observations` | **`0` rows** (all `164` pilot rows hidden) |
| **V7** | Researcher Isolation | `researcher` `SELECT count(*)` on `resistance_observations` & `audit_events` | **`0` rows** |
| **V8** | Researcher Denial | `researcher` calling `curator_review_observation(...)` or direct `INSERT` into `user_roles` | **Rejected** (`permission denied` / `42501`) |
| **V9** | Curator Read Access | `curator` `SELECT count(*)` on `resistance_observations` & unpublished pilot reference rows | **`164` obs**, `1` country (`IND`), `1` data source, `1` dataset, `4` organisms, `21` antibiotics |
| **V10** | Curator Boundaries | `curator` calling `admin_set_observation_publication(...)`, `admin_set_user_role(...)`, or direct `UPDATE resistance_observations` | **Rejected** (`permission denied` / `42501`) |
| **V11** | Validation Guards | Blank rationale (`''`/`'ok'`), `publication_eligible = true` on `pending` row, or removing sole `'admin'` | **All rejected** with explicit exception messages |
| **V12** | Atomic Audit & Rollback | Valid `curator_review_observation(...)` inside `BEGIN ... ROLLBACK;` | Updates status **and** creates `1` `audit_events` row; after `ROLLBACK`, `164` pilot rows remain **`pending`, `eligible=false`, `published=false`** |
| **V13** | Views & Pilot Safety | Final snapshot on `resistance_observations` + `published_resistance_observations` + `published_surveillance_observations` | **`164` total (`160` S + `4` I), `0` published, `0` eligible, `0` view rows** |

---

## 4. Unresolved Decisions Required Before Implementation

These decisions should be confirmed before drafting `supabase/migrations/20261230000006_auth_and_roles.sql`:

| # | Decision Topic | Options | Recommended Default |
| --- | --- | --- | --- |
| **D1** | **Dataset & reference publishing RPCs** | Include `admin_set_dataset_publication()` and reference publish RPCs in Migration `0006`, OR defer them until actual dataset publication is planned (Phase 4.6 / Phase 5). | **Defer to Phase 4.6 / Phase 5** to keep Migration `0006` minimal and focused on auth/roles/observation review. |
| **D2** | **Curator `publication_eligible` authority** | Allow `curator` to set `publication_eligible = true` (leaving `is_published` strictly to `admin`), OR require `admin` for both flags. | **Allow `curator` to propose `publication_eligible`** (two-person review: curator marks eligible, admin publishes). |
| **D3** | **Profile row creation mechanism** | Auto-create `public.user_profiles` via `AFTER INSERT ON auth.users` trigger, OR create on-demand via manual bootstrap / first-login server logic. | **Auto-create trigger** (`handle_new_auth_user()`, never assigns roles) so every invited user immediately has a profile row. |
| **D4** | **Curator visibility of `audit_events`** | Allow `curator` to read `audit_events` for `observation`/`dataset`/`reference`, OR restrict full `audit_events` read access to `admin` only. | **Curator reads data events (`observation`/`dataset`/`reference`)**, keeping `user_role` and `user_profile` events `admin`-only. |
| **D5** | **Self-demotion rule for `admin`** | Prevent an `admin` from revoking their own `'admin'` role (requiring a second admin), OR allow self-demotion as long as `>= 1` other `admin` remains. | **Last-admin guard + optional warning** (allow if another active `admin` exists). |
| **D6** | **Route layout split for `/login`** | Keep minimal `pathname === "/login"` branch in `AppShell.tsx`, OR refactor into `(auth)` and `(shell)` Next.js route groups during Phase 4.6+. | **Keep `(auth)` / `(shell)` refactor optional**; current `AppShell` branch works cleanly with zero file moves. |
| **D7** | **MFA (TOTP) & session policy** | Enforce TOTP MFA immediately in Phase 4 for `admin`, OR defer MFA enforcement to Phase 8 hardening while documenting it as recommended. | **Defer mandatory enforcement to Phase 8**; enable optionally on owner's admin account post-bootstrap. |
| **D8** | **Mock `viewer` role cleanup timing** | Remove `viewer` from `RoleBadge.tsx` and `auth-preview.ts` when live auth wiring starts, OR keep temporarily for preview reference. | **Remove during M4 live auth wiring** so code matches the exact 3 DB roles (`researcher`, `curator`, `admin`). |

---

## 5. Readiness Gate

- **No changes applied** to live Supabase, Migrations `0001`–`0005`, `.env.local`, datasets, or application source code.
- **Next milestone (awaiting approval):** Confirm decisions **D1–D8** above, then draft `supabase/migrations/20261230000006_auth_and_roles.sql` and `supabase/verification/verify_migration_0006.sql` for manual review before any live execution.

---

**Phase 4.5 (Auth Schema Review) Status:** **COMPLETE (Documentation Only).** Stopped for review after committing and pushing to GitHub.
