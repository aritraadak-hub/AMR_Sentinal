# AMR Sentinel — Phase 4 M1: Gate G2 Qualified Reviewer Handoff

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4 M1 — Gate G2 Documentation Review & Reviewer Handoff *(Non-Executable)*  
**Date:** 2026-12-31  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **STOPPED AT GATE G2 — SQL Drafts Ready at Commit `2e8fca6` (Static Checks Passed; Zero Live SQL Executed; Pending Human Approval)**

---

> [!IMPORTANT]
> **Strict Governance Boundary:** This handoff document is **documentation only**. No SQL has been drafted or executed, migrations `0001`–`0005` are untouched, live Supabase is unmodified, zero accounts have been provisioned, and all **`164`** live 2023 pilot observations remain `pending`, `publication_eligible = false`, and `is_published = false`.

---

## 1. Reviewer Brief & Current State

This document consolidates everything a **qualified SQL/security reviewer** needs to inspect and approve **Migration `0006`** under **Gate G2** once the draft SQL files are produced.

| Area | Current State |
| --- | --- |
| **Migrations `0001`–`0005`** | Live in Supabase and **byte-for-byte frozen** (must not be modified). |
| **2023 Pilot Dataset** | **`164` observations** live & verified unpublished (`160` S + `4` I, `0` R; `0` rows in public views). |
| **Design Decisions `D1`–`D8`** | **Approved** (Phase 4.6 sign-off). |
| **Human Decisions `HD-1`–`HD-5`** | **Explicitly recorded** (`2026-12-31`, Gate G1 approved for **drafting only**). |
| **Migration `0006` & `verify_migration_0006.sql`** | **Drafted at commit `2e8fca6`** (static checks passed; **NOT executed** against live Supabase). |
| **Live Auth / RBAC / `@supabase/ssr`** | **Not implemented yet** (deferred until Gates G2/G3 close). |
| **Dashboard (Phases 5.1–5.6)** | **Closed** on synthetic demo data only (`13/13` tests, `17/17` prod checks, isolated `R`/`S`/`I`/`NS` modes). |

---

## 2. Consolidated Summary of Approved Decisions (`D1`–`D8` & `HD-1`–`HD-5`)

| Ref | Summary | Status |
| --- | --- | :---: |
| **D1** | Defer dataset & reference publishing RPCs out of Migration `0006`. | Approved |
| **D2** | Two-person workflow: `curator` proposes `publication_eligible`; only `admin` toggles `is_published` (no bulk publish). | Approved |
| **D3** | `handle_new_auth_user()` auto-creates `user_profiles` only (`<= 100` chars fallback); **never** assigns roles. | Approved |
| **D4 + HD-1** | Curators may view `admin` observation publish/unpublish audit events (`entity_type IN ('observation', 'dataset', 'reference')`); `user_role`/`user_profile` events remain `admin`-only. | Approved |
| **D5** | `admin_set_user_role()` locks `'admin'` rows (`FOR UPDATE`) and blocks removing the last remaining `admin`. | Approved |
| **D6** | Retain standalone `pathname === "/login"` layout branch in `AppShell.tsx`. | Approved |
| **D7** | Mandatory `admin` TOTP MFA tracked as a Phase 8 production-launch gate. | Approved (Deferred) |
| **D8** | Remove mock `viewer` role during M4 live auth integration (`researcher`, `curator`, `admin` only). | Approved |
| **HD-2** | Initial `admin` owner account email kept **private**; invited manually at Gate G3 (never committed to Git). | Confirmed (Private) |
| **HD-3** | Password minimum **`>= 12` characters** and invite-only signup (*Allow new users to sign up = OFF*). | Approved (Manual Apply) |
| **HD-4** | Optional manual NVDA/VoiceOver screen-reader pass scheduled for **Phase 8**. | Deferred to Phase 8 |
| **HD-5** | Drafting `20261230000006_auth_and_roles.sql` and `verify_migration_0006.sql` **authorized (draft only; no execution)**. | Approved (Draft Only) |

---

## 3. Outstanding Prerequisites & Approvals

### A. Completed Draft Prerequisite (Commit `2e8fca6`)
1. **Draft Migration `0006` files** *(complete under `HD-5`; static audit passed; **NOT executed**)*:
   - `supabase/migrations/20261230000006_auth_and_roles.sql` (`811` lines)
   - `supabase/verification/verify_migration_0006.sql` (`460` lines)
