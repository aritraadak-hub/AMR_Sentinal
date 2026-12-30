# AMR Sentinel — Phase 4.11 Report: Browser QA Execution

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4.11 — Automated Browser QA Execution *(Playwright Headless Chrome)*  
**Date:** 2026-12-30  
**Repository:** `aritraadak-hub/AMR_Sentinal`  
**Status:** **COMPLETE & VERIFIED — 44 / 44 Browser Checks PASSED, 2 Visual Bugs Fixed, 13 Screenshots Captured**

---

## Executive Summary

Instead of repeating the blocked Chrome DevTools MCP (`DevToolsActivePort` `ENOENT`) approach, installed `playwright-core` into an isolated scratch directory (zero changes to repository `package.json` or `package-lock.json`) and executed automated **headless Google Chrome** (`C:\Program Files\Google\Chrome\Application\chrome.exe`) visual and interactive QA against the running local Next.js server (`http://localhost:3000`).

- **Initial visual screenshot inspection caught 2 real layout bugs** (`VIS-1` and `VIS-2`) — both fixed immediately and re-verified with fresh screenshots.
- **Final automated Playwright suite:** **`44 / 44` checks PASSED (`0` failed, `0` uncaught page errors, `0` failed app requests)**.
- **Static & build verification:** `npm run lint`, `npm run typecheck`, and `npm run build` all **PASSED** (`exit 0`, `14/14` routes compiled).
- **1 minor backlog observation:** 1 console `404` on `favicon.ico` (no `src/app/favicon.ico` or icon file yet).

### Strict Restrictions Honored
- No live authentication implemented.
- No SQL executed, no live Supabase data modified, migrations `0001`–`0005` untouched.
- All **`164`** live 2023 pilot observations remain `pending`, `publication_eligible = false`, and `is_published = false`.
- Repository `package.json` / `package-lock.json` unmodified.

---

## 1. Visual Issues Caught & Fixed During Browser QA

| ID | File | Issue Seen in Initial Screenshots | Fix Applied & Re-Verified |
| --- | --- | --- | --- |
| **VIS-1** | `src/components/layout/AppSidebar.tsx` | At `1280×800`, the `CURATION (PREVIEW)` → `Review Workspace` navigation item was clipped behind the sticky sidebar footer card (`account_1280.png`, `review_1280.png`). | Tightened sidebar vertical rhythm (`py-2.5`, `space-y-3`, `space-y-0.5`, `py-1.5 text-[13px]`, compact footer card `p-2`). Re-verified visually: all 10 nav items + `CURATION (PREVIEW)` + mock account card now fit cleanly with whitespace above the footer at `1280×800`. |
| **VIS-2** | `src/components/review/ReviewWorkspace.tsx` | On `/review` at `1280×800`, the search input placeholder `"Ref, organism, agent, stratum..."` clipped as `"Ref, organism, agent, stratu"`. | Shortened placeholder to `"Ref, organism, agent..."`. Re-verified cleanly in updated `review_1280.png` and `review_768.png`. |

*Minor dev-only visual note:* The circular dark `N` badge appearing in the bottom-left of screenshots is Next.js `next dev`'s built-in development indicator overlay and is not rendered in production builds (`next start`).

*Minor backlog note:* Browser console logged 1 `404` for `/favicon.ico` at `390×844` because the project does not yet define `src/app/icon.svg` or `src/app/favicon.ico`.

---

## 2. Actual Automated Test Results (`44 / 44` PASS)

### A. Responsive Overflow & Chrome (`390×844`, `768×1024`, `1280×800`)
| Route / Check | 390px | 768px | 1280px |
| --- | :---: | :---: | :---: |
| `/login` no horizontal overflow | **PASS** (`390/390`) | **PASS** (`768/768`) | **PASS** (`1280/1280`) |
| `/login` standalone chrome (no sidebar/header) | **PASS** | **PASS** | **PASS** |
| `/login` footer pipe `\|` responsive visibility | **PASS** (`none`) | **PASS** (`block`) | **PASS** (`block`) |
| `/account` no horizontal overflow | **PASS** (`390/390`) | **PASS** (`768/768`) | **PASS** (`1280/1280`) |
| `/review` no horizontal overflow (table scrolls internally) | **PASS** (`390/390`) | **PASS** (`768/768`) | **PASS** (`1280/1280`) |

