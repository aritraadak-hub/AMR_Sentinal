# AMR Sentinel — Phase 4.1 Report: Authentication UI Planning

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4.1 — Authentication & Curation UI Planning  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **PLANNING COMPLETE — Awaiting Review & Approval (No Code, Auth, or Database Changes Executed)**

---

## Executive Summary

This report defines the UI/UX architecture, route structure, component inventory, accessibility standards, and staged implementation milestones for **AMR Sentinel** authentication, account management, role-aware navigation, and the curator review workspace.

The plan builds directly on:
- The completed Phase 2 design system and application shell (`docs/UI_DESIGN_SYSTEM.md`, `src/app/globals.css`, `src/config/navigation.ts`, `src/components/layout/*`, `src/components/ui/*`).
- The Phase 04.10 verified staging baseline (`docs/PHASE_04_10_REPORT.md`): **`164`** live 2023 pilot observations (`160` susceptible + `4` intermediate *Colistin\**; `0` resistant; `0` published; `0` publication-eligible; `0` non-pending; `26` suppressed `NULL` percentages; `31` small-denominator `n < 30` rows).
- The Next.js `16.5.3` App Router conventions verified in `node_modules/next/dist/docs/app/getting-started/proxy.md` (specifically `src/proxy.ts` replacing `middleware.ts` for optimistic request handling, paired with server-side Data Access Layer verification).

### Strict Scope Boundaries Honored
- **Planning only:** No authentication logic, role tables, or UI components were implemented.
- **No database changes:** No live Supabase writes, no new SQL migrations, and no RLS modifications.
- **No data changes:** No observations were published, no raw or processed datasets were modified, and no quarantined records were touched.
- **No credential exposure:** `.env.local` remains untouched and unread.

---

## 1. Design System Consistency

All authentication, account, and curation interfaces must strictly reuse the established Phase 2 light-only scientific palette and typography defined in `src/app/globals.css` and `src/config/site.ts`.

### 1.1 Color Tokens

| Token | Hex | CSS Variable | Tailwind Class | Auth / Curation Usage |
| --- | --- | --- | --- | --- |
| Background | `#F5FAF6` | `--amr-background` | `bg-background` | Page canvas, `/login` backdrop, subtle table headers, read-only field fill |
| Surface (White) | `#FFFFFF` | `--amr-white` | `bg-surface` | Login card, profile cards, review table container, modals/drawers, inputs |
| Primary | `#15803D` | `--amr-primary` | `bg-primary`, `text-primary` | Primary submit buttons (`Sign In`, `Save Profile`), active icons, `:focus-visible` outlines |
| Forest Green | `#14532D` | `--amr-forest` | `text-forest`, `bg-forest` | Headings (`h1`–`h3`), KPI values, active nav text, primary hover emphasis |
| Emerald | `#16A34A` | `--amr-emerald` | `bg-emerald`, `text-emerald` | Live status dots, verified/active account indicator, `BrandMark` core |
| Light Green | `#DCFCE7` | `--amr-light-green` | `bg-light-green` | Active nav pill, role badge background (`researcher`/`curator`/`verified`), selection |
| Text | `#17352A` | `--amr-text` | `text-foreground` | Form labels, body copy, table cells, secondary metadata |
| Border | `#D9E7DD` | `--amr-border` | `border-border` | Card borders, input outlines, sidebar/header dividers, table rules |

> **Semantic warning/error accents (restrained, accessible):** Form validation errors, destructive confirmations (`Exclude`, `Sign Out` warning states if any), and `flagged` / `non_susceptible` / `intermediate` badges should use high-contrast neutral/amber/rose utility accents *only* as small bordered badges or inline alert strips—never large saturated backgrounds—preserving the calm green-and-white scientific identity. Exact contrast ratios (`>= 4.5:1` for text, `>= 3:1` for UI chrome) must be verified during implementation.

