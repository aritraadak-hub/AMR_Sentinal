# AMR Sentinel — Phase 4 M1: Gate G1 Approval Documentation

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4 M1 — Gate G1 Approval Package *(Documentation Only)*  
**Date:** 2026-12-31  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **GATE G1 APPROVED (Drafting Only) — Explicit Human Decisions `HD-1`–`HD-5` Recorded; No SQL Drafted or Executed Yet**

---

## Executive Summary

This document packages **Gate G1** governance approval criteria for **Phase 4 M1** before any SQL migration file (`supabase/migrations/20261230000006_auth_and_roles.sql`) or verification script (`supabase/verification/verify_migration_0006.sql`) is drafted.

It consolidates approved scope (`D1`–`D8`), outstanding human decisions, a qualified **human review checklist** for Migration `0006`, rollback and verification requirements (`V1`–`V13`), explicit preservation controls for the **`164` unpublished 2023 pilot observations**, and the remaining gates **G2–G4**.

### Strict Constraints Honored
- **Documentation only:** Zero SQL created or executed; migrations `0001`–`0005` untouched.
- **Zero live Supabase modifications** and **zero credential exposure**.
- **Zero authentication, role, or permission changes implemented.**
- **Zero pilot records published:** All **`164`** live 2023 pilot observations remain `pending`, `publication_eligible = false`, and `is_published = false`.

---

## 1. Approved Scope & Outstanding Human Decisions

### A. Approved Scope for Migration `0006` (Baseline: `D1`–`D8`)
| Decision | Approved Scope | Out of Scope (Deferred) |
| --- | --- | --- |
| **D1** | Narrow focus: `user_profiles`, `user_roles`, `audit_events`, additive staging `SELECT` policies, observation review RPC, single-row observation publish RPC, and role admin RPC. | Dataset & reference publishing RPCs (deferred to later phase). |
| **D2** | Two-person workflow: `curator` proposes `publication_eligible`; only `admin` toggles `is_published`. | Bulk publish action (intentionally excluded). |
| **D3** | `handle_new_auth_user()` trigger auto-creates `public.user_profiles` rows on `auth.users` insert with safe fallback `display_name` (`<= 100` chars) and **never** assigns roles. | Open public self-signup (must remain disabled in Supabase Dashboard). |
| **D4** | `audit_events_select_curator_data` permits `curator` to read scientific data audit events (`entity_type IN ('observation', 'dataset', 'reference')`) only. | Exposing `user_role` or `user_profile` audit events to non-admins. |
| **D5** | `admin_set_user_role()` locks `'admin'` rows (`FOR UPDATE`) and prevents removing the last remaining `admin`. | Automated role bootstrapping API route (forbidden). |
| **D6** | Retain existing standalone `pathname === "/login"` layout branch in `src/components/layout/AppShell.tsx`. | `(auth)` / `(shell)` route-group refactor. |
| **D7** | Document mandatory TOTP MFA for `admin` accounts as a production-launch requirement (Phase 8). | Enforcing MFA hard-block during Phase 4 invite-only MVP. |
| **D8** | Remove mock `viewer` role during M4 live auth integration; standardize on `researcher`, `curator`, `admin` (anonymous visitors = `user = null`). | Storing anonymous visitors in `public.user_roles`. |

