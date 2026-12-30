# AMR Sentinel — Phase 4.7 Report: Implementation Readiness Review

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4.7 — Implementation Readiness Review *(Documentation & Pre-Draft Audit)*  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **READY FOR MIGRATION `0006` DRAFT — Pending Human Sign-Off on Minor Items Below**

---

## Executive Summary

Cross-checked `docs/PHASE_04_04_AUTH_ARCHITECTURE_REPORT.md`, `docs/PHASE_04_05_AUTH_SCHEMA_REVIEW.md`, `docs/PHASE_04_06_DECISION_SIGNOFF.md`, and `docs/BUILD_STATUS.md` for internal consistency, technical edge cases, outstanding dependencies, and implementation prerequisites prior to drafting **Migration `0006`**.

**Overall Assessment:** **Consistent and ready to proceed to Milestone 1** (`supabase/migrations/20261230000006_auth_and_roles.sql` + `supabase/verification/verify_migration_0006.sql`), provided the 5 implementation safeguards noted in Section 1 and the minor human-review items in Section 4 are incorporated.

### Strict Restrictions Honored
- **Documentation only:** Zero SQL executed, zero migration files created or modified (`0001`–`0005` untouched).
- **Live database unchanged:** Zero writes or configuration changes in Supabase.
- **Pilot data protected:** All **`164`** live 2023 pilot observations remain `pending`, `publication_eligible = false`, and `is_published = false`.

---

## 1. Consistency Audit Across Approved Decisions (D1–D8)

| Decision | Cross-Document Consistency | Technical Edge Cases / Safeguards Required in Migration `0006` |
| --- | :---: | --- |
| **D1** (Defer dataset/ref publishing RPCs) | **Consistent** | Even if an `admin` sets an individual observation `is_published = true`, both public views (`published_resistance_observations`, `published_surveillance_observations`) remain at **`0` rows** until the parent dataset and reference records are published in a later phase. Document this clearly in verification scripts so it is not misread as a bug. |
| **D2** (Curator proposes eligibility; admin publishes) | **Consistent** | `curator_review_observation()` must reject **both** `p_publication_eligible = false` and downgrading `data_quality_status` away from `'verified'` whenever `is_published = true` (otherwise it violates `obs_publication_gate`). Admin must unpublish first. |
| **D3** (Auto-create profile, zero elevated roles) | **Consistent** | `handle_new_auth_user()` must trim and truncate `raw_user_meta_data->>'display_name'` to `<= 100` chars (falling back to `'AMR Researcher'` if blank/NULL) and use `ON CONFLICT (user_id) DO NOTHING`, so malformed metadata can never abort `auth.users` inserts. |
| **D4** (Curator sees scientific audit events only) | **Consistent** | `audit_events_select_curator_data` permits `entity_type IN ('observation', 'dataset', 'reference')`. Note for review: this intentionally includes `admin` observation publication toggle events (`entity_type = 'observation'`), while keeping `user_role` and `user_profile` events strictly `admin`-only. |
| **D5** (Prevent removing last `admin`) | **Consistent** | Inside `admin_set_user_role()`, lock existing `'admin'` rows with `SELECT user_id FROM public.user_roles WHERE role = 'admin' FOR UPDATE` before counting, preventing concurrent demotions from leaving `0` admins. |
| **D6** (Keep existing `/login` layout) | **Consistent** | `AppShell.tsx` keeps the `pathname === "/login"` standalone branch. Note: when `src/app/layout.tsx` starts calling `cookies()` to read session state in M4, routes using the root layout will render dynamically per request (expected for session-aware shells). |
| **D7** (Mandatory admin MFA in future production) | **Consistent** | Tracked as a production-readiness gate (Phase 8); not blocking Phase 4 invite-only launch. Confirm owner can optionally enable TOTP MFA manually after bootstrap. |
| **D8** (Remove mock `viewer` role on live integration) | **Consistent** | Current `src/components/auth/RoleBadge.tsx` and `src/lib/mock/auth-preview.ts` still include `viewer` for the existing mock preview. Clean removal is scoped cleanly to M4 live auth wiring. |

**Cross-document conflicts found:** **None.** Minor nomenclature note: historical data-prep reports (`04.2`–`04.10`) share the `04_XX` prefix with auth reports (`4.1`–`4.7`), but all auth reports carry distinct suffixes (`_AUTH_UI_REPORT`, `_UI_QA_REPORT`, `_AUTH_ARCHITECTURE_REPORT`, `_AUTH_SCHEMA_REVIEW`, `_DECISION_SIGNOFF`, `_READINESS_REVIEW`) with zero filename collisions.

---

## 2. Outstanding Dependencies & Prerequisites

