# AMR Sentinel — Phase 4 M1 Report: Authentication Readiness Review

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4 M1 — Authentication Readiness Review *(Pre-Migration `0006` Gate)*  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **READY FOR M1 SQL DRAFTING — Documentation Only; Pending Explicit Approval to Draft Migration `0006`**

---

## Executive Summary

With **Phases 4.1–4.12** (Auth/Curation UI mock preview, visual QA, RBAC architecture, schema review, `D1`–`D8` sign-off, and `45/45` production browser checks) and **Phases 5.1–5.6** (multi-mode synthetic scientific dashboard, `13/13` unit tests, `17/17` production checks) all **complete and green**, this readiness review consolidates:
1. Approved requirements (`D1`–`D8`) and remaining human decisions.
2. External dependencies, technical risks, and formal approval gates.
3. Concrete safeguards preserving all **`164` unpublished 2023 pilot observations**.
4. A testable M1–M6 implementation acceptance checklist.
5. **7 real roadmap-vs-codebase conflicts** discovered during review.

### Strict Restrictions Honored
- **Documentation only:** Zero migrations created or executed (`0001`–`0005` untouched).
- **Zero permission or live Supabase changes.**
- **Zero data published:** All **`164`** live 2023 pilot observations remain `pending`, `publication_eligible = false`, and `is_published = false`.
- **Zero live authentication implemented.**

---

## 1. Approved Requirements Summary & Remaining Decisions

### Approved Baseline (Phase 4.6 Sign-Off `D1`–`D8`)
| ID | Approved Requirement | M1 / Implementation Effect |
| --- | --- | --- |
| **D1** | Defer dataset & reference publishing RPCs | Keep Migration `0006` scoped strictly to `user_profiles`, `user_roles`, `audit_events`, staging `SELECT` policies, `curator_review_observation()`, `admin_set_observation_publication()`, and `admin_set_user_role()`. |
| **D2** | Curator proposes `publication_eligible`; admin approves `is_published` | `curator_review_observation()` forbids modifying `is_published`, and blocks downgrading `data_quality_status` or `publication_eligible` on already-published rows. |
| **D3** | Auto-create `user_profiles` without elevated roles | `handle_new_auth_user()` trigger on `auth.users` truncates/normalizes `display_name` (`<= 100` chars, fallback `'AMR Researcher'`), uses `ON CONFLICT (user_id) DO NOTHING`, and **never** inserts into `user_roles`. |
| **D4** | Curators read scientific data audit events only | `audit_events_select_curator_data` scopes `curator` to `entity_type IN ('observation', 'dataset', 'reference')`; `user_role`/`user_profile` events stay `admin`-only. |
| **D5** | Prevent removing the last `admin` | `admin_set_user_role()` locks `'admin'` rows (`FOR UPDATE`) before counting so concurrent demotions cannot leave `0` admins. |
| **D6** | Keep existing `/login` layout | Retain `pathname === "/login"` standalone branch in `src/components/layout/AppShell.tsx`. |
| **D7** | Mandatory admin TOTP MFA for production | Tracked as a production-launch gate (Phase 8); not blocking Phase 4 invite-only MVP. |
| **D8** | Remove mock `viewer` role on live auth integration | Standardize code & `RoleBadge` on 3 DB roles (`researcher`, `curator`, `admin`); anonymous visitors (`user = null`) retain public read-only access. |

### Remaining Human Decisions (Confirm Before M2 Live Execution)
1. **D4 publish-event visibility:** Confirm `curator` reading `admin` observation publish/unpublish events (`entity_type = 'observation'`) matches team expectations.
2. **Initial `admin` owner account:** Decide which email address will be manually invited in Supabase Auth Dashboard (never commit email/UUID to Git).
3. **Password & session policy:** Confirm recommended `>= 12` char minimum password length and invite-only signup (`Allow new users to sign up = OFF`).
4. **Screen-reader manual pass:** Optional NVDA/VoiceOver check on `/login`, `/account`, `/review`, `/dashboard` (deferred from Phase 5.6).

---

## 2. Dependencies, Risks & Human Approval Gates

### Dependencies
| Item | Current State | Needed By |
| --- | :---: | :---: |
| `@supabase/ssr` package | **Not installed** (`package.json` has `@supabase/supabase-js@2.121.0` only) | M3 |
| `sb_publishable_` key compatibility with `@supabase/ssr` | **Unverified** (currently works with `@supabase/supabase-js` health check) | M3 |
| Supabase Dashboard Auth settings (disable signup, redirect URLs, email templates) | **Pending manual config** | M2 |
| `src/lib/supabase/database.types.ts` update (`user_profiles`, `user_roles`, `audit_events`, 3 RPCs) | **Not added yet** | M1 / M3 |
| `SUPABASE_SERVICE_ROLE_KEY` | **Absent from `.env.local`** — confirmed **not required** for normal auth/curation RPC flow | None (optional future cron) |
| Local DB CLI (`supabase`/`psql`/`docker`) | **Not installed** — all SQL execution/verification stays manual via Supabase SQL Editor | M2 |