### 1.2 Typography, Elevation, and Honesty Rules
- **Sans (`--font-sans`):** `Inter` for all headings, labels, navigation, and prose.
- **Mono (`--font-mono`):** `JetBrains Mono` for UUIDs, dataset slugs, table refs (`Table 3.7`), PDF page citations, and audit event IDs.
- **Numerical alignment:** `.tabular-nums` on every count, percentage, rounding difference, and review KPI figure.
- **Surface styling:** White cards with `border border-border`, moderate radii (`rounded-xl` for cards/tables, `rounded-lg` for buttons/inputs), restrained shadow (`shadow-[0_1px_2px_0_rgba(20,83,45,0.04)]`). **No glassmorphism, no heavy gradients, no flashy animations.**
- **Data honesty:** Empty/unavailable review counters render as an em dash (`—`), never `0`. Missing/suppressed percentages render as `NULL` / `— (suppressed)`, never `0.0%`.
- **Minor doc drift noted (for future cleanup):** `src/components/layout/AppSidebar.tsx` currently uses `w-[264px]` expanded / `w-[76px]` collapsed, whereas `docs/UI_DESIGN_SYSTEM.md` lists `260px` / `72px`. Implementation plans below reference the actual code widths (`264px` / `76px`).

---

## 2. Proposed Route Architecture & Access Policy

Currently, `src/app/layout.tsx` wraps every route directly in `<AppShell>`. For Phase 4, public surveillance pages remain inside `AppShell`, while `/login` benefits from a focused, minimal shell so unauthenticated visitors see a clean sign-in card without unnecessary workspace chrome.

**Recommended structural approach (during implementation, not yet built):**
- Option A (Preferred): Split into Next.js route groups—`src/app/(shell)/...` for all main app routes (using `AppShell`) and `src/app/(auth)/login/page.tsx` for the standalone centered login card—keeping all existing public URLs identical (`/`, `/dashboard`, `/map`, `/explorer`, `/trends`, `/datasets`, `/research`, `/methodology`, `/about`).
- Option B (Minimal diff): Keep `src/app/layout.tsx` untouched and render `/login` cleanly inside `AppShell`. Slightly simpler file diff, but gives the login page a sidebar and header that duplicate focus.

### Route & Role Access Matrix

| Route | Purpose | Layout | Unauthenticated (`anon`) | `viewer` / `researcher` | `curator` | `admin` |
| --- | --- | --- | --- | --- | --- | --- |
| `/`, `/dashboard`, `/map`, `/explorer`, `/trends`, `/datasets`, `/research`, `/methodology`, `/about` | Existing public scientific platform | Main `AppShell` | Allowed (published data only) | Allowed (published data only) | Allowed | Allowed |
| `/login` | Invite-only email/password sign-in | Minimal auth layout (centered card) | Allowed | Redirect to `next` or `/account` | Redirect to `next` or `/review` | Redirect to `next` or `/review` |
| `/auth/callback` | Supabase Auth PKCE / recovery callback route handler | Route Handler (no UI) | Exchanges valid code, redirects safely | Same | Same | Same |
| `/account` | Profile info, assigned roles, password/reset info, sign out | Main `AppShell` | Redirect `/login?next=/account` | Allowed (own profile only) | Allowed (own profile only) | Allowed (own profile only) |
| `/review` | Curator review workspace for unpublished staging records | Main `AppShell` | Redirect `/login?next=/review` | Forbidden (`403` / unauthorized state) | Allowed (read staging + curate transitions) | Allowed (full curation + publish approval) |
| `/admin/users` *(Deferred)* | Future role assignment & invite management | Main `AppShell` | Redirect `/login` | Forbidden | Forbidden | Planned future phase (not in initial auth UI) |

**Access control principle:** In Next.js `16.5.3`, `src/proxy.ts` performs **optimistic** session cookie refresh and coarse redirect checks only. Every protected Server Component, Server Action, and Route Handler must independently verify the user via `supabase.auth.getUser()` (never `getSession()` alone) and enforce permissions via PostgreSQL RLS + `public.has_role()`.

---

## 3. Detailed UI & UX Specifications

### 3.1 Login Page (`/login`)

**Goal:** Calm, trustworthy academic sign-in experience consistent with a publication-oriented research platform—no marketing clutter, no open self-registration.