| Category | Item | Status | Needed By |
| --- | --- | :---: | :---: |
| **Package** | Install `@supabase/ssr` (keep `@supabase/supabase-js@2.121.0`) | Not installed | M3 |
| **Key Compatibility** | Confirm `@supabase/ssr` works cleanly with the project's `sb_publishable_` key format in `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Unverified | M3 |
| **Supabase Dashboard** | Disable public email signups (*Allow new users to sign up = OFF*) | Pending manual step | M2 |
| **Supabase Dashboard** | Configure Site URL & Redirect URLs (`http://localhost:3000/auth/callback` + future Vercel origin) | Pending manual step | M2 / M3 |
| **Supabase Dashboard** | Verify invite/reset email template & password min-length (`>= 12` recommended) | Pending manual step | M2 |
| **TypeScript Types** | Add `user_profiles`, `user_roles`, `audit_events`, and 3 RPC signatures to `src/lib/supabase/database.types.ts` | Pending M1/M3 | M3 |
| **Browser QA** | Complete manual visual QA checklist from `docs/PHASE_04_03_UI_QA_REPORT.md` (automated Chrome DevTools unavailable in this environment) | Pending user check | Before M6 sign-off |
| **Env Check** | `SUPABASE_SERVICE_ROLE_KEY` remains absent from `.env.local` — confirm it is **not** needed for Phase 4 auth/curation RPC flow | Confirmed optional | Phase 4 |

---

## 3. Milestone Checklist for Next Implementation Phase

### M1 — Draft Migration `0006` & Verification SQL *(No Live Execution)*
- [ ] Create `supabase/migrations/20261230000006_auth_and_roles.sql` incorporating D1–D5 and Section 1 safeguards (`FOR UPDATE` last-admin lock, safe `display_name` truncation, `is_published = true` downgrade guard, `SET search_path = ''`, column-level `UPDATE` on `user_profiles`).
- [ ] Create `supabase/verification/verify_migration_0006.sql` implementing checks `V1`–`V13` (read-only + `BEGIN ... ROLLBACK` negative tests).
- [ ] Static review verifying zero changes to migrations `0001`–`0005` and zero writes to the `164` staged pilot rows.

### M2 — Manual Migration Apply, Verification & Admin Bootstrap *(User Action)*
- [ ] Back up/confirm baseline snapshot (`164` rows, `0` published, `0` eligible).
- [ ] Disable public signups and set Redirect URLs in Supabase Dashboard.
- [ ] Manually execute Migration `0006` in Supabase SQL Editor.
- [ ] Run `verify_migration_0006.sql` and confirm `V1`–`V13` pass (all `164` rows still unpublished).
- [ ] Create initial `admin` user in Supabase Auth Dashboard and execute one-time manual bootstrap SQL (with `audit_events` row).

### M3 — Auth Core (`@supabase/ssr` + `src/proxy.ts`)
- [ ] Install `@supabase/ssr`.
- [ ] Add `src/lib/supabase/client.ts`, `src/lib/supabase/server-auth.ts`, `src/lib/auth/redirects.ts` (+ unit tests), `src/proxy.ts`, `src/app/auth/callback/route.ts`, and Server Actions (`auth.ts`, `curation.ts`).
- [ ] Run `npm run lint`, `npm run typecheck`, `npm run build`, and redirect unit tests.

### M4 — Wire `/login`, `/account` & Shell Navigation
- [ ] Remove mock `viewer` role (D8) and enforce `researcher | curator | admin`.
- [ ] Connect `LoginForm`, `AccountProfileForm`, `UserMenu`, `AppSidebar`, and `MobileNavigation` to real server-fetched session state (keeping existing `/login` layout per D6).
- [ ] Confirm logged-out redirects to `/login?next=...` and `researcher` receives `403` on `/review`.

### M5 — Read-Only `/review` Staging Viewer
- [ ] Bind `/review` to live staging query (read-only first!) restricted to `curator`/`admin`.
- [ ] Confirm `164` pilot rows (`160` S + `4` I) render with accurate provenance and zero `resistance`-column leaks.
- [ ] Confirm `0` rows modified and `0` rows published.

### M6 — Audited Curation & Admin Publish Actions
- [ ] Wire `ProvenanceDrawer` actions to `curator_review_observation()` and admin-only single-row `admin_set_observation_publication()`.
- [ ] Bind `AuditTimeline` to `public.audit_events` (scoped per D4).
- [ ] Run end-to-end negative RBAC tests, update `docs/BUILD_STATUS.md`, and write `docs/PHASE_04_AUTH_REPORT.md`.

---

## 4. Items Requiring Human Review Before M1

1. **Confirm D4 nuance:** Confirm curators seeing `admin` observation publish/unpublish events (`entity_type = 'observation'`) is acceptable (while `user_role`/`user_profile` events remain `admin`-only).
2. **Confirm password policy & session lifetime:** Recommend `>= 12` character minimum password length in Supabase Dashboard and default JWT expiry/refresh rotation via `@supabase/ssr`.
3. **Confirm initial admin email/owner:** Confirm which account will be invited manually during M2 (do **not** commit email/UUID to Git).
4. **Confirm manual browser QA window:** Verify existing Phase 4.2/4.3 UI checklist from `docs/PHASE_04_03_UI_QA_REPORT.md` when convenient before live auth wiring begins.
5. **Explicit approval to begin M1:** Confirm you want me to draft `supabase/migrations/20261230000006_auth_and_roles.sql` and `supabase/verification/verify_migration_0006.sql` (files only, no live execution).

---

**Phase 4.7 Status:** **COMPLETE (Documentation Only).** Zero SQL executed, zero migrations modified, zero live database changes, and all `164` pilot observations remain unpublished. Stopped for human review before starting M1.
