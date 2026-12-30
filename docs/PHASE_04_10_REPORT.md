# AMR Sentinel — Phase 04.10 Report: Pilot Import Closure

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 04.10 — Pilot Import Closure & Proposed Phase 4 Plan  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Completion Status:** **CLOSED & VERIFIED — Pilot Data Safely Staged (Unpublished); Ready for Phase 4 Planning Review**

---

## Executive Summary

All **9** Phase 04.9 verification CSV files stored in `chatgpt stuff/` were independently inspected and cross-checked against `supabase/verification/post_pilot_import_verify.sql`. Every safety, provenance, polarity, rounding, uniqueness, RLS, and constraint invariant **passed 100%**.

**Key Verified Pilot Import Metrics:**
- **Observations imported:** **`164`**
- **Susceptible (`reported_measure_type = 'susceptible'`):** **`160`**
- **Intermediate (`reported_measure_type = 'intermediate'`):** **`4`** *(Colistin\* from Table 4.1)*
- **Resistant (`reported_measure_type = 'resistant'`):** **`0`**
- **Published (`is_published = true`):** **`0`**
- **Publication eligible (`publication_eligible = true`):** **`0`**
- **Non-pending (`data_quality_status <> 'pending'`):** **`0`**
- **Null measure types:** **`0`**
- **Duplicate natural-key groups:** **`0`**
- **Rounding outliers (`> 0.25` pp):** **`0`** *(max diff `0.095` pp across `138` comparable rows)*
- **Resistance-column leaks (`number_resistant` / `reported_resistance_pct`):** **`0`**
- **Migration `0005` CHECK constraints:** **All `5 / 5` `ACTIVE_VALIDATED`**
- **Public views exposed to `anon`:** **`0` rows** in both `published_resistance_observations` and `published_surveillance_observations`

**Safety rules honored:** Zero live database writes, zero new migrations, pilot import not re-run, zero records published, original raw datasets untouched, and all quarantined records remain excluded (`18` pilot quarantine + `9,289` legacy master quarantine).

---

## 1. CSV Filename vs. SQL Query Cross-Reference

> **Note on file naming:** The saved CSV filenames `P2`–`P9` in `chatgpt stuff/` are shifted relative to the query numbers (`P2`–`P9`) in `supabase/verification/post_pilot_import_verify.sql` (in particular, `P6`–`P9` correspond to SQL queries `P7`, `P8`, `P9`, and `P2`, respectively). The table below maps each filename by its actual columns and contents.

| CSV Filename (`chatgpt stuff/`) | Actual SQL Query (`post_pilot_import_verify.sql`) | Verified Output Summary | Status |
| --- | --- | --- | :---: |
| `Phase 04.9 P1 Verification.csv` | **`P1`** (row count & safety invariants) | `total_rows=164`, `published=0`, `eligible=0`, `non_pending=0`, `r_col_leaks=0`, `null_measure_type=0` | **PASS** |
| `Phase 04.9 P2 Verification.csv` | **`P3`** (`Table 3.7` year distribution) | `2017: 9`, `2018: 9`, `2019: 9`, `2020: 9`, `2021: 9`, `2022: 10`, `2023: 10` *(sum = `65`)* | **PASS** |
| `Phase 04.9 P3 Verification.csv` | **`P4`** (rounding vs PDF `%`) | `comparable_rows=138`, `rounding_outliers=0`, `max_abs_diff_pp=0.095` | **PASS** |
| `Phase 04.9 P4 Verification.csv` | **`P5`** (provenance & denominator) | All 7 defect counters = **`0`** | **PASS** |
| `Phase 04.9 P5 Verification.csv` | **`P6`** (reference table staging) | `countries (IND): 1/0`, `data_sources: 1/0`, `datasets: 1/0`, `organisms: 4/0`, `antibiotics: 21/0` *(0 published)* | **PASS** |
| `Phase 04.9 P6 Verification.csv` | **`P7`** (public security-invoker views) | `published_resistance_observations: 0`, `published_surveillance_observations: 0` | **PASS** |
| `Phase 04.9 P7 Verification.csv` | **`P8`** (duplicate natural keys) | `duplicate_key_groups=0` | **PASS** |
| `Phase 04.9 P8 Verification.csv` | **`P9`** (5 Migration `0005` constraints) | All 5 constraints = `ACTIVE_VALIDATED` | **PASS** |
| `Phase 04.9 P9 Verification.csv` | **`P2`** (table & measure breakdown) | `Table 3.7` S=`65` (`1` NULL `%`, `2` `n<30`), `Table 4.1` I=`4` + S=`32`, `Table 5.1` S=`21` (`4` NULL `%`, `4` `n<30`), `Table 5.2` S=`42` (`21` NULL `%`, `25` `n<30`) *(sum = `164`: `160` S + `4` I)* | **PASS** |