**Layout Structure:**
- Centered single column (`max-w-[420px]`, vertical centering with generous top/bottom padding on `bg-background`).
- **Header stack above card:** `BrandMark` (`size={36}`), `AMR Sentinel` wordmark (`text-forest`), subtitle `Antimicrobial Resistance Surveillance and Intelligence Platform`, and subtle `Return to platform` link back to `/`.
- **Card (`rounded-xl border border-border bg-surface p-6 sm:p-8`):**
  - `h1`: `Sign in to AMR Sentinel`
  - Supporting copy: `Access curator review workflows and account settings. Accounts are provisioned by invitation.`
  - **Form fields:**
    - `Email address` (`type="email"`, `autoComplete="email"`, `required`, explicit `<label htmlFor="login-email">`).
    - `Password` (`type="password"`, `autoComplete="current-password"`, `required`, trailing show/hide toggle button with `aria-label="Show password"` / `"Hide password"` and `aria-pressed`).
  - **Inline error region (`role="alert"`, `aria-live="assertive"`):** Generic safe auth failure message (e.g., `"Invalid email or password."` — never leaking whether an email exists). Also handles query-string states such as expired invite/callback links or signed-out confirmations (`role="status"`).
  - **Primary submit button:** Full-width `bg-primary text-white hover:bg-forest` button with label `Sign in` / loading state `Signing in...` (`disabled`, `aria-busy="true"`).
  - **Secondary actions / notices:**
    - Subtle `Forgot password?` action opening a password-reset email request state (inline card swap or `/login?mode=reset` with same rate-limited, non-enumerating feedback: `"If an account matches this email, a reset link has been sent."`).
    - Restrained invite-only callout strip (`bg-background border border-border rounded-lg p-3 text-xs`): `"Public viewing of published surveillance data does not require an account. Request curator access from your project administrator."`
- **Safe redirect handling:** If `?next=` is present, validate strictly that it starts with a single `/` and is not protocol-relative (`//`) or external; otherwise fall back to `/account` (or `/review` for curator/admin).

### 3.2 Account Profile Page (`/account`)

**Goal:** Give authenticated users clear visibility into their identity, research role(s), and session state without exposing any role-escalation or admin controls.

**Layout Structure (inside `AppShell`, reusing `PageHeader`, `Breadcrumbs`, `SectionCard`):**
- **Breadcrumb:** `AMR Sentinel / Account / Profile`
- **`PageHeader`:** Title `Account Profile`, concise description `Manage your researcher identity, view assigned platform roles, and control your active session.`, right-side action `Sign out` button (secondary outline style).
- **Two-column responsive grid (`grid-cols-1 gap-6 lg:grid-cols-3`):**
  1. **Profile Details Card (`lg:col-span-2`, `SectionCard`):**
     - `Email address` — **read-only** input (`bg-background/60`, subtle `Verified` badge if confirmed). Changes handled via administrator/Supabase Auth email flow, not inline edit.
     - `Display name` — editable text input (`maxLength`, inline validation).
     - `Institution / Affiliation` — optional editable text input (e.g., academic department, hospital, surveillance lab).
     - `Save changes` primary button (disabled when pristine; accessible `role="status"` confirmation banner on save; `role="alert"` on failure).
  2. **Access & Roles Card (`lg:col-span-1`, `SectionCard`):**
     - Displays assigned role badge(s) from `public.user_roles` (`viewer`, `researcher`, `curator`, `admin`). Default clearly reads `No elevated role assigned` / `viewer` if none granted.
     - Short read-only capability summary bullet list (e.g., `Can inspect unpublished staging records` for `curator`).
     - Explicit note: `"Role assignments are managed by platform administrators and cannot be modified here."`
  3. **Security & Session Card (`lg:col-span-3` or stacked beneath profile):**
     - Session metadata in `.font-mono`/`.tabular-nums`: user ID (truncated with copy button), last sign-in timestamp (UTC/local), auth method (`Email & Password`).
     - `Change password` expandable section or link to password reset email flow (requires current session verification).
     - Clear `Sign out` control (terminates Supabase session cookie and redirects to `/`).

### 3.3 User Navigation States

`src/config/navigation.ts` remains the **single source of truth** for navigation items. Extend `NavGroup` metadata with an optional `visibility` field (`"public" | "authenticated" | "curator" | "admin"`) and add `NavIconKey` entries (`"clipboard-check"`, `"user"`, `"log-in"`, `"log-out"`).

