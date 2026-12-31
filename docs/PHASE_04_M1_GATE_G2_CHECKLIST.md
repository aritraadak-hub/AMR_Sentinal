# AMR Sentinel — Phase 4 M1: Gate G2 Non-Executable Review Checklist

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4 M1 — Gate G2 Qualified Human Review Preparation *(Documentation Only — Non-Executable)*  
**Date:** 2026-12-31  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **GATE G2 CHECKLIST READY — Stopped for Qualified Human Review (Zero SQL Drafted or Executed)**

---

> [!IMPORTANT]
> **Non-Executable Governance Document:** This checklist contains **zero runnable SQL**, grants **no execution approval**, and does **not** modify any database object, Supabase setting, user account, or pilot observation. Under **Gate G1 (`HD-5`)**, drafting `supabase/migrations/20261230000006_auth_and_roles.sql` and `supabase/verification/verify_migration_0006.sql` is authorized as a separate prerequisite before qualified SQL inspection under Gate G2 can begin.

---

## 1. Gate G1 Baseline & Recorded Human Decisions (`2026-12-31`)

This checklist enforces the approved **D1–D8** architecture baseline (`docs/PHASE_04_06_DECISION_SIGNOFF.md`) and the explicit **HD-1–HD-5** decisions recorded in `docs/PHASE_04_M1_GATE_G1_REVIEW.md`:

| Decision | Recorded Outcome | Gate G2 Impact |
| --- | --- | --- |
| **D1** | Defer dataset/reference publishing RPCs out of Migration `0006`. | Reject any draft that adds dataset/reference publish RPCs or flips parent `is_published`. |
| **D2** | Two-person workflow: `curator` proposes `publication_eligible`; only `admin` toggles `is_published`. | Verify RPC separation and rejection of downgrades on already-published rows. |
| **D3** | `handle_new_auth_user()` auto-creates `user_profiles` only (no roles). | Verify zero `INSERT` into `user_roles` inside trigger. |
| **D4 / HD-1** | **Approved:** Curators may view `admin` observation publish/unpublish events (`entity_type = 'observation'`), while `user_role`/`user_profile` events remain `admin`-only. | Verify exact `entity_type IN ('observation', 'dataset', 'reference')` filter on `audit_events_select_curator_data`. |
| **D5** | Lock `'admin'` rows (`FOR UPDATE`) and block removing the last remaining `admin`. | Verify concurrency-safe row locking inside `admin_set_user_role()`. |
| **D6** | Retain standalone `pathname === "/login"` branch in `AppShell.tsx`. | No route-group refactor expected in M1/G2. |
| **D7** | Mandatory `admin` TOTP MFA deferred to Phase 8 production gate. | Document as future launch prerequisite; do not block invite-only G2. |
| **D8** | Remove mock `viewer` role during M4 live auth integration. | Migration `0006` allows only `'researcher'`, `'curator'`, `'admin'`. |
| **HD-2** | **Keep private:** Initial `admin` email handled manually at Gate G3; never committed to Git. | Confirm zero emails/UUIDs appear in any committed SQL or doc file. |
| **HD-3** | **Approved:** `>= 12`-char minimum password length and invite-only signup (*Allow new users to sign up = OFF*). | Must be manually applied in Supabase Auth Dashboard **before** G2 execution. |
| **HD-4** | **Deferred:** Optional manual NVDA/VoiceOver screen-reader pass scheduled for Phase 8. | Tracked for Phase 8; not a G2 blocker. |
| **HD-5** | **Approved (Draft Only):** Drafting `20261230000006_auth_and_roles.sql` and `verify_migration_0006.sql` authorized; **no execution authorized**. | Drafting must occur and be reviewed before approving Gate G2 execution. |

---

## 2. Existing Migrations & Pilot Data Preservation Baseline

All five existing version-controlled migrations must remain **byte-for-byte unchanged**:
- `supabase/migrations/20261230000001_initial_amr_schema.sql`
- `supabase/migrations/20261230000002_indexes_and_constraints.sql`
- `supabase/migrations/20261230000003_rls_and_security.sql`
- `supabase/migrations/20261230000004_complete_database_setup.sql`
- `supabase/migrations/20261230000005_surveillance_schema_enhancements.sql`

### Invariants for the `164` Unpublished 2023 Pilot Observations
These counts (verified in Phase 04.10) must be confirmed unchanged **before** and **after** any future Gate G2 execution:
- Total rows in `public.resistance_observations`: **`164`** (`160` `susceptible` + `4` `intermediate` *Colistin\**, **`0` `resistant`**)
- `is_published = false`: **`164 / 164`** (`0` published)
- `publication_eligible = false`: **`164 / 164`** (`0` eligible)
- `data_quality_status = 'pending'`: **`164 / 164`** (`0` non-pending)
- Public views (`published_resistance_observations`, `published_surveillance_observations`): **`0` rows**
- Migration `0005` constraints active & validated: **`5 / 5`**
- Excluded quarantined records (`18` pilot + `9,289` legacy master CSV): **remain outside Supabase**

