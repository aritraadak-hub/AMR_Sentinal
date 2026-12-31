# AMR Sentinel — Phase 4 M1: Gate G2 Review Handoff & Gate G3 Readiness

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4 M1 — Gate G2 Human-Review Handoff & Gate G3 Readiness *(Documentation Only)*  
**Date:** 2026-12-31  
**Baseline Commit:** `2e8fca6` (`2e8fca6fd3cf574fffd4adc9bd926df8c09b8938`)  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **STOPPED AT HUMAN APPROVAL GATE — Static Draft Audit Complete; Zero Live SQL Executed; Gate G2 & G3 Human Approvals Pending**

---

> [!IMPORTANT]
> **Automated Verification ≠ Human Approval:** Commit `2e8fca6` contains the drafted SQL files (`20261230000006_auth_and_roles.sql` and `verify_migration_0006.sql`) and passed **static structural checks only**. Neither file has been executed against live Supabase PostgreSQL, no `V1`–`V13` runtime evidence exists yet, and **no qualified human approval has been granted for Gate G2 execution or Gate G3 provisioning**.

---

## 1. Automated Verification vs. Actual Human Approval

| Check / Milestone | Type | Result / Status | Evidence / Notes |
| --- | :---: | :---: | --- |
| Draft `supabase/migrations/20261230000006_auth_and_roles.sql` (811 lines) | Draft artifact | **Complete (commit `2e8fca6`)** | Authorized by `HD-5` (drafting only). |
| Draft `supabase/verification/verify_migration_0006.sql` (460 lines) | Draft artifact | **Complete (commit `2e8fca6`)** | `V1`–`V13`; `V6`–`V12` wrapped in `BEGIN ... ROLLBACK;`. |
| Static SQL audit (`0006` & `verify_migration_0006.sql`) | Automated static | **Passed** | Balanced `$$` (`12` / `10`), `1` outer `COMMIT` in `0006`, `0` `COMMIT` + `ROLLBACK` in verify, `6/6` `SECURITY DEFINER` pinned to `SET search_path = ''`, `7` `FROM PUBLIC` revokes, `1` `NOTIFY pgrst, 'reload schema'`, zero dataset/reference publish RPCs (`D1`). |
| Frozen migrations `0001`–`0005` untouched | Automated Git check | **Passed** | Zero diffs against `0001`–`0005` or existing verification SQL. |
| **Qualified SQL / Security Reviewer sign-off (`B1`–`E6` + 7 defaults)** | **Human approval** | **`[ ] Pending`** | Required before Gate G2 execution. |
| **Supabase Auth Dashboard config (`HD-3`) & fresh `164`-row snapshot** | **Human / manual op** | **`[ ] Pending`** | Signup OFF, password min `>= 12`, restricted Redirect URLs. |
| **Manual execution of Migration `0006` in Supabase SQL Editor** | **Live DB execution** | **`[ ] NOT Executed`** | Blocked on Gate G2 human sign-off. |
| **Live execution & CSV evidence of `V1`–`V13` (including `V13`)** | **Live verification** | **`[ ] NOT Executed`** | Required to close Gate G2 before Gate G3 begins. |
| **Initial `admin` invite & bootstrap SQL (`HD-2`, `initial_admin_bootstrap`)** | **Gate G3 manual op** | **`[ ] NOT Started`** | Blocked on Gate G2 closure; account email kept private. |

---

## 2. Outstanding Decisions & Draft Defaults Requiring Human Confirmation

Confirm or request edits to these **7 defaults** embedded in `2e8fca6` during Gate G2 review:

| # | Draft Default in `20261230000006_auth_and_roles.sql` / `verify_migration_0006.sql` | Decision Needed | Status |
| --- | --- | --- | :---: |
| **R1** | `public.user_roles` composite PK `(user_id, role)` allows multi-role membership (app precedence: `admin > curator > researcher`). | Confirm multi-role vs. strict single-role constraint. | `[ ] Pending` |
| **R2** | `curator_review_observation()` requires explicit non-null `p_publication_eligible` (rejects `NULL`; no silent auto-reset). | Confirm explicit flag vs. auto-reset on downgrade. | `[ ] Pending` |
| **R3** | `admin_set_user_role()` allows `admin` self-demotion **only** when `>= 2` admins exist (`D5` `ORDER BY user_id FOR UPDATE`). | Confirm self-demotion rule vs. requiring a second admin. | `[ ] Pending` |
| **R4** | No-op RPC calls return `changed: false` without inserting duplicate `audit_events` rows. | Confirm idempotent return vs. raising an error. | `[ ] Pending` |
| **R5** | `handle_new_auth_user()` checks `display_name` -> `full_name` -> `'AMR Researcher'` (never copies raw email into `user_profiles`). | Confirm metadata fallback order. | `[ ] Pending` |
| **R6** | `verify_migration_0006.sql` `V6`–`V12` uses rolled-back synthetic `auth.users` rows (`@example.invalid`). | Confirm compatibility with live Supabase GoTrue `auth.users` NOT NULL columns at execution time. | `[ ] Pending` |
| **R7** | `published_resistance_observations` and `published_surveillance_observations` remain published-only (`0` rows for `curator`/`admin` while unpublished; staging queries hit base tables). | Confirm expected UI/API query contract for M5 `/review`. | `[ ] Pending` |

---

## 3. Gate G3 Readiness Package (Prepare Now — Execute ONLY After Gate G2 Closes)

> [!CAUTION]
> **Privacy & Credential Rule (`HD-2`):** Never commit any admin email address, user UUID, password, service-role key, or `.env.local` value to Git or documentation. Keep all real account identifiers strictly inside Supabase Auth Dashboard and private local operations.

### A. Entry Criteria (All Must Be Met Before Starting Gate G3)
- [ ] Gate G2 **executed manually** and **closed** with archived CSV/notice evidence for all **`V1`–`V13`**.
- [ ] **`V13`** confirms: **`164` total (`160` S + `4` I, `0` R), `0` published, `0` eligible, `0` non-pending, `0` rows in both public views, `0` leftover `@example.invalid` test users**.
- [ ] **`HD-3`** verified active in Supabase Auth Dashboard (*Allow new users to sign up = OFF*, minimum password length `>= 12`, restricted Site/Redirect URLs).
- [ ] Qualified SQL Reviewer and Project Owner sign-offs recorded for Gate G2.

### B. Gate G3 Manual Provisioning Procedure (High-Level — Non-Executable)
1. **Manual Invite (`HD-2`):** Project Owner invites the designated initial `admin` account through **Supabase Dashboard → Authentication → Users → Invite User** (account details kept strictly private).
2. **Account Verification:** Owner accepts the invite and sets a strong password (`>= 12` chars per `HD-3`). Trigger `on_auth_user_created` (`D3`) auto-creates `public.user_profiles` with **zero** roles.
3. **One-Time Private Bootstrap:** Executed manually by the owner in Supabase SQL Editor (never stored with real email/UUID in Git):
   - Insert exactly one `'admin'` row into `public.user_roles` for the owner's UUID (`granted_by = NULL`).
   - Insert exactly one append-only `public.audit_events` row (`actor_id = NULL`, `entity_type = 'user_role'`, `action = 'initial_admin_bootstrap'`, rationale `>= 5` chars).
   - Wrap in `BEGIN; ... COMMIT;` and verify no extra roles or pilot observation mutations occurred.
4. **Post-Bootstrap Read-Only Verification:**
   - Confirm `public.user_roles` holds exactly `1` `'admin'` row.
   - Confirm `public.audit_events` holds exactly `1` `initial_admin_bootstrap` row.
   - Confirm `resistance_observations` still holds **`164` untouched unpublished rows** (`0` rows in both public views).
   - Confirm `GET /api/health/database` remains healthy.
5. **Recommended Optional Hardening (`D7`):** Owner may optionally enable TOTP MFA on their `admin` account immediately after bootstrap (mandatory enforcement remains tracked as a **Phase 8** production-launch gate).