### B. Explicit Human Decisions Recorded (2026-12-31)
| # | Decision Topic | Target Gate | Explicit Decision Recorded | Status |
| --- | --- | :---: | --- | :---: |
| **HD-1** | **`D4` audit visibility nuance** | G1 / G2 | **Approved:** Curators may view `admin` observation publish/unpublish events (`entity_type = 'observation'`), while `user_role`/`user_profile` events remain `admin`-only. | `[x] Approved` |
| **HD-2** | **Initial `admin` owner account** | G3 | **Keep private:** Account owner handles manual Supabase Dashboard invite at Gate G3; email and UUID are **never committed to Git**. | `[x] Confirmed (Private)` |
| **HD-3** | **Password & signup policy** | G2 | **Approved:** `>= 12`-character minimum password length and invite-only signup (*Allow new users to sign up = OFF*). Apply manually in Supabase Auth Dashboard before G2 execution. | `[x] Approved` |
| **HD-4** | **Optional manual screen-reader pass** | G4 / Phase 8 | **Approved (Deferred):** Schedule manual NVDA/VoiceOver screen-reader pass for **Phase 8** (before public launch). | `[x] Deferred to Phase 8` |
| **HD-5** | **Authorization to draft Migration `0006` files** | **G1** | **Approved (Drafting ONLY):** Authorized drafting `supabase/migrations/20261230000006_auth_and_roles.sql` and `supabase/verification/verify_migration_0006.sql` for review. **No SQL execution authorized.** | `[x] Approved (Draft Only)` |

> **Scope Boundary:** Recording **HD-5** authorizes **drafting** the SQL files in the next requested step only. It does **not** authorize executing SQL, modifying live Supabase, changing roles/permissions, or publishing any of the `164` pilot observations.

### C. Remaining Pre-Execution Requirements
- **Drafting step (pending next user instruction):** Create `20261230000006_auth_and_roles.sql` and `verify_migration_0006.sql` applying `D1`–`D5` and `HD-1`.
- **Before Gate G2 execution:** Complete Section 2 qualified SQL review, apply `HD-3` manually in Supabase Auth Dashboard, configure Redirect URLs, confirm rollback SQL, and verify baseline `164` pilot row snapshot.
- **Before Gate G3 provisioning:** Manually invite initial `admin` owner account (`HD-2`) in Supabase Dashboard and run one-time bootstrap SQL writing the `initial_admin_bootstrap` audit row.

---

## 2. Qualified Human Review Checklist for Migration `0006` (Apply When Drafted)

Every line below must be inspected by a qualified reviewer before **Gate G2** approval to execute Migration `0006` manually in Supabase SQL Editor:

### Structural & Transaction Safety
- [ ] Single atomic `BEGIN; ... COMMIT;` wrapper so any failure rolls back completely.
- [ ] Zero modifications to existing Migrations `0001`–`0005`.
- [ ] Zero `INSERT`, `UPDATE`, `DELETE`, `TRUNCATE`, or `ALTER ... DROP COLUMN` statements targeting any of the 7 existing AMR/reference tables (`regions`, `countries`, `organisms`, `antibiotics`, `data_sources`, `datasets`, `resistance_observations`).
- [ ] Reuses existing `public.set_updated_at()` trigger function from Migration `0004` on `public.user_profiles`.
- [ ] All 3 new tables (`user_profiles`, `user_roles`, `audit_events`) have `ENABLE ROW LEVEL SECURITY`.
- [ ] Explicit `CHECK` constraints enforce `role IN ('researcher', 'curator', 'admin')`, `entity_type`, non-blank bounded `display_name` / `institution`, `char_length(btrim(rationale)) >= 5`, and `jsonb_typeof(...) = 'object'`.
- [ ] Foreign keys use safe actions: `user_profiles.user_id` & `user_roles.user_id` `ON DELETE CASCADE` to `auth.users`; `user_roles.granted_by` & `audit_events.actor_id` `ON DELETE SET NULL`.