2. **Confirm zero drift against frozen baseline:** `git diff` confirms Migrations `0001`–`0005` and existing verification scripts are unchanged, with zero credentials/emails/UUIDs committed (`HD-2`).

> For the **automated static vs. human approval** matrix, the **7 draft defaults (`R1`–`R7`)**, and the **Gate G3 readiness package**, see `docs/PHASE_04_M1_GATE_G3_READINESS.md`.

### B. Before Gate G2 Execution Approval Can Be Granted
1. **Supabase Auth Dashboard manual config (`HD-3`):**
   - Set **Allow new users to sign up = OFF**.
   - Set **Minimum password length `>= 12`**.
   - Restrict **Site URL** and **Redirect URLs** to approved origins.
2. **Fresh read-only baseline snapshot:** Export current `resistance_observations` and public view counts confirming **`164` pending/ineligible/unpublished rows** and **`0` view rows**.
3. **Qualified SQL Reviewer sign-off:** Line-by-line review completed against `docs/PHASE_04_M1_GATE_G2_CHECKLIST.md` Sections **3B–3E**.
4. **Project Owner Gate G2 sign-off:** Explicit approval to manually execute Migration `0006` in Supabase SQL Editor and collect **`V1`–`V13`** verification outputs.

### C. Later Gates (Not Approved Yet)
| Gate | Outstanding Approval / Action | Target |
| --- | --- | --- |
| **Gate G2 Closure** | Export & verify all **`V1`–`V13`** CSV/notice results (including **`V13`** proving `164` pilot rows untouched). | Post-Migration `0006` |
| **Gate G3 (`HD-2`)** | Manually invite initial `admin` owner account in Supabase Dashboard + run one-time bootstrap SQL writing `initial_admin_bootstrap` audit row. | After G2 Closure |
| **Gate G4** | Separate scientific sign-off before **any** pilot observation is marked `verified`, `publication_eligible = true`, or `is_published = true` (plus future-phase `D1` dataset/reference publish RPC design). | After G3 / M6+ |
| **Phase 8 (`D7`, `HD-4`)** | Enforce mandatory `admin` TOTP MFA and execute optional manual NVDA/VoiceOver screen-reader pass. | Pre-Public Launch |

---

## 4. Reviewer Reading Packet (Recommended Order)

1. **`docs/PHASE_04_M1_GATE_G1_REVIEW.md`** — Gate G1 scope, `HD-1`–`HD-5` sign-off record, `G1`–`G4` map.
2. **`docs/PHASE_04_M1_GATE_G2_CHECKLIST.md`** — Detailed non-executable checklist (`A1`–`E6`) & `V1`–`V13` acceptance matrix.
3. **`docs/PHASE_04_05_AUTH_SCHEMA_REVIEW.md`** — Exact table columns, constraints, indexes, ER diagram & RLS specs.
4. **`docs/PHASE_04_06_DECISION_SIGNOFF.md`** — Formal `D1`–`D8` governance baseline.
5. **`docs/PHASE_04_M1_READINESS_REVIEW.md`** — Risk register, dependencies & 7 roadmap-vs-code drifts.
6. **`docs/PHASE_04_10_REPORT.md`** — Verified `164` pilot observation baseline.
7. **Frozen SQL baseline (read-only):**
   - `supabase/migrations/20261230000001_initial_amr_schema.sql`
   - `supabase/migrations/20261230000002_indexes_and_constraints.sql`
   - `supabase/migrations/20261230000003_rls_and_security.sql`
   - `supabase/migrations/20261230000004_complete_database_setup.sql` *(source of `public.set_updated_at()`)*
   - `supabase/migrations/20261230000005_surveillance_schema_enhancements.sql` *(source of `obs_publication_gate`)*
8. **Future draft files (inspect when created):** `20261230000006_auth_and_roles.sql` and `verify_migration_0006.sql`.

---

## 5. High-Risk Security & Data-Integrity Focus Areas

Qualified reviewers should apply heightened scrutiny to these six areas:

1. **RLS Recursion & `SECURITY DEFINER` Hardening:** `has_role` / `has_any_role` and all RPCs/triggers must pin `search_path` to empty (`''`), schema-qualify every object (`public.*`, `auth.*`), and revoke `EXECUTE` from `PUBLIC` and `anon`.
2. **Pilot Row & Audit Isolation:** `anon` and `researcher` must read **`0`** rows in `resistance_observations`, public views, and `audit_events`. `curator` audit visibility must strictly match `HD-1` (`entity_type IN ('observation', 'dataset', 'reference')`).
3. **Two-Person Publication Boundary (`D1` / `D2`):** `curator_review_observation()` must never touch `is_published`, raw counts, or provenance columns, and must reject downgrades on already-published rows. `admin_set_observation_publication()` must enforce `obs_publication_gate` on a single row only. Zero dataset/reference publish RPCs may exist (`D1`).
4. **Concurrent Last-Admin Lockout (`D5`):** `admin_set_user_role()` must lock `'admin'` rows with row-level `FOR UPDATE` before checking remaining admin count.
5. **Invite Metadata Resilience (`D3`):** `handle_new_auth_user()` must safely trim/cap `display_name` (`<= 100`, fallback `'AMR Researcher'`), use `ON CONFLICT DO NOTHING`, and never touch `public.user_roles`.
6. **Atomic Rollback & `0001`–`0005` Preservation:** Both Migration `0006` and its reverse-order rollback must run inside single atomic transactions, issuing zero DML/DDL mutations against existing AMR/reference tables or `auth.users`.

---

## 6. Preservation Baseline (`164` Unpublished Pilot Observations)

Must remain **identical** before and after Gate G2 (verified via **`V13`**):
- Total rows in `public.resistance_observations`: **`164`** (`160` `susceptible` + `4` `intermediate` *Colistin\**, **`0` `resistant`**)
- `is_published = false`: **`164 / 164`** (`0` published)
- `publication_eligible = false`: **`164 / 164`** (`0` eligible)
- `data_quality_status = 'pending'`: **`164 / 164`** (`0` non-pending)
- Public views (`published_resistance_observations`, `published_surveillance_observations`): **`0` rows**
- Migration `0005` constraints active & validated: **`5 / 5`**
- Quarantined records (`18` pilot + `9,289` legacy master CSV): **excluded outside Supabase**

*Defense-in-depth:* Because **D1** leaves parent `datasets` and reference rows unpublished, both public views return **`0` rows** even if an observation flag were inadvertently flipped.

---

## 7. Consolidated Approval Matrix & Owner vs. Reviewer Checklists

### A. Decisions Requiring Approval, Approver & Required Evidence
| Decision / Approval Item | Approver | Required Evidence | Status |
| --- | --- | --- | :---: |
| **G2 Technical SQL Review (`B1`–`E6` on `2e8fca6`)** | Qualified SQL / Security Reviewer | Completed line-by-line review of `20261230000006_auth_and_roles.sql` & `verify_migration_0006.sql` confirming `0001`–`0005` untouched, `SECURITY DEFINER` + empty `search_path`, `PUBLIC`/`anon` revokes, `D1`–`D5` guards, & non-destructive rollback. | `[ ] Pending` |
| **Draft Defaults `R1`–`R7`** *(see `PHASE_04_M1_GATE_G3_READINESS.md` §2)* | Qualified SQL / Security Reviewer + Project Owner | Explicit confirm/edit note on multi-role PK (`R1`), explicit `publication_eligible` (`R2`), self-demotion (`R3`), idempotent no-op (`R4`), `display_name` fallback (`R5`), GoTrue `auth.users` test insert cols (`R6`), & published-only views (`R7`). | `[ ] Pending` |
| **Supabase Auth Config (`HD-3`) & Baseline Snapshot** | Project Owner | Dashboard confirmation: *Allow new users to sign up = OFF*, *min password length `>= 12`*, restricted Site/Redirect URLs, plus fresh read-only `164`-row baseline CSV (`0` view rows). | `[ ] Pending` |
| **Gate G2 Execution & Closure (`V1`–`V13`)** | Project Owner *(executes)* + Qualified Reviewer *(verifies)* | Manual run of `0006` + `verify_migration_0006.sql` in Supabase SQL Editor with archived CSV/notice outputs for `V1`–`V13` (`V13` proving `164` pilot rows untouched & `0` `@example.invalid` test users). | `[ ] Pending` |
| **Gate G3 Private Admin Bootstrap (`HD-2`)** | Project Owner *(only after G2 closes)* | Manual dashboard invite (never committed to Git) + one-time `initial_admin_bootstrap` SQL check (`1` admin row, `1` audit row, `164` pilot rows untouched). | `[ ] Blocked on G2` |
| **Gate G4 Observation Verification / Publication** | Scientific Owner / Project Owner *(only after G3 closes)* | Separate explicit scientific sign-off per observation/batch (+ future-phase `D1` dataset/ref publish RPC design). | `[ ] Blocked on G3` |