#### Role-Based Visibility in Sidebar Groups
- **Public groups (always visible):** `Overview` (`/`), `Surveillance` (`/dashboard`, `/map`, `/explorer`, `/trends`), `Research` (`/datasets`, `/research`), `Information` (`/methodology`, `/about`).
- **Curation group (visible only to `curator` and `admin`):**
  - `Review Workspace` (`/review`) with icon `clipboard-check`.
  - Optional future badge showing pending count (from server prop; renders `—` if unavailable).
- **Never render disabled admin links to unauthorized users**—hide restricted groups cleanly on the server before passing navigation state to the shell (while still enforcing access on the route and database layers).

#### Shell Surface Matrix

| User State | `AppSidebar` Expanded (`264px`) | `AppSidebar` Collapsed (`76px`) | `AppHeader` (`h-16`) | `MobileNavigation` Drawer (`280px`/`85vw`) |
| --- | --- | --- | --- | --- |
| **Logged Out** | Status card + subtle footer link `Sign in` (`LogIn` icon) above collapse toggle | Icon-only `Sign in` link with `title="Sign in"` + `aria-label="Sign in"` | Compact `Sign in` link (`rounded-lg border border-border px-3 py-1.5 text-xs font-medium text-forest`) next to status pill | Footer section below nav groups with full-width `Sign in` link closing drawer on click |
| **`viewer` / `researcher`** | Compact user summary card (initials avatar, display name, role pill `Researcher`/`Viewer`, link to `/account`, `Sign out` icon button) | Initials avatar button linking to `/account` (`title` + `aria-label` with name & role) | Compact account pill/menu button (initials + chevron, dropdown: `Account Profile`, `Sign out`) | Same public groups + footer user card with `Account Profile` link and `Sign out` button |
| **`curator`** | Adds `Curation` group (`Review Workspace` `/review`) + user summary card with `Curator` role pill | Divider + `ClipboardCheck` icon link to `/review` + avatar button | Account dropdown adds quick link `Review Workspace` | Adds `Curation` group + user card with `Curator` pill, `Account Profile`, `Sign out` |
| **`admin`** | Same as `curator` with `Admin` pill *(future `Administration` group added only when `/admin/users` is approved)* | Same as `curator` with `Admin` pill tooltip | Account dropdown with `Review Workspace` + `Admin` badge | Same as `curator` with `Admin` pill |

**Accessibility note on `AppHeader` dropdown:** Trigger uses `aria-haspopup="menu"`, `aria-expanded`, Escape to close, arrow-key navigation or clean link/button focus order, and returns focus to trigger on close. Keep the existing `Under Development` pill compact or replace/pair it gracefully on narrow mobile viewports (`390px`) so the header never wraps or overflows horizontally.

### 3.4 Curator Review Workspace UI (`/review`)

**Goal:** Enable curators to rigorously audit staged surveillance observations—starting with the **`164`** live 2023 pilot records—verify exact PDF provenance and measure polarity, and (once approved) perform audited status transitions without risking accidental publication or polarity corruption.

**Reuse Strategy:** Composes directly from existing Phase 2 primitives (`PageHeader`, `MetricCard`, `FilterBar`, `DataTable`, `SectionCard`, `EmptyState`, `LoadingState`, `ErrorState`, `Breadcrumbs`).

#### Page Sections

1. **Breadcrumb & `PageHeader`**
   - Breadcrumb: `AMR Sentinel / Curation / Review Workspace`
   - Title: `Curator Review Workspace`
   - Description: `Inspect staged surveillance observations, verify original PDF provenance and measure polarity, and record audit-logged quality decisions before publication.`
   - Badge: `Staging — Unpublished Data` (calm amber/light-green bordered pill).
   - Header right-hand hint (for curators): Role indicator (`Curator` vs `Admin — Publish Enabled`).

2. **KPI Summary Strip (`grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4` using `MetricCard`)**
   - `Pending Review` *(expected `164` once connected to live staging query; `—` when unavailable)*
   - `Verified` *(currently `0` / `—`)*
   - `Flagged / Excluded` *(currently `0` / `—`)*
   - `Published` *(explicitly confirms `0` published from pilot)*
   - Secondary scientific-safety caption beneath strip: *"Quarantined records (18 pilot rows and 9,289 legacy master CSV rows) are excluded from this workspace and cannot be published here."*

