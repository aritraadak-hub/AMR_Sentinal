# AMR Sentinel — Phase 4.6 Report: Authentication Decision Sign-Off

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4.6 — Authentication & RBAC Decision Sign-Off *(Governance Record Only)*  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **APPROVED & RECORDED — Ready to Draft Migration `0006` Upon Next Approval**

---

## Executive Summary

All eight open architectural and schema decisions (**D1–D8**) documented in `docs/PHASE_04_05_AUTH_SCHEMA_REVIEW.md` have been formally approved and recorded below. This document serves as the authoritative governance baseline for drafting **Migration `0006`** and implementing live authentication and RBAC in subsequent approved phases.

### Strict Restrictions Honored
- **Documentation & sign-off only:** No SQL executed, no migration files created or modified (`0001`–`0005` untouched).
- **Live database unchanged:** Zero writes or configuration changes in Supabase.
- **Pilot data protected:** All **`164`** live 2023 pilot observations remain `pending`, `publication_eligible = false`, and `is_published = false`.
- **No live authentication implemented yet.**

---

## 1. Approved Decision Register (D1–D8)

| ID | Topic | Approved Decision | Concrete Implementation Impact |
| --- | --- | --- | --- |
| **D1** | **Dataset & reference publishing RPCs** | **Defer** dataset and reference publishing RPCs to a later phase. | Migration `0006` remains minimal and focused on `user_profiles`, `user_roles`, `audit_events`, staging `SELECT` policies, observation review (`curator_review_observation`), single-row observation publication (`admin_set_observation_publication`), and role management (`admin_set_user_role`). |
| **D2** | **Curator `publication_eligible` authority** | **Curator proposes** `publication_eligible`; **admin approves** `is_published`. | `curator_review_observation()` allows `curator` (and `admin`) to set `publication_eligible = true` only when `data_quality_status = 'verified'` and `reported_measure_type IS NOT NULL`. Only `admin_set_observation_publication()` (`admin` role) may toggle `is_published`. |
| **D3** | **User profile creation** | **Automatically create** `public.user_profiles` rows without assigning elevated roles. | Migration `0006` adds `public.handle_new_auth_user()` trigger `AFTER INSERT ON auth.users` inserting only into `public.user_profiles` with safe fallback `display_name`. It **never** inserts into `public.user_roles`. |
| **D4** | **Curator visibility of `audit_events`** | Curators may review **scientific data audit events only**. | `audit_events` RLS policy `audit_events_select_curator_data` restricts `curator` reads to `entity_type IN ('observation', 'dataset', 'reference')`. `user_role` and `user_profile` events remain `admin`-only. |
| **D5** | **Last-admin protection** | **Prevent removal of the last `admin`.** | `admin_set_user_role()` verifies inside the transaction that revoking `'admin'` leaves `>= 1` remaining `'admin'` row in `public.user_roles`; otherwise raises an exception and rolls back. |
| **D6** | **Login page layout** | **Keep the existing `/login` layout** for now. | Retain the current focused standalone `pathname === "/login"` branch in `src/components/layout/AppShell.tsx`. No `(auth)` / `(shell)` route-group refactor required for Phase 4 live auth. |
| **D7** | **Admin MFA (TOTP)** | Document **mandatory admin MFA as a future production requirement**. | Phase 4 live auth launches with invite-only email/password; enforcing TOTP MFA on all `admin` accounts is tracked as a mandatory production-readiness gate prior to public launch (Phase 8 security hardening). |
| **D8** | **Mock `viewer` role cleanup** | **Remove the mock `viewer` role** during live authentication integration. | When wiring live auth into the UI, restrict `RoleBadge` and auth types strictly to the 3 database roles: `researcher`, `curator`, `admin`. Anonymous visitors (`user = null`) represent public read-only access. |

---

## 2. Resulting Migration `0006` Scope Summary

Approved scope for the upcoming draft (`supabase/migrations/20261230000006_auth_and_roles.sql`):
- **Tables (3):** `public.user_profiles`, `public.user_roles`, append-only `public.audit_events` (all with RLS enabled).
- **Triggers (2):** `trg_user_profiles_set_updated_at` (reuses `public.set_updated_at()` from `0004`) and `on_auth_user_created` (`public.handle_new_auth_user()`, zero role grants).
- **Role helpers (2):** `public.has_role(text)` and `public.has_any_role(text[])` (`SECURITY DEFINER`, `SET search_path = ''`, execute revoked from `PUBLIC`).
- **RPCs (3):**
  1. `public.curator_review_observation(...)` (`curator` / `admin`, D2)
  2. `public.admin_set_observation_publication(...)` (`admin` only, D2)
  3. `public.admin_set_user_role(...)` (`admin` only, last-admin guard, D5)
- **Additive staging `SELECT` policies:** Across existing 7 AMR/reference tables for `curator` and `admin` only (all write revokes from `0003`/`0004` preserved).
- **Explicitly deferred (out of `0006`):** Dataset/reference publishing RPCs (D1), `(auth)` route-group refactor (D6), mandatory MFA enforcement (D7).

---

## 3. References

- Architecture plan: `docs/PHASE_04_04_AUTH_ARCHITECTURE_REPORT.md`
- Schema review & verification matrix (`V1`–`V13`): `docs/PHASE_04_05_AUTH_SCHEMA_REVIEW.md`
- Build tracker: `docs/BUILD_STATUS.md`

---

**Phase 4.6 Status:** **COMPLETE & SIGNED OFF (Documentation Only).** Ready to proceed to **drafting Migration `0006` and verification SQL** once requested. Stopped for review.