---

## 2. Detailed Verified Check Breakdown

### A. Table & Measure Polarity Breakdown (`P2` / CSV `P9`)
| Source Table | Measure Type | Rows | Suppressed `%` (`NULL`) | Small Denominator (`n < 30`) |
| --- | --- | ---: | ---: | ---: |
| `Table 3.7` (*K. pneumoniae*, `2017–2023`) | `susceptible` | `65` | `1` | `2` |
| `Table 4.1` (*A. baumannii*, `all_except_faeces`) | `intermediate` *(Colistin\*)* | `4` | `0` | `0` |
| `Table 4.1` (*A. baumannii*, `all_except_faeces`) | `susceptible` | `32` | `0` | `0` |
| `Table 5.1` (*S. Typhi* / *S. Paratyphi A*, blood) | `susceptible` | `21` | `4` | `4` |
| `Table 5.2` (*S. Typhi*, blood, subnational) | `susceptible` | `42` | `21` | `25` |
| **Total** | **`160` S + `4` I** | **`164`** | **`26`** | **`31`** |

*Arithmetic check:* `comparable_rows (138) + suppressed_pct_nulls (26) = 164` exact.

### B. Multi-Year Fidelity (`P3` / CSV `P2`)
`Table 3.7` retains actual surveillance years (`2017`–`2021`: `9` drugs each because `Cefazolin` `*` rows are quarantined; `2022`–`2023`: `10` drugs each), proving report publication year (`2023`) did **not** overwrite data year.

### C. Validated Constraints (`P9` / CSV `P8`)
All 5 Migration `0005` `CHECK` constraints report `ACTIVE_VALIDATED`:
1. `obs_measure_polarity_isolation`
2. `obs_publication_gate`
3. `obs_reported_measure_type_check`
4. `obs_reported_numerator_lte_tested`
5. `obs_year_or_period_required`

### D. Reference Records (`P6` / CSV `P5`)
All staged reference records exist with `published_rows = 0`:
- `countries (IND)`: `1`
- `data_sources (icmr-amrsn)`: `1`
- `datasets (2023 pilot)`: `1`
- `organisms (pilot 4)`: `4`
- `antibiotics (pilot 21)`: `21`

---

## 3. Local Validation & Test Results

| Check | Command | Exit Code | Result |
| --- | --- | ---: | --- |
| Phase 04.5 tests | `npm run data:test-import-045` | `0` | **6/6 passed** |
| Pilot 2023 tests | `npm run data:test-pilot-2023` | `0` | **6/6 passed** |
| Phase 04.3 tests | `npm run data:test-043` | `0` | **5/5 passed** |
| Phase 04.2 tests | `npm run data:test-india` | `0` | **5/5 passed** |
| ESLint | `npm run lint` | `0` | **0 errors, 0 warnings** |
| TypeScript | `npm run typecheck` | `0` | **0 errors** |

**Total automated data tests passed: `22 / 22`.**

---

## 4. Proposed Phase 4 Implementation Plan — Authentication & Role Management *(Proposal Only — Not Implemented)*

