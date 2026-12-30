# AMR Sentinel — Phase 4.9: Manual UI QA Checklist

**Project:** AMR Sentinel — Antimicrobial Resistance Surveillance and Intelligence Platform  
**Phase:** Phase 4.9 — Manual UI QA Preparation  
**Date:** 2026-12-30  
**Target URL:** `http://localhost:3000` *(local `npm run dev` server)*  
**Status:** **READY FOR MANUAL EXECUTION — No Automated Browser Tests Claimed**

---

## Status Summary (Tested vs. Untested)

| Layer | Status | Evidence |
| --- | :---: | --- |
| ESLint (`npm run lint`) | **TESTED — PASS** | Exit `0` (0 errors, 0 warnings) in Phase 4.8 (`d82bc90`) |
| TypeScript (`npm run typecheck`) | **TESTED — PASS** | Exit `0` (`next typegen && tsc --noEmit`) in Phase 4.8 |
| Production build (`npm run build`) | **TESTED — PASS** | Exit `0` (`14/14` routes compiled) in Phase 4.8 |
| Code-level a11y / focus / token audit | **TESTED — COMPLETE** | 9 presentation-only fixes applied across Phases 4.3 & 4.8 |
| **Live browser rendering & interaction** | **UNTESTED** | Automated Chrome DevTools unavailable (`DevToolsActivePort` `ENOENT`) |

> **Honesty note:** Every checkbox in Sections 1–5 below is **UNTESTED** until manually executed in a real browser. Do not mark items passed unless actually verified.

---

## Quick Setup

1. Ensure the local server is running (`npm run dev`, or reuse existing `http://localhost:3000`).
2. Open Chrome/Edge/Firefox DevTools → **Device Toolbar** and test at exact widths:
   - **Mobile:** `390 × 844`
   - **Tablet:** `768 × 1024`
   - **Desktop:** `1280 × 800`
3. Confirm **zero** unexpected Console errors or failed network requests on each route.

---

## 1. `/login` — Sign-In Preview

| Check | 390px Expected | 768px Expected | 1280px Expected | Status |
| --- | --- | --- | --- | :---: |
| Layout & chrome | Centered single card, no sidebar/header, no horizontal scroll | Centered card (`max-w-[432px]`), generous side canvas | Centered card vertically balanced above footer | `[ ] Untested` |
| Return links | Wrap cleanly with **no stray `\|` pipe** (`hidden sm:inline`) | Single row with `\|` separator | Single row with `\|` separator | `[ ] Untested` |
| Preview disclaimer | Visible inside card (`Do not enter real passwords`) | Same | Same | `[ ] Untested` |
| Validation & clear-on-edit | Empty/invalid email shows alert + inline error; typing clears both | Same | Same | `[ ] Untested` |
| Password toggle & reset | Show/hide swaps input type; `Forgot password?` / `Back to sign in` toggles cleanly; valid submit shows preview notice only (no redirect) | Same | Same | `[ ] Untested` |

---

## 2. `/account` — Account Profile Preview

| Check | 390px Expected | 768px Expected | 1280px Expected | Status |
| --- | --- | --- | --- | :---: |
| Header & breadcrumbs | Hamburger + `Account Profile` + compact `UserMenu` fit on one line without overflow | Breadcrumbs + `Under Development` pill + `UserMenu` visible | Full header + expanded sidebar active | `[ ] Untested` |
| Profile form grid | Single column; `Email` read-only with `Verified (mock)` badge | Single column stacked above Access card | 2:1 grid (`Profile Details` left, `Access & Assigned Roles` right) | `[ ] Untested` |
| Display name validation | 1-char submit sets red border, `aria-invalid`, inline message & top alert; editing clears error | Same | Same | `[ ] Untested` |
| Dirty save & sign out | Editing `Institution` enables `Save changes (preview)`; clicking shows preview status banner; `Sign out` stays disabled | Same | Same | `[ ] Untested` |
| Role taxonomy & session card | 1-column role cards + D8 note (`mock viewer` removed on live auth); mock UUID wraps via `break-all` | 2-column role cards; 3-column session `<dl>` | 4-column role cards; 3-column session `<dl>` | `[ ] Untested` |