### B. Mobile Navigation & Desktop Sidebar
| Check | Result | Details |
| --- | :---: | --- |
| Mobile nav drawer opens (`390px`, `768px`) | **PASS** | `#mobile-navigation-drawer` visible |
| Mobile nav `Shift+Tab` focus trap (`390px`, `768px`) | **PASS** | Active element remains inside drawer |
| Mobile nav `Escape` + focus return (`390px`, `768px`) | **PASS** | Closed & focus returned to menu button |
| Desktop sidebar collapse (`1280px`) | **PASS** | `264px` ↔ `76px` verified |

### C. `/login` Interactive Validation
| Check | Result |
| --- | :---: |
| Invalid email triggers `role="alert"` + `aria-invalid="true"` | **PASS** |
| Typing in email clears stale alert | **PASS** |
| Short password displays `#login-password-error` | **PASS** |
| Show/hide password toggle swaps input `type` to `text` | **PASS** |
| Valid submit displays preview notice and stays on `/login` | **PASS** |
| `Forgot password?` / `Back to sign in` mode switch | **PASS** |

### D. `/account` & Header `UserMenu`
| Check | Result |
| --- | :---: |
| Email input is `readonly` | **PASS** |
| D8 role-taxonomy note visible (`decision D8`) | **PASS** |
| 1-char display name triggers `aria-invalid="true"` + inline error | **PASS** |
| Dirty `Institution` save shows preview banner; `Sign out` disabled | **PASS** |
| `UserMenu` arrow/`Home`/`End`/`Escape` nav (skips disabled `Sign out`) | **PASS** (`Account Profile` → `Review Workspace` → `Login Page Preview`) |

### E. `/review` & `ProvenanceDrawer`
| Check | Result | Details |
| --- | :---: | --- |
| 4 KPI cards render `—` (`unavailable`) | **PASS** | `count = 4` |
| Filters (`small-n`, `suppressed`, `polarity`, `status`, `search`, `reset`) | **PASS** | Each filter returned `1 of 5`, reset returned `5 of 5` |
| `Preview empty state` toggle | **PASS** | Renders `No staged observations loaded` |
| `ProvenanceDrawer` opens (`390px`, `1280px`) | **PASS** | `role="dialog"` visible |
| `ProvenanceDrawer` focus trap (`390px`, `1280px`) | **PASS** | Active element stays trapped |
| `AuditTimeline` empty state (`390px`, `1280px`) | **PASS** | `No audit events recorded yet` visible |
| `ProvenanceDrawer` `Escape` + focus return (`390px`, `1280px`) | **PASS** | Closed & returned focus to `Inspect` button |

### F. Runtime Errors Summary
- **Checks:** `44` total · **`44` passed** · **`0` failed**
- **Uncaught page errors:** **`0`**
- **Failed app HTTP requests (`>=400`, excluding favicon):** **`0`**
- **Console errors:** `1` (`404 Not Found` for `/favicon.ico`)

---

## 3. Captured Screenshots (`docs/qa-screenshots/phase_4_11/`)

| Route / State | 390px (Mobile) | 768px (Tablet) | 1280px (Desktop) |
| --- | --- | --- | --- |
| `/login` | `login_390.png` | `login_768.png` | `login_1280.png` |
| `/account` | `account_390.png` | `account_768.png` | `account_1280.png` |
| `/review` | `review_390.png` | `review_768.png` | `review_1280.png` |
| `ProvenanceDrawer` | `review_drawer_390.png` | — | `review_drawer_1280.png` |
| Mobile nav drawer | `mobile_nav_390.png` | — | — |
| Collapsed sidebar (`76px`) | — | — | `sidebar_collapsed_1280.png` |

---

## 4. Build & Static Validation Results (Post-Fix)

| Check | Command | Exit Code | Result |
| --- | --- | ---: | --- |
| ESLint | `npm run lint` | `0` | **PASS** (0 errors, 0 warnings) |
| TypeScript | `npm run typecheck` | `0` | **PASS** (`next typegen && tsc --noEmit`) |
| Production Build | `npm run build` | `0` | **PASS** (`14/14` routes compiled via Turbopack) |

---

## 5. Manual Follow-Up (Optional)

All core automated browser tests passed. The only optional manual follow-ups are adding a brand `src/app/icon.svg` to eliminate the `favicon.ico` `404` console log and visually spot-checking the final production build (`npm run build && npm run start`).

**Phase 4.11 Status:** **COMPLETE & VERIFIED (`44/44` Playwright Chrome Checks Passed).** Ready to begin **M1 — drafting Migration `0006` and verification SQL** upon approval.
