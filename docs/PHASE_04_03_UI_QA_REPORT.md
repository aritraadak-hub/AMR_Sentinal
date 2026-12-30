# AMR Sentinel — Phase 4.3 Report: Authentication & Curation UI Visual QA

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4.3 — Authentication & Curation UI Visual QA *(Presentation-Only Audit & Fixes)*  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **CODE-LEVEL QA & FIXES COMPLETE — Live Browser Inspection Unavailable (Manual Checklist Provided)**

---

## Executive Summary

Performed a thorough source-level accessibility, keyboard navigation, responsive layout, design-token, and mock-data separation audit across `/login`, `/account`, `/review`, `UserMenu`, `ProvenanceDrawer`, `AuditTimeline`, and `MobileNavigation`.

- **Attempted live browser QA** against the already-running local Next.js dev server (`http://localhost:3000`, PID `10276`). **Blocked by environment tooling** (Chrome DevTools MCP `DevToolsActivePort` `ENOENT` error — documented honestly below).
- **Applied 7 presentation-only fixes** addressing modal keyboard focus traps, WAI-ARIA `role="menu"` arrow-key navigation, form `aria-invalid` / `aria-describedby` wiring, stale error clearing, mobile provenance drawer text wrapping, table column readability, and minor `UI_DESIGN_SYSTEM.md` width drift.
- **Re-verified** `npm run lint`, `npm run typecheck`, and `npm run build` — all exited `0` with zero errors or warnings.

### Safety Boundaries Honored
- No live authentication, session cookies, or role permissions implemented.
- No database mutations, no new SQL migrations, no live Supabase writes.
- All **`164`** live 2023 pilot observations remain staged, pending, ineligible, and unpublished.
- No historical phase reports overwritten (`PHASE_04_02_REPORT.md` and `PHASE_04_03_REPORT.md` preserved intact).
- All design tokens (`#F5FAF6`, `#FFFFFF`, `#15803D`, `#14532D`, `#16A34A`, `#DCFCE7`, `#17352A`, `#D9E7DD`) preserved unchanged.

---

## 1. Automated Browser QA Limitation

Interactive browser testing was attempted against `http://localhost:3000` for `/login`, `/account`, and `/review`, but stopped immediately without retrying when Chrome DevTools MCP failed to connect:

```text
Could not connect to Chrome. Check if Chrome is running and remote debugging is enabled
by going to chrome://inspect/#remote-debugging.
Cause: Could not find DevToolsActivePort for chrome at
C:\Users\Win10\AppData\Local\Google\Chrome\User Data\DevToolsActivePort
Cause: ENOENT: no such file or directory
```

**Routes not visually rendered in an automated browser:** `/login`, `/account`, `/review`.  
**Workaround:** Completed full static/code-level QA audit of layout rules, breakpoints, ARIA semantics, keyboard event handlers, focus management, overflow constraints, and mock-data labelling. A step-by-step **Manual Visual QA Checklist** is provided in Section 5 for local verification.

---

## 2. Presentation-Only Issues Found & Fixed