3. **Filter Toolbar (extending `FilterBar` + active filter pills)**
   - Search input: Organism, antibiotic, region, or `source_row_ref`
   - `Dataset` select (`icmr-amrsn-annual-report-2023`, etc.)
   - `Source Table` select (`Table 3.7`, `Table 4.1`, `Table 5.1`, `Table 5.2`)
   - `Measure Type` select (`All`, `Susceptible (S)`, `Intermediate (I)`, `Resistant (R)`, `Non-susceptible (NS)`)
   - `Quality Status` select (`pending`, `verified`, `flagged`, `excluded`)
   - Quick toggle chips: `Small n (< 30)` (`31` rows in pilot), `Suppressed % (NULL)` (`26` rows in pilot), `Has quality flag`
   - `Reset filters` button + live match count (`Showing X of Y staged observations`, `role="status"`).

4. **Review Queue Table (`DataTable` inside `overflow-x-auto`)**
   - Columns designed specifically for scientific polarity safety (never displaying S/I values in an ambiguous `"Resistance %"` column):
     1. `Ref` (`source_row_ref`, `font-mono text-xs`, e.g., `T3.7-2023-...`)
     2. `Organism & Stratum` (scientific italic organism name + specimen/subnational stratum subtitle)
     3. `Antibiotic` (standardized name + AWaRe/ATC tag tooltip or subtle mono code if verified)
     4. `Period` (exact year or multi-year range, `.tabular-nums`, e.g., `2017`–`2023` for `Table 3.7`)
     5. `Measure Polarity` (**explicit pill badge** — `Susceptible (S)`, `Intermediate (I)`, `Resistant (R)`, `Non-susceptible (NS)`)
     6. `Reported / Tested` (`.tabular-nums`, right-aligned, e.g., `n / N`; small-`n` `<30` marker icon with accessible label)
     7. `Reported %` (PDF verbatim percentage, `.tabular-nums`, or `—` when suppressed `NULL`)
     8. `Derived %` (computed `n / N`, `.tabular-nums`, plus subtle diff badge when rounding diff exists, e.g., `Δ 0.09 pp`)
     9. `Quality` (`pending` / `verified` / `flagged` / `excluded` badge)
     10. `Eligibility` (`Ineligible` / `Eligible` / `Published` icon badge)
     11. `Action` (`Inspect` button opening the Provenance Inspection Drawer)
   - Pagination bar beneath table (server-side range queries, e.g., `25` or `50` rows/page, keyboard-accessible Previous/Next + page indicator).

5. **Provenance Inspection Drawer (slide-over panel, right side on desktop, full-height sheet on mobile)**
   - Accessible modal dialog (`role="dialog"`, `aria-modal="true"`, Escape to close, focus trap, focus return to originating `Inspect` button).
   - **Section A — Measurement & Polarity Check:**
     - Explicit banner: `"Reported measure type: Intermediate (I) — NOT Resistance (R). Do not convert via 100 − S."` (adapted dynamically to actual `reported_measure_type`).
     - Side-by-side read-only grid: `numerator`, `number_tested`, `reported_percentage`, `derived_percentage`, `abs_diff_pp`, `number_resistant` (verified `NULL` for S/I/NS), `reported_resistance_pct` (verified `NULL` for S/I/NS).
   - **Section B — Exact Source Provenance:**
     - `source_report_name`, `source_table_ref`, `pdf_page`, `printed_page`, `source_row_ref`, `source_footnote` (verbatim), `quality_flags` array, `validation_notes`.
     - Placeholder note for future PDF page deep-link once source hosting rules are defined.
   - **Section C — Workflow Review Actions (Role-Gated):**
     - **Mandatory audit rationale textarea** (`Review note`, required for any status change, recorded in `public.audit_events`).
     - **Curator actions (`curator` or `admin`):**
       - `Mark Verified` (`data_quality_status = 'verified'`)
       - `Flag for Review` (`data_quality_status = 'flagged'`)
       - `Exclude` (`data_quality_status = 'excluded'`, keeps `publication_eligible = false`)
       - `Set Publication Eligible` toggle (enabled only when `data_quality_status === 'verified'`; keeps `is_published = false`)
     - **Admin-only action (`admin` role only; completely hidden for `curator`):**
       - `Publish Observation` (enabled only when `verified` + `publication_eligible = true`). Opens a secondary confirmation modal restating record ID, organism, antibiotic, period, measure polarity, and audit note requirement before executing.
     - **No bulk-publish button** in initial release to force deliberate scientific verification of pilot data.
   - **Section D — Audit History Timeline:**
     - Chronological list of past transitions from `public.audit_events` (actor display name, timestamp, `previous_state → next_state`, rationale note). Empty state: `"No review actions recorded yet."`