### Key Risks & Mitigations
| Risk | Severity | Mitigation |
| --- | :---: | --- |
| **Accidental exposure of `164` pilot rows to `anon`/`researcher`** | High | Retain `0003`/`0004` write revokes; verify `anon` and `researcher` return `0` rows via `verify_migration_0006.sql` before building live UI queries. |
| **RLS recursion on `user_roles`** | High | Use `SECURITY DEFINER` helpers `has_role(text)` / `has_any_role(text[])` with `SET search_path = ''` and `PUBLIC` execute revoked. |
| **Concurrent last-admin lockout** | Medium | Lock `'admin'` rows with `SELECT ... FOR UPDATE` inside `admin_set_user_role()` (`D5`). |
| **Dynamic SSR shift from root layout `cookies()`** | Medium | Reading auth cookies in `src/app/layout.tsx` switches routes from static (`○`) to dynamic (`ƒ`); verify build & response latency during M4 (or fetch session only on client/auth routes if static public pages are preferred). |
| **Malformed `auth.users` metadata breaking user invite** | Medium | Safe trim + length cap (`<= 100`) + fallback `'AMR Researcher'` + `ON CONFLICT DO NOTHING` in `handle_new_auth_user()` (`D3`). |
| **Confusing `% S` / `% I` pilot rows with `% R`** | High | Phase 5.4–5.6 isolated modes (`R`/`S`/`I`/`NS`) and `adapter.ts` polarity isolation are already built and verified (`13/13` unit tests). |

### Mandatory Human Approval Gates
- **Gate G1 (Current):** Approve starting **M1** (drafting `20261230000006_auth_and_roles.sql` and `verify_migration_0006.sql` files only — zero live execution).
- **Gate G2:** Review drafted SQL + configure Supabase Auth Dashboard settings → manually execute Migration `0006` → upload `verify_migration_0006.sql` CSV results (`V1`–`V13`).
- **Gate G3:** Manually provision initial `admin` user + one-time bootstrap SQL block.
- **Gate G4:** Explicit separate sign-off before **any** pilot observation is marked `verified`, `publication_eligible = true`, or `is_published = true`.

---

## 3. Preserving the `164` Unpublished Pilot Observations

Baseline invariants (verified in Phase 04.10; **must remain identical after M1–M5**):
- **`total_rows = 164`** (`160` `susceptible` + `4` `intermediate` *Colistin\**, `0` `resistant`).
- **`is_published = false`** on all `164` rows (**`0` published**).
- **`publication_eligible = false`** on all `164` rows (**`0` eligible**).
- **`data_quality_status = 'pending'`** on all `164` rows (**`0` non-pending**).
- **`0` resistance-column leaks**, **`0` duplicate keys**, **`0` rounding outliers**, **`5/5` Migration `0005` constraints `ACTIVE_VALIDATED`**.
- **Both public views (`published_resistance_observations`, `published_surveillance_observations`) return `0` rows.**

### Preservation Controls
1. Migration `0006` contains **zero** `INSERT`, `UPDATE`, or `DELETE` statements targeting `resistance_observations`, `datasets`, `data_sources`, `countries`, `regions`, `organisms`, or `antibiotics`.
2. Every negative/mutation test in `verify_migration_0006.sql` runs inside `BEGIN ... ROLLBACK;` so zero test changes persist.
3. Because **D1** defers dataset and reference publishing RPCs, even an accidental single-row `is_published = true` still produces **`0` rows** in both public views (defense-in-depth).
4. **Quarantined rows remain excluded:** `18` pilot quarantine rows and `9,289` legacy master CSV rows stay outside Supabase.
5. Re-run the `P1` safety invariant query immediately after applying `0006` and again after M5 read-only `/review` wiring.

---

## 4. Implementation Team Acceptance Checklist (M1–M6)