### Security, RLS & Least Privilege
- [ ] Every `SECURITY DEFINER` function (`has_role`, `has_any_role`, `handle_new_auth_user`, `curator_review_observation`, `admin_set_observation_publication`, `admin_set_user_role`) pins `SET search_path = ''` and uses schema-qualified names (`public.*`, `auth.*`).
- [ ] `EXECUTE` on helper and RPC functions is revoked from `PUBLIC` (and `anon`), granted strictly to `authenticated` (with internal `auth.uid()` + role guards).
- [ ] Direct `INSERT`/`UPDATE`/`DELETE`/`TRUNCATE` remain **revoked** from `anon` and `authenticated` on all 7 AMR/reference tables, `user_roles`, and `audit_events`.
- [ ] `user_profiles` grants column-level `UPDATE (display_name, institution)` only (owner cannot modify `user_id` or `created_at`).
- [ ] Additive staging `SELECT` policies (`TO authenticated`) on the 7 AMR/reference tables use `public.has_any_role(ARRAY['curator', 'admin'])` — zero exposure to `anon` or `researcher`.
- [ ] `curator_review_observation()` explicitly rejects: (a) non-`curator`/`admin` callers, (b) blank/short rationale (`< 5` chars), (c) `publication_eligible = true` when status `<> 'verified'` or `reported_measure_type IS NULL`, and (d) downgrading status or eligibility on any row with `is_published = true`.
- [ ] `curator_review_observation()` **never** updates `is_published` or raw measurement/provenance columns.
- [ ] `admin_set_observation_publication()` enforces `admin` role, `obs_publication_gate` preconditions, mandatory rationale, and atomic `audit_events` insert.
- [ ] `admin_set_user_role()` locks `'admin'` rows via `SELECT ... FOR UPDATE` and rejects any removal leaving `0` admins (`D5`).
- [ ] `handle_new_auth_user()` safely trims/truncates `display_name` (`<= 100`, fallback `'AMR Researcher'`), uses `ON CONFLICT (user_id) DO NOTHING`, and **never** writes to `public.user_roles`.
- [ ] Ends with `NOTIFY pgrst, 'reload schema';`.

---

## 3. Verification & Rollback Requirements for Qualified Review

### A. Required Post-Apply Verification (`verify_migration_0006.sql`, checks `V1`–`V13`)
All verification results must be exported as CSV / recorded before approving **G2** closure:
- **Structural (`V1`–`V5`):** 3 new tables exist with RLS enabled; all `CHECK` constraints `convalidated = true`; expected indexes & triggers present; all `SECURITY DEFINER` functions pinned to `search_path = ''` with `PUBLIC` revoked; exact table grants confirmed (`anon`: `0` on new tables; `authenticated`: `0` writes on AMR tables).
- **Isolation & Negative Tests (`V6`–`V11`):**
  - `anon` and `researcher` see **`0`** rows in `resistance_observations` and `published_surveillance_observations`.
  - `researcher` denied `curator_review_observation()` and direct `INSERT INTO user_roles` (`42501`).
  - `curator` sees all **`164`** staged observations + unpublished pilot reference rows (`1` country, `1` data source, `1` dataset, `4` organisms, `21` antibiotics), **and** is denied `admin_set_observation_publication()`, `admin_set_user_role()`, and direct `UPDATE resistance_observations`.
  - Blank rationale, premature `publication_eligible = true`, downgrade on published row, and sole-admin removal are all rejected.
- **Transactional Rollback Proof (`V12`):** Valid `curator_review_observation()` executed inside `BEGIN ... ROLLBACK;` updates status and emits exactly `1` `audit_events` row atomically, then rolls back cleanly.
- **Final Pilot Snapshot (`V13`):** Confirm `164` rows (`160` S + `4` I), `0` published, `0` eligible, `0` non-pending, `0` view rows exposed.

### B. Required Rollback Procedure Review
Rollback must be reviewed alongside Migration `0006` before G2 execution. It runs inside a single `BEGIN; ... COMMIT;` block in reverse dependency order and is **non-destructive to Migrations `0001`–`0005`, `auth.users`, and all `164` pilot observations**:
1. Drop RPCs (`admin_set_user_role`, `admin_set_observation_publication`, `curator_review_observation`).
2. Drop the 7 additive `*_select_staging_roles` policies on existing AMR/reference tables.
3. Drop `on_auth_user_created` trigger on `auth.users` and helper functions (`handle_new_auth_user`, `has_any_role`, `has_role`).
4. Drop `audit_events`, `user_roles`, and `user_profiles` (`DROP TABLE IF EXISTS`).
5. Run `NOTIFY pgrst, 'reload schema';`.
6. **Post-rollback verification:** Confirm `GET /api/health/database` healthy, all 7 AMR tables still retain RLS + published-only policies, and `resistance_observations` still holds **`164`** untouched unpublished rows.