| ID | File | Issue Found | Fix Applied |
| --- | --- | --- | --- |
| **QA-1** | `src/components/auth/AccountProfileForm.tsx` | Invalid display name (`< 2` chars) showed a top `role="alert"` banner, but `#account-display-name` lacked `aria-invalid`, `aria-describedby`, error border styling, inline error text, and auto-clear on edit. | Added `displayNameInvalid` state wired to `aria-invalid="true"`, `aria-describedby="account-display-name-error"`, `border-rose-400`, inline error `<p>`, and clean clear on input change. |
| **QA-2** | `src/components/review/ProvenanceDrawer.tsx` | Modal dialog (`role="dialog"`, `aria-modal="true"`) moved initial focus, closed on `Escape`, and returned focus, but allowed `Tab`/`Shift+Tab` to escape behind the backdrop. Long strings (`datasetSlug`, `sourceReportName`, `sourceTableRef`, `stratumLabel`) lacked explicit `min-w-0` / `break-all` / `break-words` wrapping safeguards on `390px` viewports. | Added `panelRef` keyboard focus trap cycling `Tab`/`Shift+Tab` inside enabled focusable elements, `preventDefault()` on `Escape`, and `shrink-0` / `min-w-0 break-all` / `break-words` on provenance `<dl>` values. |
| **QA-3** | `src/components/auth/UserMenu.tsx` | Header dropdown declared `aria-haspopup="menu"`, `role="menu"`, and `role="menuitem"`, but did not focus the first enabled item on open or handle `ArrowDown`, `ArrowUp`, `Home`, and `End` keys. | Added `menuRef`, initial focus on first non-disabled `[role="menuitem"]`, full `ArrowDown`/`ArrowUp`/`Home`/`End` cycling (skipping disabled `Sign out`), and `preventDefault()` on `Escape`. |
| **QA-4** | `src/components/layout/MobileNavigation.tsx` | Mobile slide-over drawer (`role="dialog"`, `aria-modal="true"`) lacked a `Tab`/`Shift+Tab` focus trap, allowing keyboard focus to leave the drawer on tablet/mobile. | Added `panelRef` keyboard focus trap matching `ProvenanceDrawer` and `preventDefault()` on `Escape`. |
| **QA-5** | `src/components/auth/LoginForm.tsx` | Editing email or password cleared the field-level `emailInvalid`/`passwordInvalid` flags while leaving the stale top `role="alert"` message visible until resubmit. | Cleared `errorMessage` when the user edits the corresponding invalid field. |
| **QA-6** | `src/components/review/ReviewWorkspace.tsx` | `Organism & Stratum` table cell had no minimum width inside horizontal-scrolling table, risking cramped stacked text; inline `n<30` badge lacked explicit `whitespace-nowrap`. | Added `min-w-[210px]` on `Organism & Stratum` cell and `whitespace-nowrap` on the `n<30` denominator warning pill. |
| **QA-7** | `docs/UI_DESIGN_SYSTEM.md` | Documented `AppSidebar` width as `260px` / `72px`, drifting from implemented `w-[264px]` / `w-[76px]` in `src/components/layout/AppSidebar.tsx`. | Updated `docs/UI_DESIGN_SYSTEM.md` to `264px` / `76px` to match code. |

---

## 3. Code-Level Audit Summary Across Routes & Components

- **Mock Data vs. Real Scientific Observations:**
  - `src/lib/mock/auth-preview.ts` uses exclusively synthetic identifiers (`MOCK-T-A-001`–`MOCK-T-D-005`, `Example Organism Alpha`–`Epsilon`, `curator.preview@example.org`). Zero real ICMR-AMRSN measurements are mixed in.
  - Every new page renders prominent disclaimers:
    - `/login`: `Presentation preview only. Do not enter real passwords.`
    - `/account`: `Mock Profile Preview` badge + disclaimer + `MOCK` tag in sidebar/header/drawer.
    - `/review`: `Mock Preview — Unpublished` badge + `Live Staging Summary (Not Connected)` KPI strip showing `—` + synthetic queue notice + explicit reminder that the `164` real pilot rows stay unpublished in Supabase.
- **Polarity & Provenance Safety:**
  - `MeasurePolarityBadge` always renders explicit text + icon (`Susceptible (S)`, `Intermediate (I)`, `Resistant (R)`, `Non-susceptible (NS)`).
  - Suppressed percentages (`null`) render `—`, never `0%`.
  - `ProvenanceDrawer` isolates `numberResistant`/`reportedResistancePct`, displays `NULL / NULL` for non-resistant rows, displays verbatim footnote & `qualityFlags`, disables all write buttons, and renders `AuditTimeline` empty state.
- **Responsive Overflow Protection:**
  - Global `overflow-x: hidden` on `html`/`body` (`globals.css`), `overflow-x-clip` on `AppShell` wrapper, `min-w-0` / `truncate` on header titles, `overflow-x-auto` isolated strictly to `DataTable`, and `hidden sm:inline-flex` on the header `Under Development` pill to prevent narrow `390px` header crowding.
- **Design Tokens:** All surfaces, borders, headings, accents, and `:focus-visible` outlines strictly reuse the Phase 2 tokens in `src/app/globals.css`.

---

## 4. Validation Results