### C. Planned Engineering After Gate G3 Closes (M3–M5 Read-Only)
- **M3:** Install `@supabase/ssr`, verify `sb_publishable_` key compatibility, add `src/proxy.ts` (Next.js `16.5.3` convention), `client.ts`, `server-auth.ts` (`getUser()` authoritative), `redirects.ts` (+ unit tests), `/auth/callback`, Server Actions, and update `src/lib/supabase/database.types.ts`.
- **M4:** Remove mock `viewer` role (`D8`); wire `/login`, `/account`, `UserMenu`, `AppSidebar`, `MobileNavigation` to real session state (`researcher` receives `403` on `/review`).
- **M5:** Wire read-only `/review` queue to the `164` staged rows for `curator`/`admin` only (`0` mutations, `0` publications).

---

## 4. Frozen Migrations & `164` Pilot Observation Preservation Baseline

Unchanged and frozen across Gate G2 and Gate G3:
- `supabase/migrations/20261230000001_initial_amr_schema.sql`
- `supabase/migrations/20261230000002_indexes_and_constraints.sql`
- `supabase/migrations/20261230000003_rls_and_security.sql`
- `supabase/migrations/20261230000004_complete_database_setup.sql`
- `supabase/migrations/20261230000005_surveillance_schema_enhancements.sql`

Pilot dataset invariants:
- **`164` observations** (`160` `susceptible` + `4` `intermediate` *Colistin\**, **`0` `resistant`**)
- **`0` published**, **`0` eligible**, **`0` non-pending**
- **`0` rows** in `published_resistance_observations` and `published_surveillance_observations`
- Quarantined records (`18` pilot + `9,289` legacy master CSV) remain excluded outside Supabase.

---

## 5. Approval Gates & Sign-Off Tracker

| Gate | Scope | Human Approval Status |
| --- | --- | :---: |
| **G1** | Authorize drafting `0006` + `verify_migration_0006.sql` only (`HD-1`–`HD-5`). | **`[x] Approved — Draft Only (2026-12-31)`** |
| **G2** | Qualified review (`B1`–`E6` + `R1`–`R7`), `HD-3` dashboard config, manual execution of `0006`, & archived `V1`–`V13` CSV evidence. | **`[ ] Pending Human Review & Execution`** |
| **G3** | Private manual initial `admin` invite (`HD-2`), one-time `initial_admin_bootstrap` SQL, & authorization for M3–M5 read-only auth wiring. | **`[ ] Blocked on Gate G2 Closure`** |
| **G4** | Separate explicit scientific sign-off before verifying/marking eligible/publishing any pilot observation (+ future `D1` dataset/ref publish RPCs). | **`[ ] Blocked on Gate G3 Closure`** |
| **Phase 8** | Mandatory `admin` TOTP MFA (`D7`) & optional manual NVDA/VoiceOver screen-reader pass (`HD-4`). | **`[ ] Deferred to Phase 8`** |

### Pending Human Sign-Offs
| Role | Approval Required | Name / Initials | Date | Status |
| --- | --- | --- | --- | :---: |
| Qualified SQL / Security Reviewer | Inspect `2e8fca6` SQL drafts (`B1`–`E6`) & confirm `R1`–`R7` | *(Pending)* | *(Pending)* | `[ ] Pending` |
| Project Owner | Gate G2 execution authorization (`HD-3` active + baseline snapshot) | *(Pending)* | *(Pending)* | `[ ] Pending` |
| Project Owner | Gate G3 manual bootstrap authorization (post-`V1`–`V13` closure) | *(Pending)* | *(Pending)* | `[ ] Pending` |

---

## 6. Companion Documents
- `docs/PHASE_04_M1_GATE_G1_REVIEW.md`
- `docs/PHASE_04_M1_GATE_G2_CHECKLIST.md`
- `docs/PHASE_04_M1_GATE_G2_HANDOFF.md`
- `docs/PHASE_04_M1_READINESS_REVIEW.md`
- `docs/PHASE_04_05_AUTH_SCHEMA_REVIEW.md`
- `docs/PHASE_04_06_DECISION_SIGNOFF.md`
- `docs/BUILD_STATUS.md`

---

**Gate G2 Handoff & Gate G3 Readiness Status:** **COMPLETE (Documentation Only).** Static checks passed on `2e8fca6`; zero live SQL executed, zero live Supabase changes, zero private account details committed, zero pilot records published. **STOPPED at human approval gate (Gate G2).**