- [ ] **M1 (SQL Draft):** `20261230000006_auth_and_roles.sql` and `verify_migration_0006.sql` created with D1–D5 safeguards, single `BEGIN ... COMMIT`, reuses `public.set_updated_at()`, `0001`–`0005` untouched, rollback SQL verified.
- [ ] **M2 (Apply & Verify):** Public signup disabled, Redirect URLs set, `0006` manually executed, `V1`–`V13` checks confirmed via CSV, `164` pilot rows confirmed still `pending`/`false`/`false`, initial `admin` bootstrapped with `audit_events` row.
- [ ] **M3 (Auth Core):** `@supabase/ssr` installed, `sb_publishable_` key tested, `src/proxy.ts` (Next.js `16.5.3` convention), `client.ts`, `server-auth.ts` (`getUser()` authoritative!), `redirects.ts` (+ unit tests), `/auth/callback`, Server Actions, `database.types.ts` updated.
- [ ] **M4 (UI Wiring):** Mock `viewer` removed (`D8`), `/login`, `/account`, `UserMenu`, `AppSidebar`, `MobileNavigation` bound to real session state, logged-out redirects to `/login?next=...`, `researcher` receives `403` on `/review`.
- [ ] **M5 (Read-Only `/review`):** Real `164` pilot rows visible **only** to `curator`/`admin`, explicit `S`/`I` polarity badges rendered, `0` rows modified or published.
- [ ] **M6 (Audited Mutations):** `curator_review_observation()` & admin-only single-row `admin_set_observation_publication()` wired with mandatory rationale + `AuditTimeline` backed by `public.audit_events`; `test:dashboard`, `lint`, `typecheck`, `build`, and Playwright QA all green.

---

## 5. Conflicts & Drift Between Roadmap and Current Code

| # | Conflict / Drift | Roadmap / Doc Statement | Current Repository Reality | Resolution Path |
| --- | --- | --- | --- | --- |
| **C1** | **Phase numbering order** | `docs/PROJECT_SPEC.md` (`v0.3.0`) lists **Phase 5 = Data Ingestion & Cron** and **Phase 6 = Scientific Visualization**. | Phases **5.1–5.6** actually completed the **synthetic scientific dashboard** (`R`/`S`/`I`/`NS`) before Phase 4 live auth or cron ingestion. | Update `docs/PROJECT_SPEC.md` during M6/next doc sync to align phase labels cleanly. |
| **C2** | **Duplicate `04.X` naming tracks** | `docs/BUILD_STATUS.md` tracks two overlapping prefixes: data-prep `04.2–04.10` and auth `4.1–4.12` + `M1`. | Disambiguated via report suffixes (`_AUTH_UI_REPORT`, `_UI_QA_REPORT`, `_AUTH_ARCHITECTURE_REPORT`, etc.) — zero file collisions, except `PHASE_04_02_REPORT.md` vs `PHASE_04_02_AUTH_UI_REPORT.md`. | Continue using explicit descriptive suffixes; do not rename historical reports. |
| **C3** | **Mock `viewer` role still in UI** | Decision **D8** specifies exact 3 authenticated roles (`researcher`, `curator`, `admin`). | `src/components/auth/RoleBadge.tsx`, `src/lib/mock/auth-preview.ts`, and `src/app/account/page.tsx` still render a 4th `viewer` badge for preview reference (with D8 note). | Remove `viewer` cleanly during **M4**. |
| **C4** | **`PROJECT_SPEC.md` stale status** | Still states *"Phase 3 — Database Foundation; remote setup pending; no charting/auth"*. | Migrations `0001`–`0005` are live, `164` pilot rows staged, `icon.svg` added, and SVG dashboard foundation is complete. | Refresh `PROJECT_SPEC.md` version/status after Phase 4 completes. |
| **C5** | **Pilot UI/auth phase dependency (`% S`/`% I`)** | Phase 5.3 flagged missing `% S`/`% I` dashboard modes as a blocker before surfacing the `164` pilot rows (`160` S + `4` I + `0` R). | **Resolved in Phases 5.4–5.6:** isolated `R`/`S`/`I`/`NS` selector and adapter are complete and verified (`13/13` tests, `17/17` prod checks). | No longer a blocker for dashboard readiness; only live Auth/RBAC + curation + D1 publishing remain. |
| **C6** | **Root layout static vs. dynamic rendering** | Current build prerenders `14/15` routes as static (`○`). | Reading auth session cookies directly inside `src/app/layout.tsx` (for `AppShell` nav state per D6) switches wrapped routes to dynamic (`ƒ`). | Accept dynamic rendering for session-aware shell in M4 (or fetch user summary lazily on client if static marketing pages are required later). |
| **C7** | **`@supabase/ssr` & Next.js 16 `proxy.ts`** | Older references mention `middleware.ts`. | Next.js `16.5.3` uses **`src/proxy.ts`** (confirmed in `node_modules/next/dist/docs/app/getting-started/proxy.md`), and `@supabase/ssr` is not yet installed. | Use `src/proxy.ts` strictly for optimistic cookie refresh/redirects during **M3**; enforce auth via `getUser()` + RLS/RPCs. |

---

**Phase 4 M1 Readiness Status:** **REVIEW COMPLETE (Documentation Only).** Zero SQL created/executed, zero live DB changes, zero pilot records published, zero live auth implemented. Stopped for review and explicit **Gate G1 approval** to draft `20261230000006_auth_and_roles.sql` and `verify_migration_0006.sql`.