### B. Short Numbered Checklists (Owner vs. Reviewer)

**Actions You Can Take (Project Owner — No SQL Execution Yet):**
1. Send this handoff (`docs/PHASE_04_M1_GATE_G2_HANDOFF.md`) + commit `2e8fca6` SQL files to the qualified SQL/security reviewer.
2. In Supabase Dashboard → Authentication, confirm **Allow new users to sign up = OFF**, **minimum password length `>= 12`**, and approved **Site/Redirect URLs** (`HD-3`).
3. Export a fresh read-only baseline snapshot confirming `164` unpublished pilot rows (`160` S + `4` I, `0` R) and `0` rows in both public views.
4. Keep your intended initial `admin` email private (`HD-2`) — do **not** paste or commit it to Git.
5. **Only after** the reviewer approves Step R1–R2 below, manually execute `20261230000006_auth_and_roles.sql` and `verify_migration_0006.sql` in Supabase SQL Editor and archive the `V1`–`V13` CSV/notice outputs.

**Actions Requiring the Qualified SQL / Security Reviewer:**
1. Inspect `supabase/migrations/20261230000006_auth_and_roles.sql` and `supabase/verification/verify_migration_0006.sql` (`2e8fca6`) against Checklist `B1`–`E6` and Section 5 high-risk focus areas.
2. Confirm or request edits to defaults `R1`–`R7` (`multi-role`, explicit eligibility flag, self-demotion, no-op return, metadata fallback, `auth.users` test cols, published-only views).
3. Record written approval in the sign-off table below **before** the Project Owner executes Migration `0006`, and review the post-execution `V1`–`V13` evidence to close Gate G2.

### Reject (Stop Immediately) If Any Occur
- Any modification to Migrations `0001`–`0005` or DML/DDL on existing AMR/reference tables.
- Any dataset/reference publishing RPC (`D1` violation) or bulk publish path (`D2` violation).
- Any `SECURITY DEFINER` function missing empty `search_path`, schema qualification, or `PUBLIC` execute revoke.
- Any email, UUID, secret, or credential committed in SQL or documentation (`HD-2`).
- Any `V1`–`V13` check missing evidence or failing, or any deviation from `164` unpublished pilot rows (`V13`).

### Pass (Approve Gate G2 Execution Only When All Met)
- Draft files inspected line-by-line; Checklist `A1`–`E6` and `R1`–`R7` signed off.
- Supabase Auth Dashboard `HD-3` settings applied manually and baseline snapshot archived.
- Reverse-order rollback verified non-destructive.
- Post-execution `V1`–`V13` CSV/notice outputs archived before proceeding to Gate G3.

### Reviewer Handoff Sign-Off (Pending)
| Role | Responsibility | Name / Initials | Date | Outcome |
| --- | --- | --- | --- | :---: |
| Qualified SQL / Security Reviewer | Inspect drafted `0006` + `verify_migration_0006.sql` against Checklist `B1`–`E6`, Section 5 & `R1`–`R7` | *(Pending)* | *(Pending)* | `[ ] Pending` |
| Project Owner | Confirm `HD-3` dashboard settings, baseline snapshot & manual execution approval | *(Pending)* | *(Pending)* | `[ ] Pending` |

---

## 8. Companion Documentation

- `docs/PHASE_04_M1_GATE_G1_REVIEW.md`
- `docs/PHASE_04_M1_GATE_G2_CHECKLIST.md`
- `docs/PHASE_04_M1_READINESS_REVIEW.md`
- `docs/PHASE_04_05_AUTH_SCHEMA_REVIEW.md`
- `docs/PHASE_04_06_DECISION_SIGNOFF.md`
- `docs/PHASE_04_10_REPORT.md`
- `docs/BUILD_STATUS.md`

---

**Gate G2 Handoff Status:** **SQL DRAFTS READY FOR QUALIFIED HUMAN REVIEW (Commit `2e8fca6`; Documentation Updated Only).** Stopped at Gate G2. Static checks passed; zero live SQL executed, zero live Supabase changes, zero accounts provisioned, zero pilot records published, zero credentials exposed.
