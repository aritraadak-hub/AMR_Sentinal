# AMR Sentinel — Phase 04 Status & Completion Checklist

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 04 — Authorized Implementation Complete; Stopped at Human Approval Gates (`G2` / `G3` / `G4`)  
**Date:** 2026-12-31  
**Baseline Commit:** `dc065b5`  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **ALL AUTHORIZED OFFLINE WORK COMPLETE — Phase 04 NOT Yet Closed (Blocked on Human Gates `G2`–`G4`; Phase 05 NOT Started)**

---

## 1. Authorized Implementation Completed in This Cycle

1. **Canonical Auth / RBAC & Validation Library (`src/lib/auth/`):**
   - `src/lib/auth/roles.ts` — Single source of truth for `APP_ROLES = ["researcher", "curator", "admin"]` (**D8**), precedence ordering (`admin > curator > researcher`), permission helpers (`canViewStaging`, `canReviewObservations`, `canPublishObservations`, `canManageRoles`), and **`D4`/`HD-1`** `canViewAuditEvent()` scoping.
   - `src/lib/auth/redirects.ts` — Safe same-origin redirect sanitizer (`getSafeRedirectPath`) rejecting absolute URLs, `//`, `\`, control characters, whitespace padding, and `/login` or `/auth/callback` loops.
   - `src/lib/auth/review-validation.ts` — Pure client/server validation guards mirroring Migration `0006` RPC preconditions (`validateRationale`, `validateDisplayName`, `validateInstitution`, `validateReviewTransition`, `validatePublicationRequest`, `validateRoleChange`), enforcing **`D2`**, **`D5`**, **`D8`**, and `obs_publication_gate` semantics.
   - `src/lib/auth/auth.test.mjs` — Offline Node unit test suite (`10/10` passing), wired as `npm run test:auth` in `package.json`.
2. **Decision `D8` UI Alignment (Mock `viewer` Role Removed):**
   - `src/lib/mock/auth-preview.ts` — Aliased `UserRole = AppRole` and reused canonical `ROLE_DESCRIPTIONS` from `src/lib/auth/roles.ts`.
   - `src/components/auth/RoleBadge.tsx` — Restricted strictly to `researcher`, `curator`, and `admin` (removed `viewer` badge/icon).
   - `src/app/account/page.tsx` — Updated role taxonomy reference card to a 3-column grid rendering `APP_ROLES`.
   - `src/components/layout/AppSidebar.tsx` & `src/components/layout/MobileNavigation.tsx` — Updated fallback role from `"viewer"` to `"researcher"`.
3. **Database Type Definitions Aligned (`src/lib/supabase/database.types.ts`):**
   - Fixed Migration `0005` `resistance_observations.Insert` types (`surveillance_year?: number | null`, `reported_measure_type`, `period_start_year`/`end_year`, `specimen_scope`, `subnational_region`, `stratification_label`, provenance fields, `publication_eligible`).
   - Added drafted Migration `0006` table types (`user_profiles`, `user_roles`, `audit_events`) and `Functions` signatures (`has_role`, `has_any_role`, `curator_review_observation`, `admin_set_observation_publication`, `admin_set_user_role`), explicitly commented as **drafted — NOT live until Gate G2 closes**.
4. **Documentation Drift Resolved (`docs/PROJECT_SPEC.md`):**
   - Resolved roadmap drifts **C1** and **C4** by updating version to `0.4.0`, recording live migrations `0001`–`0005` (`164` staged pilot rows), drafted `0006`, completed auth UI / RBAC utilities, and the synthetic-data multi-mode dashboard foundation (Phases 5.1–5.6).
5. **UI/Validation Bug Fixes & Production Browser QA (`26/26`):**
   - `src/components/auth/LoginForm.tsx` — Enforced **`HD-3` `>= 12`-character** minimum password policy (was `8`), updated placeholder/error messages, removed stale `"Phase 4.2"` copy.
   - `src/components/auth/AccountProfileForm.tsx` — Reused canonical `validateDisplayName()` / `validateInstitution()` and `MAX_DISPLAY_NAME_LENGTH` (`100`) / `MAX_INSTITUTION_LENGTH` (`160`) matching Migration `0006` (was `80`/`120`), added `"Discard edits"` button when dirty, removed stale `"Phase 4.2"` copy.
   - `src/components/review/ReviewWorkspace.tsx`, `src/components/review/ProvenanceDrawer.tsx`, `src/app/account/page.tsx`, `src/components/layout/AppShell.tsx` — Updated all remaining stale `"Phase 4.2"` labels to reflect pending Gates `G2`–`G4`, `D2` two-person separation, and `>= 5`-char audit rationale requirement.
   - Consolidated the single Gate G2 reviewer approval matrix (decision, approver, required evidence) and separate Owner vs. Reviewer numbered checklists inside `docs/PHASE_04_M1_GATE_G2_HANDOFF.md` (§7).
   - Executed headless Chrome Playwright production QA (`next start -p 3100`): **`26/26` passed, `0` failed, `0` console errors, `0` page errors, `0` HTTP `>= 400`, zero horizontal overflow across `/login`, `/account`, `/review`, `/dashboard` at `390px`, `768px`, `1280px`.**

---

## 2. Phase 04 Completion Checklist

### Authorized & Complete
- [x] Auth UI planning, presentation-only `/login`, `/account`, `/review` routes, provenance drawer & empty audit timeline (`Phases 4.1–4.3`, `4.8–4.12`)
- [x] Auth architecture, schema review, `D1`–`D8` sign-off, and readiness review (`Phases 4.4–4.7`, `M1`)
- [x] Gate G1 explicit decisions `HD-1`–`HD-5` recorded (`docs/PHASE_04_M1_GATE_G1_REVIEW.md`)
- [x] Migration `0006` (`20261230000006_auth_and_roles.sql`) & `verify_migration_0006.sql` drafted (`2e8fca6`, static audit passed)
- [x] Gate G2 checklist, reviewer handoff & Gate G3 readiness package (`docs/PHASE_04_M1_GATE_G2_CHECKLIST.md`, `PHASE_04_M1_GATE_G2_HANDOFF.md`, `PHASE_04_M1_GATE_G3_READINESS.md`)
- [x] Pure RBAC, redirect sanitizer & curation validation modules + `10/10` unit tests (`src/lib/auth/`)
- [x] Mock `viewer` role removed across UI & types (`D8`)
- [x] `database.types.ts` aligned with live `0005` + drafted `0006`
- [x] `PROJECT_SPEC.md` synced to resolve drifts **C1** & **C4**
- [x] Full offline test suite (`45/45`), `lint`, `typecheck`, and production `build` passing

### Blocked on Human Approvals (Cannot Be Executed Without Sign-Off)
- [ ] **Gate G2 — Qualified SQL / Security Reviewer Sign-Off:** Review `2e8fca6` SQL drafts against Checklist `B1`–`E6` and confirm draft defaults `R1`–`R7`.
- [ ] **Gate G2 — Manual Auth Dashboard Config (`HD-3`):** *Allow new users to sign up = OFF*, minimum password length `>= 12`, restricted Site/Redirect URLs, and fresh `164`-row baseline snapshot.
- [ ] **Gate G2 — Live Execution & Closure:** Manually apply Migration `0006` in Supabase SQL Editor and archive passing `V1`–`V13` CSV/notice outputs (`V13` confirming `164` pilot rows untouched).
- [ ] **Gate G3 — Private Initial `admin` Provisioning (`HD-2`):** Manually invite initial owner account (never committed to Git) and execute one-time `initial_admin_bootstrap` SQL.
- [ ] **M3–M5 — Live Auth & Read-Only `/review` Wiring:** Install `@supabase/ssr`, verify `sb_publishable_` compatibility, add `src/proxy.ts` (Next.js `16.5.3`), `/auth/callback`, Server Actions, live session UI, and read-only `/review` queue (`0` mutations/publications).
- [ ] **Gate G4 / M6 — Audited Mutations & Scientific Publication Sign-Off:** Enable `curator_review_observation()` & admin-only single-row `admin_set_observation_publication()`; separate explicit scientific approval per observation/batch (plus future-phase `D1` dataset/reference publish RPCs).

---

## 3. Validation Results (Executed `2026-12-31`)

| Command / Check | Passed | Failed | Skipped | Result |
| --- | :---: | :---: | :---: | :---: |
| `npm run test:auth` (`src/lib/auth/auth.test.mjs`) | **10** | 0 | 0 | **PASS** (`EXIT_AUTH=0`) |
| `npm run test:dashboard` (`aggregation` + `adapter`) | **13** | 0 | 0 | **PASS** (`EXIT_DASH=0`) |
| `npm run data:test-india` *(run on `92b7eb6`, scripts untouched since)* | **5** | 0 | 0 | **PASS** (`EXIT_INDIA=0`) |
| `npm run data:test-043` *(run on `92b7eb6`, scripts untouched since)* | **5** | 0 | 0 | **PASS** (`EXIT_043=0`) |
| `npm run data:test-pilot-2023` *(run on `92b7eb6`, scripts untouched since)* | **6** | 0 | 0 | **PASS** (`EXIT_PILOT=0`) |
| `npm run data:test-import-045` *(run on `92b7eb6`, scripts untouched since)* | **6** | 0 | 0 | **PASS** (`EXIT_IMPORT=0`) |
| **Total Automated Unit & Data Tests** | **45** | **0** | **0** | **PASS** |
| Production Browser QA (`playwright-core` + local Chrome, `next start`) *(run on `7c1a19d`; footer text-only edit in `AppShell.tsx` since)* | **26** | 0 | 0 | **PASS** |
| `npm run lint` (`eslint .`) | — | 0 | — | **PASS** (`EXIT_LINT=0`) |
| `npm run typecheck` (`next typegen && tsc --noEmit`) | — | 0 | — | **PASS** (`EXIT_TC=0`) |
| `npm run build` (`next build`, 15/15 routes) | — | 0 | — | **PASS** (`EXIT_BUILD=0`) |

### Tests Skipped / Not Run in This Cycle (Honest Disclosure)
- **Live Migration `0006` & `V1`–`V13` runtime SQL checks:** Skipped (blocked on Gate G2 human approval; no local `psql`/`supabase`/`docker`).
- **Live `@supabase/ssr` session / `src/proxy.ts` / RLS E2E tests:** Skipped (blocked on Gates G2 & G3).
- **Live DB curation / publication mutation tests:** Skipped (blocked on Gate G4).
- **Manual NVDA/VoiceOver screen-reader pass (`HD-4`):** Deferred to Phase 8.

---

## 4. Constraints & Preservation Verified

- Frozen migrations `0001`–`0005` untouched; zero SQL executed against live Supabase.
- All **`164`** live 2023 pilot observations remain `pending`, `publication_eligible = false`, `is_published = false` (`160` S + `4` I, `0` R; `0` rows in public views).
- Zero private account details, emails, UUIDs, or credentials committed.
- **Phase 05 has NOT been started** (remains blocked until Phase 04 formally closes).

---

**Exact Next Action Required From You:** Complete **Gate G2** by (1) having a qualified reviewer approve `2e8fca6` (`supabase/migrations/20261230000006_auth_and_roles.sql` and `supabase/verification/verify_migration_0006.sql`) and defaults `R1`–`R7`, (2) applying **`HD-3`** manually in Supabase Auth Dashboard (*signup = OFF*, *password >= 12*, restricted Redirect URLs) + capturing a fresh `164`-row baseline snapshot, and (3) manually executing Migration `0006` + `verify_migration_0006.sql` and sharing the `V1`–`V13` CSV/notice outputs to close Gate G2 and unlock Gate G3 & M3–M5 live wiring.