---

## 3. `/review` — Curator Review Workspace Preview

| Check | 390px Expected | 768px Expected | 1280px Expected | Status |
| --- | --- | --- | --- | :---: |
| Disclaimer & KPI strip | Mock-data banner + toggle button stack cleanly; 4 KPI cards (`—`, never `0`) in 1 column | 2×2 KPI grid | 4-column KPI strip | `[ ] Untested` |
| Filters & empty toggle | 1-column filters; chips wrap cleanly; `Preview empty state` toggles table empty row and back | 2-column filter grid | 4-column filter grid | `[ ] Untested` |
| Table overflow & badges | Table scrolls **horizontally inside card only** (no page-level scroll); `n<30` stays single line; suppressed `%` shows `—` | Same internal horizontal scroll | Fits cleanly or gentle card scroll; `Organism & Stratum` `min-w-[210px]` readable | `[ ] Untested` |
| Filter accuracy | Search, `Source Table`, `Measure Polarity`, `Quality Status`, `Small n (< 30)`, `Suppressed % (NULL)`, and `Reset` update row count accurately | Same | Same | `[ ] Untested` |
| `ProvenanceDrawer` | Full-width sheet; provenance `<dl>` wraps long values with no overflow; disabled action buttons; `AuditTimeline` shows empty state | Right slide-over (`max-w-[520px]`) | Right slide-over (`max-w-[520px]`) | `[ ] Untested` |
| Drawer keyboard trap | `Tab`/`Shift+Tab` stays inside drawer; `Escape` closes and returns focus to clicked `Inspect` button | Same | Same | `[ ] Untested` |

---

## 4. Mobile Navigation (`< 1024px`)

| Check | 390px Expected | 768px Expected | 1280px Expected | Status |
| --- | --- | --- | --- | :---: |
| Trigger visibility | Hamburger button visible in header; desktop sidebar hidden | Same | Hamburger hidden; desktop sidebar visible | `[ ] Untested` |
| Drawer & footer | Opens `280px` (`max-w-[85vw]`) drawer with nav groups + mock user card (`Account`, `Sign In` buttons); body scroll locked | Opens `280px` drawer cleanly | N/A | `[ ] Untested` |
| Focus trap & dismissal | `Tab`/`Shift+Tab` trapped inside drawer; `Escape`, backdrop click, or `X` closes and returns focus to hamburger trigger | Same | N/A | `[ ] Untested` |

---

## 5. Desktop Sidebar & Header `UserMenu`

| Check | 390px Expected | 768px Expected | 1280px Expected | Status |
| --- | --- | --- | --- | :---: |
| Sidebar expanded / collapsed | Hidden (`lg:flex`) | Hidden (`lg:flex`) | `264px` expanded (labels + mock user card + `Login Page Preview`); collapses to `76px` (icons + tooltips + circular `PC` avatar link) | `[ ] Untested` |
| Active state | Active route highlighted in `MobileNavigation` | Active route highlighted in `MobileNavigation` | Active route (`Curation (Preview)` → `Review Workspace`) highlighted with light-green pill | `[ ] Untested` |
| Header `UserMenu` keyboard | Clicking avatar opens menu inside viewport (right-aligned, no clipping); `ArrowDown`/`ArrowUp`/`Home`/`End` skip disabled `Sign out`; `Escape` closes & returns focus | Same | Same (`Account Preview` label visible beside avatar) | `[ ] Untested` |

---

## Findings Log *(Fill In During Manual Testing)*

| Viewport | Route / Component | Issue Description | Severity |
| --- | --- | --- | --- |
| — | — | *(No manual browser issues recorded yet — testing pending)* | — |

---

## Restrictions Confirmed
- No SQL executed, no live Supabase data modified, all **`164`** pilot observations remain unpublished, no live authentication implemented.

**Phase 4.9 Status:** **CHECKLIST READY (Manual Execution Pending).** Stopped after committing and pushing to GitHub.