---

## 4. Preserving the `164` Unpublished Pilot Observations

Baseline invariants (verified in Phase 04.10 closure; **must remain invariant through G1–G3**):
- Total rows: **`164`** (`160` `susceptible` + `4` `intermediate` *Colistin\**, **`0` `resistant`**)
- `is_published = false`: **`164 / 164`** (`0` published)
- `publication_eligible = false`: **`164 / 164`** (`0` eligible)
- `data_quality_status = 'pending'`: **`164 / 164`** (`0` non-pending)
- Public views (`published_resistance_observations`, `published_surveillance_observations`): **`0` rows**
- Quarantined records (`18` pilot + `9,289` legacy master CSV): **excluded outside Supabase**

*Defense-in-depth note:* Under **D1**, parent `datasets` and reference rows remain unpublished (`is_published = false`), so both public views return `0` rows even if a single observation flag were ever changed inadvertently.

---

## 5. Remaining Approval Gates Overview (G1–G4)

| Gate | Scope | Required Evidence / Preconditions | Sign-Off Status |
| --- | --- | --- | :---: |
| **G1** *(Current)* | Authorize **drafting** Migration `0006` + `verify_migration_0006.sql` files only (no live execution). | `PHASE_04_M1_READINESS_REVIEW.md` + this package reviewed; explicit human sign-off recorded for `HD-1`–`HD-5` (2026-12-31). | **`[x] Approved — Draft Only`** |
| **G2** | Authorize **manual execution** of Migration `0006` in Supabase SQL Editor. | Completed Section 2 qualified SQL review, HD-3 Auth Dashboard settings applied (signup OFF, Redirect URLs, password `>= 12`), baseline snapshot confirmed, rollback script verified. Post-apply CSV results for `V1`–`V13` required to close G2. | **`[ ] Not Started`** |
| **G3** | Authorize **manual initial `admin` provisioning** (and M3–M5 read-only auth/review wiring). | G2 closed (`V1`–`V13` passed, `164` rows unpublished); HD-2 admin account invited manually via Supabase Dashboard; one-time bootstrap SQL executed writing `initial_admin_bootstrap` audit row. | **`[ ] Not Started`** |
| **G4** | Authorize **enabling mutations & any pilot record verification/publication** (M6+). | G3 closed; negative RBAC tests verified end-to-end; separate explicit scientific sign-off per observation/batch (and dataset/reference publishing RPCs designed in a future phase per D1). | **`[ ] Not Started`** |

---

## 6. Related Governance Documents

- `docs/PHASE_04_04_AUTH_ARCHITECTURE_REPORT.md` — System architecture, sequence diagram & RBAC matrix
- `docs/PHASE_04_05_AUTH_SCHEMA_REVIEW.md` — Table specs, ER diagram & `V1`–`V13` matrix
- `docs/PHASE_04_06_DECISION_SIGNOFF.md` — Formal `D1`–`D8` sign-off
- `docs/PHASE_04_07_READINESS_REVIEW.md` — Pre-draft safeguards & M1–M6 checklist
- `docs/PHASE_04_M1_READINESS_REVIEW.md` — Risk register, pilot preservation & 7 roadmap/code drifts
- `docs/PHASE_05_06_DASHBOARD_CLOSURE.md` — Verified multi-mode dashboard closure (`13/13` tests, `17/17` prod checks)

---

**Phase 4 M1 Gate G1 Sign-Off Status:** **APPROVED FOR DRAFTING ONLY (2026-12-31).** Explicit human decisions `HD-1`–`HD-5` recorded. Zero SQL created or executed, zero live Supabase changes, zero auth/permission changes, zero pilot records published, zero credentials exposed. **STOPPED for review prior to drafting Migration `0006` files.**