*Defense-in-depth note:* Under **D1**, parent `datasets` and reference rows remain `is_published = false`, so both public views return **`0` rows** even if an observation flag were inadvertently flipped.

---

## 3. Gate G2 Non-Executable Review Checklist

> Complete **every** item below only after `20261230000006_auth_and_roles.sql` and `verify_migration_0006.sql` have been drafted. A single unchecked critical item blocks Gate G2 execution approval.

### A. Pre-Review Prerequisites & Supabase Auth Dashboard (`HD-3`)
- [ ] **A1.** Draft files `supabase/migrations/20261230000006_auth_and_roles.sql` and `supabase/verification/verify_migration_0006.sql` exist in the repository for inspection.
- [ ] **A2.** `git diff` confirms Migrations `0001`–`0005` and existing verification scripts (`post_pilot_import_verify.sql`, `preflight_and_post_0005.sql`, `verify_migration_0005.sql`) are **unmodified**.
- [ ] **A3.** Zero hardcoded credentials, secrets, project keys, user emails, or user UUIDs appear in any drafted file (`HD-2`).
- [ ] **A4.** Supabase Dashboard Auth setting confirmed manually: **Allow new users to sign up = OFF** (`HD-3`).
- [ ] **A5.** Supabase Dashboard password policy confirmed manually: **minimum length `>= 12` characters** (`HD-3`).
- [ ] **A6.** Supabase Dashboard Site URL and Redirect URLs configured strictly for approved local/production origins.
- [ ] **A7.** Fresh read-only baseline snapshot exported confirming `164` pilot rows (`pending`, `eligible=false`, `published=false`) and `0` rows in both public views.

### B. Schema, Tables, Constraints, Indexes & Triggers
- [ ] **B1.** Entire migration wrapped in a single atomic transaction (all-or-nothing rollback on any error).
- [ ] **B2.** Zero `INSERT`, `UPDATE`, `DELETE`, `TRUNCATE`, or `DROP COLUMN` statements targeting any of the 7 existing AMR/reference tables (`regions`, `countries`, `organisms`, `antibiotics`, `data_sources`, `datasets`, `resistance_observations`).
- [ ] **B3.** Zero new foreign keys added to existing AMR/reference tables (`audit_events.entity_id` is `text` so audit history survives archival).
- [ ] **B4.** Exactly 3 new tables created in `public`: `user_profiles`, `user_roles`, `audit_events` — all with Row Level Security enabled.
- [ ] **B5.** `user_profiles` checks: `user_id` PK/FK to `auth.users(id) ON DELETE CASCADE`, non-blank `display_name` (`<= 100`), optional `institution` (`<= 160`), UTC `created_at` & `updated_at`.
- [ ] **B6.** `user_profiles` reuses existing `public.set_updated_at()` trigger function from Migration `0004` via `trg_user_profiles_set_updated_at`.
- [ ] **B7.** `user_roles` checks: composite PK `(user_id, role)`, `role IN ('researcher', 'curator', 'admin')` (`D8`), `user_id` FK `ON DELETE CASCADE`, `granted_by` FK `ON DELETE SET NULL`.
- [ ] **B8.** `audit_events` checks: UUID PK, `actor_id` FK `ON DELETE SET NULL`, `entity_type IN ('observation', 'dataset', 'reference', 'user_role', 'user_profile')`, non-blank `entity_id` & `action`, `previous_state` NULL or JSON object, `next_state` JSON object, `char_length(btrim(rationale)) >= 5`.
- [ ] **B9.** Indexes present: `idx_user_roles_role` on `(role)`, `idx_audit_events_entity` on `(entity_type, entity_id, created_at DESC)`, `idx_audit_events_actor` on `(actor_id, created_at DESC)`.