6. **Scientific Guardrails Built Into the Workspace**
   - `Measure Polarity` is visually separated and color-coded by text + badge label (never color alone).
   - Missing or suppressed percentages always render `—` (`NULL`), never `0%`.
   - `number_resistant` / `reported_resistance_pct` leaks trigger a prominent inline alert badge if ever detected.
   - Quarantined rows are never mixed into the staging queue.

---

## 4. Proposed Component Inventory

### 4.1 Existing Phase 2 Components Reused (No Duplication)
- `BrandMark` (`src/components/brand/BrandMark.tsx`)
- `AppShell`, `AppSidebar`, `AppHeader`, `MobileNavigation`, `NavIcon` (`src/components/layout/*`)
- `Breadcrumbs`, `PageHeader`, `SectionCard`, `MetricCard`, `EmptyState`, `LoadingState`, `ErrorState`, `FilterBar`, `DataTable` (`src/components/ui/*`)

### 4.2 Proposed New Components & Modules (Planned Only)

| Path | Type | Responsibility |
| --- | --- | --- |
| `src/components/auth/LoginForm.tsx` | Client | Email/password form, password visibility toggle, inline validation, `useActionState` submit state, forgot-password mode toggle |
| `src/components/auth/AuthStatusBanner.tsx` | Server/Client | Accessible `role="alert"` / `role="status"` feedback banner for login, callback, and account actions |
| `src/components/auth/AccountProfileForm.tsx` | Client | Editable `display_name` and `institution` form, read-only verified email, dirty-state save button |
| `src/components/auth/SignOutButton.tsx` | Client | Triggers server sign-out action with pending state and redirect to `/` |
| `src/components/auth/RoleBadge.tsx` | Server | Consistent accessible role pill (`viewer`, `researcher`, `curator`, `admin`) |
| `src/components/auth/UserMenu.tsx` | Client | `AppHeader` compact avatar/menu dropdown (`Account Profile`, `Review Workspace`, `Sign out`) |
| `src/components/review/ReviewFilterToolbar.tsx` | Client | Extends `FilterBar` with dataset, source table, polarity, quality, small-`n`, and suppressed-`%` controls |
| `src/components/review/MeasurePolarityBadge.tsx` | Server | Explicit S/I/R/NS badge preventing polarity misinterpretation (text + icon, never color alone) |
| `src/components/review/ReviewStatusBadge.tsx` | Server | Quality status (`pending`/`verified`/`flagged`/`excluded`) and eligibility pills |
| `src/components/review/ProvenanceDrawer.tsx` | Client | Accessible slide-over dialog displaying full source provenance, polarity check, audit timeline, and role-gated actions |
| `src/components/review/PublishConfirmDialog.tsx` | Client | Admin-only confirmation modal requiring explicit review note before publishing a single observation |
| `src/components/review/AuditTimeline.tsx` | Server | Chronological list of `audit_events` for an observation |
| `src/lib/supabase/client.ts` | Client helper | Browser Supabase client via `@supabase/ssr` using anon/publishable key only |
| `src/lib/supabase/server-auth.ts` | Server helper | Request-scoped server client reading/setting auth cookies + `getCurrentUser()` / `requireRole()` |
| `src/lib/auth/redirects.ts` | Pure utility | Strict `sanitizeNextPath()` helper preventing open redirects |
| `src/proxy.ts` | Next.js 16 Proxy | Optimistic session cookie refresh & coarse redirects for `/account` and `/review` |

*Minimal edit to existing files (when approved):*
- `src/config/navigation.ts` — add optional `visibility` + `Curation` group (`/review`) + icon keys.
- `src/components/layout/NavIcon.tsx` — add `ClipboardCheck`, `User`, `LogIn`, `LogOut` icon cases.
- `src/components/layout/AppShell.tsx`, `AppSidebar.tsx`, `AppHeader.tsx`, `MobileNavigation.tsx` — accept optional server-fetched `userSummary` prop (zero client-side secret exposure, graceful fallback when unauthenticated).

