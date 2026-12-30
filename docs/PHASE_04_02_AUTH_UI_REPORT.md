# AMR Sentinel — Phase 4.2 Report: Authentication and Curation UI Foundation

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4.2 — Authentication & Curation UI Foundation *(Presentation-Only Preview)*  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **COMPLETE — Ready for Review (No Live Auth, Permissions, Migrations, or Database Writes)**

> **Report filename note:** The prompt referenced `docs/PHASE_04_02_REPORT.md`, which already exists in Git history as the completed **Phase 04.2 — Data Cleaning and Standardization** report. To avoid overwriting historical scientific documentation, that file was preserved intact and this report is stored at `docs/PHASE_04_02_AUTH_UI_REPORT.md`.

---

## Executive Summary

Implemented the presentation-only authentication, account profile, role badge, user navigation menu, curator review workspace, provenance inspection drawer, and audit timeline empty-state UI components strictly following the Phase 2 design system (`docs/UI_DESIGN_SYSTEM.md`) and Phase 4.1 plan (`docs/PHASE_04_01_REPORT.md`).

All data rendered by these views comes from clearly labelled synthetic mock constants in `src/lib/mock/auth-preview.ts`. Every page displays explicit preview notices confirming that **no live authentication, role permissions, publishing actions, or database mutations are active**.

### Strict Safety Boundaries Honored
- **No live authentication or authorization:** Zero Supabase Auth calls, zero `@supabase/ssr` added, zero `proxy.ts` / session logic created.
- **No database changes:** Zero SQL migrations executed, zero live Supabase writes, zero schema edits.
- **Pilot data untouched:** All **`164`** live 2023 pilot observations remain staged, pending, ineligible, and unpublished in Supabase.
- **Raw & processed datasets untouched:** Zero modifications under `data/`.
- **Historical report preserved:** `docs/PHASE_04_02_REPORT.md` (Data Cleaning & Standardization) remains unchanged.

---

## 1. Deliverables Implemented

### 1.1 Mock Preview Data (`src/lib/mock/auth-preview.ts`)
- Defined presentation-only TypeScript types: `UserRole`, `MeasurePolarity`, `ReviewQualityStatus`, `MockUserProfile`, `MockReviewObservation`, `MockAuditEvent`.
- Added `MOCK_CURRENT_USER` (clearly labelled mock curator profile `curator.preview@example.org`).
- Added 5 intentionally synthetic `MOCK_REVIEW_OBSERVATIONS` rows (`MOCK-T-A-001` through `MOCK-T-D-005`) covering every visual state:
  - `susceptible` (S), `intermediate` (I), `resistant` (R), and `non_susceptible` (NS) polarity badges.
  - `pending`, `verified`, `flagged`, and `excluded` quality badges.
  - Multi-year period display (`2022–2023`).
  - Small denominator (`n < 30`) marker and suppressed `NULL` percentage rendered as `—`.
  - Minor rounding difference and `qualityFlags` chips.
- Kept `MOCK_AUDIT_EVENTS = []` so `AuditTimeline` renders its scientific empty state during UI review.

### 1.2 Auth & Role Components (`src/components/auth/`)
| File | Type | Purpose |
| --- | --- | --- |
| `src/components/auth/RoleBadge.tsx` | Server | Accessible pill badges for `viewer`, `researcher`, `curator`, and `admin` (icon + text, never color alone) |
| `src/components/auth/UserMenu.tsx` | Client | Header dropdown menu (`aria-haspopup="menu"`, `aria-expanded`, Escape/outside-click close, focus return) linking to `/account`, `/review`, `/login`, with disabled sign-out state |
| `src/components/auth/LoginForm.tsx` | Client | Email/password sign-in preview with password visibility toggle (`aria-pressed`), inline validation (`aria-invalid`, `aria-describedby`), forgot-password preview mode, and non-transmitting status alert |
| `src/components/auth/AccountProfileForm.tsx` | Client | Read-only verified email badge, editable mock `displayName` and `institution` fields, dirty-state detection, and presentation-only save notice |

### 1.3 Curation & Review Components (`src/components/review/`)
| File | Type | Purpose |
| --- | --- | --- |
| `src/components/review/MeasurePolarityBadge.tsx` | Server | Explicit S/I/R/NS badge preventing polarity misinterpretation |
| `src/components/review/ReviewStatusBadge.tsx` | Server | Quality status (`pending`/`verified`/`flagged`/`excluded`) and eligibility (`Ineligible`/`Eligible (Unpublished)`/`Published`) badges |
| `src/components/review/AuditTimeline.tsx` | Server | Chronological audit list component defaulting to a clean `EmptyState` when no events exist |
| `src/components/review/ProvenanceDrawer.tsx` | Client | Accessible slide-over dialog (`role="dialog"`, `aria-modal="true"`, Escape close, backdrop click, body scroll lock, focus return) showing polarity safety warning, measurement check, source provenance, verbatim footnote, disabled workflow action buttons, and `AuditTimeline` empty state |
| `src/components/review/ReviewWorkspace.tsx` | Client | Composes honest `—` KPI strip (`MetricCard`), interactive mock filtering (search, table, polarity, quality status, small-`n`, suppressed-`%`, reset), empty-state preview toggle, `DataTable`, and `ProvenanceDrawer` |