### C. Security, RLS, `SECURITY DEFINER` & Least-Privilege Grants
- [ ] **C1.** All 6 `SECURITY DEFINER` functions (`has_role`, `has_any_role`, `handle_new_auth_user`, `curator_review_observation`, `admin_set_observation_publication`, `admin_set_user_role`) pin `search_path` to empty (`''`) and schema-qualify all references (`public.*`, `auth.*`).
- [ ] **C2.** `EXECUTE` on helper and RPC functions is revoked from `PUBLIC` and `anon`, and granted strictly to `authenticated` (except trigger function `handle_new_auth_user`).
- [ ] **C3.** Direct `INSERT`, `UPDATE`, `DELETE`, `TRUNCATE` remain **revoked** from `anon` and `authenticated` on all 7 AMR/reference tables, `user_roles`, and `audit_events`.
- [ ] **C4.** `anon` receives **zero** grants on `user_profiles`, `user_roles`, and `audit_events`.
- [ ] **C5.** `user_profiles` grants column-level `UPDATE` strictly on `(display_name, institution)` so users cannot alter `user_id` or `created_at`.
- [ ] **C6.** `user_profiles` RLS restricts `SELECT` to owner or `admin`, and `UPDATE` to owner only.
- [ ] **C7.** `user_roles` RLS restricts `SELECT` to owner or `admin`; zero direct client `INSERT`/`UPDATE`/`DELETE` policies exist.
- [ ] **C8.** `audit_events` RLS matches `D4` & `HD-1`: `admin` reads all events; `curator` (`audit_events_select_curator_data`) reads `entity_type IN ('observation', 'dataset', 'reference')` only; `researcher` and `anon` read `0` events.
- [ ] **C9.** Additive staging `SELECT` policies (`*_select_staging_roles`) across all 7 existing AMR/reference tables target `authenticated` with `public.has_any_role(ARRAY['curator', 'admin'])` — zero staging exposure to `anon` or `researcher`.

### D. RPC Logic & Safety Guards
- [ ] **D1.** `handle_new_auth_user()` safely trims/truncates `display_name` (`<= 100`, fallback `'AMR Researcher'`), handles duplicate inserts idempotently (`ON CONFLICT DO NOTHING`), and **never** writes to `public.user_roles` (`D3`).
- [ ] **D2.** `curator_review_observation()` checks caller role (`curator`/`admin`), enforces rationale length `>= 5`, rejects `publication_eligible = true` unless `data_quality_status = 'verified'` and `reported_measure_type IS NOT NULL`, rejects downgrades on already-published rows (`is_published = true`), **never** modifies `is_published` or raw measurement/provenance columns, and inserts an `audit_events` row atomically (`D2`).
- [ ] **D3.** `admin_set_observation_publication()` restricts caller strictly to `admin`, enforces `obs_publication_gate` preconditions (`verified`, `publication_eligible = true`, `reported_measure_type IS NOT NULL`), requires rationale `>= 5`, operates on a single row only (no bulk publish), and inserts an `audit_events` row atomically (`D2`).
- [ ] **D4.** `admin_set_user_role()` restricts caller strictly to `admin`, requires rationale `>= 5`, locks `'admin'` rows (`FOR UPDATE`), rejects removing the last remaining `admin` (`D5`), and inserts an `audit_events` row atomically.
- [ ] **D5.** Zero dataset or reference publishing RPCs exist in Migration `0006` (`D1`).
- [ ] **D6.** Migration ends with PostgREST schema cache reload notification (`NOTIFY pgrst, 'reload schema'`).

### E. Non-Destructive Rollback Plan Review
- [ ] **E1.** Reverse-order rollback script/section is reviewed alongside Migration `0006` inside a single atomic transaction.
- [ ] **E2.** Drops RPCs first (`admin_set_user_role`, `admin_set_observation_publication`, `curator_review_observation`).
- [ ] **E3.** Drops the 7 additive `*_select_staging_roles` policies on existing AMR/reference tables (leaving `0003`/`0004` published-only policies intact).
- [ ] **E4.** Drops `on_auth_user_created` trigger on `auth.users` and helper functions (`handle_new_auth_user`, `has_any_role`, `has_role`).
- [ ] **E5.** Drops `audit_events`, `user_roles`, and `user_profiles` without touching `auth.users`, Migrations `0001`–`0005`, or any of the `164` pilot observations.
- [ ] **E6.** Post-rollback check plan confirms `GET /api/health/database` healthy, RLS intact on all 7 AMR tables, and `164` pilot observations still unpublished.

---

## 4. Verification Acceptance Criteria (`V1`–`V13`)

Every check below must pass and have its output saved/recorded (CSV export for table queries; captured status/notices for negative tests) before **Gate G2** can be closed:

| ID | Verification Target | Mandatory Acceptance Criterion | Evidence Format |
| --- | --- | --- | --- |
| **V1** | New tables & RLS | `user_profiles`, `user_roles`, `audit_events` all exist (`3/3`) with RLS enabled. | CSV export |
| **V2** | `CHECK` constraints | All constraints (`role`, `entity_type`, `display_name`, `institution`, `rationale >= 5`, `jsonb_typeof`) active & validated. | CSV export |
| **V3** | Indexes & trigger | `idx_user_roles_role`, `idx_audit_events_entity`, `idx_audit_events_actor`, `trg_user_profiles_set_updated_at` all present. | CSV export |
| **V4** | Function security | All `SECURITY DEFINER` helpers/RPCs pinned to empty `search_path`; `PUBLIC`/`anon` execute revoked. | CSV export |
| **V5** | Table grants | `anon`: `0` grants on new tables; `authenticated`: `SELECT` + column-scoped `user_profiles` `UPDATE` only; `0` writes on all 7 AMR tables. | CSV export |
| **V6** | Anonymous isolation | `anon` reads **`0`** rows from `resistance_observations` and `published_surveillance_observations`. | CSV export |
| **V7** | Researcher isolation | `researcher` reads **`0`** rows from `resistance_observations` and `audit_events`. | CSV export |
| **V8** | Researcher denial | `researcher` denied `curator_review_observation()` and direct `INSERT` into `user_roles` (`42501`). | SQL notice / result |
| **V9** | Curator read access | `curator` reads **`164`** observations, `1` country (`IND`), `1` data source, `1` dataset, `4` organisms, `21` antibiotics. | CSV export |
| **V10** | Curator boundaries | `curator` denied `admin_set_observation_publication()`, `admin_set_user_role()`, and direct `UPDATE resistance_observations` (`42501`). | SQL notice / result |
| **V11** | Validation guards | Blank/short rationale, `publication_eligible = true` on `pending` row, published-row downgrade, and sole-admin removal all rejected. | SQL notice / result |
| **V12** | Atomic audit & rollback | Valid `curator_review_observation()` inside a rolled-back transaction updates status and emits exactly `1` `audit_events` row; zero test rows persist after rollback. | SQL notice / CSV |
| **V13** | Final pilot snapshot | **`164` total (`160` S + `4` I, `0` R), `0` published, `0` eligible, `0` non-pending, `0` rows in both public views.** | CSV export |

---

## 5. Outstanding Human-Review Requirements & Gate Sign-Off

### Required Before Approving Gate G2 Execution
1. **Draft Inspection:** Review the drafted `20261230000006_auth_and_roles.sql` and `verify_migration_0006.sql` line-by-line against Sections 3A–3E above.
2. **Auth Dashboard Confirmation (`HD-3`):** Confirm manually in Supabase Dashboard that signup is **OFF**, minimum password length is **`>= 12`**, and Redirect URLs are restricted.
3. **Qualified Reviewer Sign-Off:** Record reviewer approval below before **any** manual SQL execution in Supabase SQL Editor.
4. **Post-Execution Closure:** Export and verify **`V1`–`V13`** results (with **V13** proving all `164` pilot observations remain untouched) before moving to **Gate G3**.

### Remaining Gates After G2
- **Gate G3 (`HD-2`):** Manually invite initial `admin` owner account via Supabase Dashboard (never committed to Git) and execute one-time bootstrap SQL writing the `initial_admin_bootstrap` audit row.
- **Gate G4:** Separate explicit scientific sign-off before any pilot observation is marked `verified`, `publication_eligible = true`, or `is_published = true` (plus future-phase dataset/reference publishing RPC design per **D1**).
- **Phase 8 (`D7`, `HD-4`):** Mandatory `admin` TOTP MFA enforcement and optional manual NVDA/VoiceOver screen-reader pass prior to public launch.

### Sign-Off Record (Pending)
| Role | Scope | Name / Initials | Date | Status |
| --- | --- | --- | --- | :---: |
| Qualified SQL Reviewer | Sections 3B–3E technical review of drafted Migration `0006` | *(Pending)* | *(Pending)* | `[ ] Pending` |
| Project Owner | Auth Dashboard (`HD-3`), baseline snapshot & Gate G2 execution authorization | *(Pending)* | *(Pending)* | `[ ] Pending` |

---

## 6. Related Governance Documents

- `docs/PHASE_04_M1_GATE_G1_REVIEW.md` — Approved Gate G1 record (`HD-1`–`HD-5`, `D1`–`D8`)
- `docs/PHASE_04_M1_READINESS_REVIEW.md` — Risk register, dependencies & 7 roadmap/code drifts
- `docs/PHASE_04_05_AUTH_SCHEMA_REVIEW.md` — Table specs, ER diagram & `V1`–`V13` baseline
- `docs/PHASE_04_06_DECISION_SIGNOFF.md` — Formal `D1`–`D8` sign-off
- `docs/PHASE_04_10_REPORT.md` — Verified `164` pilot observation baseline
- `docs/BUILD_STATUS.md` — Repository phase tracker

---

**Gate G2 Preparation Status:** **NON-EXECUTABLE CHECKLIST COMPLETE — Stopped at Gate G2 for Qualified Human Review.** Zero SQL drafted or executed, zero live Supabase changes, zero accounts provisioned, zero pilot records published, zero credentials exposed.