---

## 5. Accessibility & Responsive Layout Plan

### 5.1 Responsive Breakpoints
| Viewport | Target Behavior |
| --- | --- |
| **Desktop (`>= 1024px`, `lg+`)** | Persistent collapsible `AppSidebar` (`264px` ↔ `76px`), sticky `AppHeader` (`h-16`) with breadcrumbs and `UserMenu`, 4-column KPI strip on `/review`, 2:1 profile grid on `/account`, right-hand `ProvenanceDrawer` (`w-[480px]`). |
| **Tablet (`768px–1023px`, `md`)** | `AppSidebar` collapses behind `MobileNavigation` drawer (`280px`). 2-column KPI strip, stacked or 2-column filter grid, `DataTable` scrolls horizontally inside its card wrapper (`overflow-x-auto`). |
| **Mobile (`390px`, `< sm`)** | Standalone centered `/login` card with `px-4` padding and comfortable touch targets (`>= 44px`). Single-column KPI and profile forms. Compact `AppHeader` showing route title + menu trigger + `Sign in` / avatar icon (no wrapping/overflow). `ProvenanceDrawer` becomes full-width mobile sheet (`w-full max-w-full`). |

### 5.2 Accessibility Requirements
- **Forms:** Explicit `<label htmlFor>` paired with every input; `aria-invalid="true"` and `aria-describedby` linking inputs to field-level error text; `autoComplete` attributes on email/password fields.
- **Live feedback:** `role="alert"` on auth/validation/action failures; `role="status"` on save confirmations, filter match counts, and loading states.
- **Dialogs & drawers:** `role="dialog"`, `aria-modal="true"`, accessible `aria-labelledby`, focus moves into dialog on open, Escape closes, focus trap stays inside modal, and focus returns to trigger button on close (`returnFocusRef` pattern already established in `MobileNavigation.tsx`).
- **Keyboard & focus:** All interactive controls preserve the global `:focus-visible` ring (`2px solid #15803D`, `outline-offset: 2px`). Skip link (`Skip to main content`) continues working on all `AppShell` routes.
- **Color independence & contrast:** Measure polarity (`S`/`I`/`R`/`NS`), quality statuses, and roles always use explicit text labels (plus icons where helpful)—never color alone. Maintain WCAG AA contrast (`>= 4.5:1`).
- **Motion:** All drawer slides, dropdowns, and width transitions honor the existing global `prefers-reduced-motion: reduce` rule.
- **Overflow safety:** Keep `overflow-x: hidden` on `html`/`body` and isolate horizontal scrolling strictly inside the `DataTable` container.

---

## 6. Security & Authorization Considerations

1. **No client-side secrets:** `SUPABASE_SERVICE_ROLE_KEY` remains strictly server-side (and is not currently present in `.env.local`). Browser client uses only the public URL and publishable/anon key.
2. **Server-side verification:** Always authenticate via `supabase.auth.getUser()` inside Server Components, Server Actions, and Route Handlers. Treat `src/proxy.ts` as optimistic UX routing only, per Next.js `16.5.3` docs.
3. **Invite-only provisioning:** Disable open public signup in Supabase Auth; provision initial curator/admin accounts manually or via server-verified admin tooling.
4. **Prevent open redirects:** Validate `?next=` strictly to internal relative paths (`/account`, `/review`, etc.); reject absolute URLs, `//host`, or javascript URIs.
5. **Prevent privilege escalation:** Users cannot modify `user_roles` or promote themselves via `/account`. `admin` publish actions are checked both in the Server Action and in PostgreSQL RLS (`has_role('admin')`).
6. **Non-enumerating auth messages:** Login and password-reset responses never reveal whether a given email address exists in `auth.users`.
7. **Full audit trail:** Every state change on `resistance_observations` (`data_quality_status`, `publication_eligible`, `is_published`) must write an append-only row into `public.audit_events` with actor ID, timestamp, before/after JSON, and required review rationale.

---

## 7. Staged Implementation Milestones