### Objective
Introduce secure Supabase Auth with minimal, least-privilege role-based access control (RBAC) so authorized curators/reviewers can verify and approve unpublished observations without ever exposing privileged service-role keys to the browser or allowing unauthenticated writes.

### Scope & Architecture

1. **Dependencies (Minimal)**
   - Add `@supabase/ssr` for Next.js App Router cookie-based server session handling (preserving `@supabase/supabase-js`).

2. **Database Role & Audit Schema (Migration `0006` — Draft After Approval)**
   - `public.user_profiles` (`user_id uuid PK REFERENCES auth.users(id) ON DELETE CASCADE`, `display_name text`, `institution text NULL`, `created_at`, `updated_at`).
   - `public.user_roles` (`user_id uuid`, `role text CHECK (role IN ('viewer', 'researcher', 'curator', 'admin'))`, `granted_by uuid NULL`, `granted_at timestamptz`, PK `(user_id, role)`).
   - `public.audit_events` (append-only log for review/verification/publish state transitions: `actor_id`, `entity_type`, `entity_id`, `action`, `previous_state jsonb`, `next_state jsonb`, `created_at`).
   - `SECURITY DEFINER` helper `public.has_role(required_role text)` with `SET search_path = ''` so RLS policies can check roles safely without recursive policy evaluation.

3. **RLS Policy Model (Least Privilege)**
   - **`anon` / `viewer` / `researcher`:** Read-only access to explicitly published rows (`is_published = true`, `publication_eligible = true`, `data_quality_status = 'verified'`). Zero writes.
   - **`curator`:** Read unpublished staging records; update `data_quality_status` / `publication_eligible` / `provenance_notes` on staging records (all logged to `audit_events`). Cannot manage roles.
   - **`admin`:** Full curation + publication approval (`is_published`) + role assignment via server-verified endpoints only. Never exposed via client-side service keys.
   - Users can read their own `user_profiles` / `user_roles`; zero self-role escalation!

4. **Next.js App Router Auth Layer**
   - `src/lib/supabase/client.ts` (browser client with anon key only, for sign-in/sign-out forms).
   - `src/lib/supabase/middleware.ts` + `src/proxy.ts` (Wait: verify Next.js `16.5.3` docs for `proxy.ts` vs `middleware.ts` before implementing!).
   - Server helpers `getCurrentUser()` and `requireRole(role)` using `supabase.auth.getUser()` (never trusting `getSession()` alone on the server).
   - Minimal auth routes: `/login`, `/auth/callback`, `/account` (respecting Phase 2 design tokens).
   - Protected `/review` (or `/admin/review`) shell deferred until Auth is verified, allowing curators to inspect the `164` staged records alongside provenance and approve/reject transitions.

5. **Security & Verification Plan**
   - Configure Auth redirect URLs and disable open signup (invite-only / admin-provisioned curator accounts).
   - Add RLS policy tests proving:
     - `anon` cannot read any of the `164` unpublished rows.
     - `researcher` cannot mutate observations or grant roles.
     - `curator` cannot self-promote to `admin`.
     - Every publication state change emits an `audit_events` row.
   - Keep `SUPABASE_SERVICE_ROLE_KEY` strictly server-side.
   - Update `docs/PROJECT_SPEC.md`, `docs/BUILD_STATUS.md`, and `docs/PHASE_04_AUTH_REPORT.md`.

### Explicit Exclusions From Phase 4
- No bulk publishing of the `164` pilot records without explicit scientific review.
- No dashboard visualization binding (reserved for Phase 6).
- No automated Supabase Cron ingestion jobs (reserved for Phase 5).
- No processing of patient-level `.dta` files.

---

**Phase 04.10 Status:** **COMPLETE & CLOSED.** The `164`-row 2023 pilot import is fully verified, unpublished, and isolated. Work is **STOPPED** awaiting your review of this report and approval to begin **Phase 4 — Authentication & Role Management**.