| Check | Command | Exit Code | Result |
| --- | --- | ---: | --- |
| ESLint | `npm run lint` | `0` | **PASS** (0 errors, 0 warnings) |
| TypeScript | `npm run typecheck` | `0` | **PASS** (`next typegen && tsc --noEmit`) |
| Production Build | `npm run build` | `0` | **PASS** (14/14 routes compiled & generated via Turbopack) |

*Routes compiled cleanly:* `/`, `/_not-found`, `/about`, `/account`, `/api/health/database`, `/dashboard`, `/datasets`, `/explorer`, `/login`, `/map`, `/methodology`, `/research`, `/review`, `/trends`.

---

## 5. Manual Visual QA Checklist (Run at `http://localhost:3000`)

Since automated Chrome inspection could not connect in this environment, please check these items manually in your browser at **Desktop (`1280px+`)**, **Tablet (`768px`)**, and **Mobile (`390px`)**:

### A. `/login`
- [ ] Renders standalone centered card (no sidebar, no top workspace header).
- [ ] No horizontal scrollbar at `390px`, `768px`, `1280px`.
- [ ] `Show password` / `Hide password` button toggles input type and focus ring is clearly visible.
- [ ] Submitting empty/invalid email displays both alert banner and inline field error; typing a character clears the error cleanly.
- [ ] Submitting valid email + short password (`< 8` chars) shows password validation error; valid email + `8+` chars shows the preview-only status banner (no navigation/auth).
- [ ] `Forgot password?` switches to reset mode; `Back to sign in` returns cleanly.

### B. `/account`
- [ ] Header shows `Account Profile`, breadcrumb `AMR Sentinel / Account / Profile`, and `UserMenu` on desktop/mobile without wrapping at `390px`.
- [ ] Email input is read-only with `Verified (mock)` badge.
- [ ] Clearing `Display name` to 1 char and submitting triggers `aria-invalid`, red border, inline message, and top alert; editing clears error.
- [ ] Editing `Institution` enables `Save changes (preview)`; clicking displays preview status banner (no DB write).
- [ ] All 4 `RoleBadge` pills (`Viewer`, `Researcher`, `Curator`, `Admin`) render cleanly with readable contrast.

### C. `/review`
- [ ] KPI strip displays 4 `—` cards (`Pending Review`, `Verified`, `Flagged / Excluded`, `Published`) — no fabricated live numbers.
- [ ] Mock disclaimer banner is legible; `Preview empty state` toggles cleanly to the empty table row and back.
- [ ] Search, `Source Table`, `Measure Polarity`, `Quality Status`, `Small n (< 30)`, `Suppressed % (NULL)`, and `Reset` filters update the row count accurately.
- [ ] Table scrolls horizontally inside its card at `390px` and `768px` without causing page-level horizontal overflow.
- [ ] Polarity badges (`S`, `I`, `R`, `NS`), `n<30` chip, and suppressed `—` percentage align cleanly.
- [ ] Clicking `Inspect` opens `ProvenanceDrawer`; `Tab` / `Shift+Tab` stays trapped inside drawer; `Escape` closes and returns focus to the originating `Inspect` button.
- [ ] Inside drawer: polarity warning banner, `NULL / NULL` resistance isolation, provenance wrapping on `390px`, disabled workflow buttons, and `AuditTimeline` empty state (`No audit events recorded yet`) all render cleanly.

### D. Navigation & Keyboard
- [ ] Desktop sidebar collapses (`264px` ↔ `76px`); mock account card shrinks to avatar circle with tooltip.
- [ ] Clicking header `UserMenu` focuses first menu item; `ArrowDown`, `ArrowUp`, `Home`, `End`, and `Escape` work smoothly and skip the disabled `Sign out` button.
- [ ] At `390px` / `768px`, hamburger menu opens `MobileNavigation`; `Tab` stays trapped inside drawer; `Escape` closes and returns focus to hamburger button.

---

**Phase 4.3 (UI Visual QA) Status:** **COMPLETE (Code-Level QA & 7 Fixes Applied; Browser QA Pending Manual Check).** Ready for review before starting **Phase 4.4 — Live Auth Infrastructure & Migration `0006` Draft**.