### 1.4 Routes Added (`src/app/`)
| Route | File | Layout |
| --- | --- | --- |
| `/login` | `src/app/login/page.tsx` | Standalone centered canvas via `AppShell` pathname check (no sidebar/header) |
| `/account` | `src/app/account/page.tsx` | Main `AppShell` with `PageHeader`, mock profile card, role summary, role taxonomy reference, and session metadata |
| `/review` | `src/app/review/page.tsx` | Main `AppShell` with `PageHeader`, role preview badge, and `ReviewWorkspace` |

### 1.5 Navigation & Shell Updates
- `src/config/navigation.ts`: Added `clipboard-check`, `user`, `log-in` icon keys, `Curation (Preview)` group (`/review`), and secondary route metadata for `/account` and `/login` (keeping header titles and breadcrumbs accurate).
- `src/components/layout/NavIcon.tsx`: Added `ClipboardCheck`, `User`, and `LogIn` icon mappings.
- `src/components/layout/AppShell.tsx`: Added focused standalone layout branch when `pathname === "/login"` (preserving skip link and footer).
- `src/components/layout/AppHeader.tsx`: Integrated `UserMenu` on the right alongside responsive `Under Development` badge (`hidden sm:inline-flex` to avoid narrow mobile header crowding).
- `src/components/layout/AppSidebar.tsx`: Added mock account card + `Login Page Preview` link in expanded (`264px`) sidebar and avatar link in collapsed (`76px`) sidebar.
- `src/components/layout/MobileNavigation.tsx`: Added matching mock account card with `Account` and `Sign In` buttons in the mobile drawer footer.

---

## 2. Design System & Accessibility Compliance

- **Exact palette preserved:** `#F5FAF6`, `#FFFFFF`, `#15803D`, `#14532D`, `#16A34A`, `#DCFCE7`, `#17352A`, `#D9E7DD` (small restrained semantic accents used only on bordered badges/alerts for `I`/`R`/`NS`/`flagged`/`excluded`).
- **Typography:** `Inter`, `JetBrains Mono` (refs, IDs, footnotes/flags, numbers), and `.tabular-nums`.
- **Honesty:** KPI cards on `/review` display `—` (unavailable) since live staging queries are inactive; suppressed percentages render `—`, never `0%`.
- **Accessibility:** Semantic landmarks, `<label htmlFor>`, `aria-invalid`, `aria-describedby`, `role="alert"`, `role="status"`, `role="dialog"`, `aria-modal="true"`, Escape dismissal, focus return, `:focus-visible`, `prefers-reduced-motion`, and horizontal scroll isolation inside `DataTable`.

---

## 3. Validation Results

| Check | Command | Exit Code | Result |
| --- | --- | ---: | --- |
| ESLint | `npm run lint` | `0` | **PASS** (0 errors, 0 warnings) |
| TypeScript | `npm run typecheck` | `0` | **PASS** (`next typegen && tsc --noEmit`) |
| Production Build | `npm run build` | `0` | **PASS** (14/14 routes compiled and generated via Turbopack) |

**Generated routes confirmed in build output:** `/`, `/_not-found`, `/about`, `/account` *(new)*, `/api/health/database`, `/dashboard`, `/datasets`, `/explorer`, `/login` *(new)*, `/map`, `/methodology`, `/research`, `/review` *(new)*, `/trends`.

> **Interactive Browser QA:** Not executed in this environment because Chrome DevTools remote debugging (`DevToolsActivePort`) is unavailable. Manual visual QA recommended locally via `npm run dev` across desktop (`>=1024px`), tablet (`768px`), and mobile (`390px`) for `/login`, `/account`, and `/review`.

---

## 4. Next Steps (Awaiting Approval)

1. Visually review `/login`, `/account`, and `/review` locally.
2. Confirm the open Phase 4.1 decisions (standalone `(auth)` route group vs `AppShell` branch, 4 vs 3 roles, curator `publication_eligible` permission, MFA timing, and manual initial admin creation).
3. Upon explicit approval, begin **Phase 4.3 — Auth Infrastructure & Migration `0006` Draft** (`@supabase/ssr`, `src/proxy.ts`, RBAC tables, and negative RLS tests).

---

**Phase 4.2 (Auth & Curation UI Foundation) Status:** **COMPLETE & VERIFIED (Presentation-Only).** Stopped for review after committing and pushing to GitHub.