| Milestone | Scope | Key Deliverables | Exit Criteria / Verification |
| --- | --- | --- | --- |
| **M1 — Database RBAC Draft & Auth Dependency** | Add `@supabase/ssr`; draft Migration `0006` (`user_profiles`, `user_roles`, `audit_events`, `has_role()`, least-privilege RLS policies) | `package.json`, `supabase/migrations/20261230000006_auth_and_roles.sql`, updated `database.types.ts` | Migration reviewed & manually executed in Supabase; negative RLS checks confirm `anon` sees `0` staging rows |
| **M2 — Auth Infrastructure & Proxy** | Browser/server `@supabase/ssr` helpers, `src/proxy.ts` (Next.js 16), `sanitizeNextPath()`, `getCurrentUser()` / `requireRole()` | `src/lib/supabase/client.ts`, `server-auth.ts`, `src/lib/auth/redirects.ts`, `src/proxy.ts` | Unit tests for `sanitizeNextPath()`; lint/typecheck/build pass |
| **M3 — Login, Callback & Account UI** | Route group layout split (if approved), `/login`, `/auth/callback`, `/account` with invite-only notice and profile update action | `src/app/(auth)/login/page.tsx`, `src/app/auth/callback/route.ts`, `src/app/(shell)/account/page.tsx`, `src/components/auth/*` | Manual login, invalid-password, reset-request, profile-update, and sign-out verification |
| **M4 — Role-Aware Navigation Shell** | Server-supplied `userSummary` into `AppShell`, `AppSidebar`, `AppHeader` (`UserMenu`), `MobileNavigation`; `Curation` nav group gated by role | Updated `src/config/navigation.ts`, `NavIcon.tsx`, `layout/*` | Logged-out, viewer, curator, and admin states verified on desktop (`264px`/`76px`) and mobile (`390px`) |
| **M5 — Read-Only Curator Review Workspace** | `/review` reading the `164` staged pilot rows (server-paginated, filtered) with `ProvenanceDrawer` and read-only polarity/provenance checks | `src/app/(shell)/review/page.tsx`, `src/components/review/*` | Confirms `164` staged rows visible **only** to curator/admin; `anon` & `researcher` blocked; `0` rows altered |
| **M6 — Audited Curation & Publish Actions** | Curator transitions (`verified`/`flagged`/`excluded`/`publication_eligible`), admin-only single-row `Publish` modal, `AuditTimeline` backed by `audit_events` | Server Actions + RLS & audit integration tests + `docs/PHASE_04_AUTH_REPORT.md` | Curator cannot self-promote or publish; admin single-row test writes `audit_events`; zero unintended pilot publication |

---

## 8. Open Decisions for Review Before M1

1. **Standalone `/login` route group:** Confirm Option A (route groups `(shell)` and `(auth)` so `/login` has a focused centered card with no sidebar) vs Option B (render `/login` inside existing `AppShell`).
2. **Role taxonomy:** Confirm the 4 proposed roles (`viewer`, `researcher`, `curator`, `admin`) or simplify to 3 (`researcher`, `curator`, `admin`) if `viewer` adds unnecessary distinction from unauthenticated public reading.
3. **Curator `publication_eligible` permission:** Confirm whether curators can toggle `publication_eligible = true` (leaving `is_published = true` strictly to `admin`), or whether both flags require `admin`.
4. **Password policy & MFA:** Confirm whether standard email/password (invite-only) is sufficient for Phase 4 MVP, with TOTP MFA added during Phase 8 security hardening.
5. **Initial curator/admin provisioning:** Confirm that the first `admin` account will be created manually in the Supabase Dashboard (Auth → Users) and assigned via SQL Editor, avoiding any public bootstrap route.

---

## 9. Validation Status

Because Phase 4.1 is **strictly planning and documentation**, no runtime code, configuration, database schema, or test files were modified:
- `npm run lint`, `npm run typecheck`, `npm run build`: **Not re-run** (unchanged since Phase 04.10 where lint, typecheck, and all `22/22` data validation tests passed).
- Live Supabase checks / writes: **None performed.**
- Interactive browser QA: **Not applicable** (no UI implemented yet; note Chrome DevTools remote debugging remains unavailable in this environment).

---

**Phase 4.1 Status:** **COMPLETE (PLANNING ONLY).** Work is **STOPPED** awaiting your review of this plan and decisions on Section 8 before implementing Milestone 1 (`@supabase/ssr` + Migration `0006` draft).
