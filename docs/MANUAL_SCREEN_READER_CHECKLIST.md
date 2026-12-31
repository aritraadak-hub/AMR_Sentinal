# AMR Sentinel — Manual Screen-Reader Checklist (NVDA / VoiceOver)

**Status:** **PENDING MANUAL HUMAN EXECUTION** (`HD-4` — deferred to Phase 8 pre-launch)  
**Date Prepared:** 2026-12-31  
**Automated Pre-Check:** `src/lib/a11y/a11y-static.test.mjs` (`7/7` pass) + Playwright DOM/contrast/heading audit (`0` issues across all `12` routes after fixing heading skips on `/datasets` and `/research`).

> [!IMPORTANT]
> Automated audits **cannot** confirm real screen-reader announcement clarity or natural reading order. Every checkbox below remains **`[ ] Pending`** until a human tests with **NVDA (Windows + Chrome/Firefox)** or **VoiceOver (macOS Safari / iOS Safari)**.

---

## Checklist (All Items Pending Human Testing)

### 1. Global Navigation & Shell
- [ ] **Skip link:** Pressing `Tab` on load announces *"Skip to main content"*; pressing `Enter` moves focus to `<main>` (NVDA / VoiceOver).
- [ ] **Landmarks & heading tree:** Landmarks list exposes `navigation`, `banner`, and `main`; heading outline moves sequentially `h1 → h2 → h3` on every route (especially `/datasets` and `/research`).
- [ ] **Active route:** Current sidebar/drawer item announces *"current page"* (`aria-current="page"`).
- [ ] **Sidebar collapse (Desktop):** Collapse/Expand button announces state change accurately.
- [ ] **Mobile drawer (`390px`):** Menu opens as dialog, focus stays inside drawer, `Escape` closes it and returns focus to the trigger button.

### 2. Surveillance Views (`/dashboard`, `/map`, `/explorer`, `/trends`)
- [ ] **Measurement mode radiogroup:** Switching `R`, `S`, `I`, and `NS` announces role *"radio"*, label, checked state, and count.
- [ ] **Filter updates & live regions:** Result count updates (`role="status"`) announce cleanly without overwhelming chatter.
- [ ] **Trend chart points:** Tabbing onto SVG circles announces organism/drug, year, `%`, `n/N ASTs`, and `n < 30` warning when applicable; companion `sr-only` data table reads cleanly in table navigation mode.
- [ ] **Explorer sorting:** Sort buttons inside `<th>` announce *"ascending"* / *"descending"* (`aria-sort`).
- [ ] **Missing/zero values:** Em dash (`—`) cells read clearly as unavailable/missing rather than zero.

### 3. Exports, Libraries & Auth Previews (`/datasets`, `/research`, `/review`, `/account`, `/login`)
- [ ] **Export & Citation panel:** `Export CSV` / `Export JSON` announce disabled state in empty `NS` mode; `Cite Export` / `Cite Template` tabs announce selected tab and *"Copied"* live confirmation.
- [ ] **Provenance drawer (`/review`):** Opens as modal dialog, traps focus, closes on `Escape`, and returns focus to the `Inspect` button.
- [ ] **Forms (`/login`, `/account`):** Validation errors (12-char password rule, blank display name) announce immediately via `role="alert"` / `aria-invalid` / `aria-describedby`.
- [ ] **Reduced motion:** With OS *Reduce Motion* enabled, drawer/transition animations are suppressed.

---

## Sign-Off Record (Pending)
| Tool & Browser | Tester | Date | Result | Notes |
| --- | --- | --- | :---: | --- |
| NVDA + Chrome/Firefox (Windows) | *(Pending)* | *(Pending)* | `[ ] Pending` | — |
| VoiceOver + Safari (macOS / iOS) | *(Pending)* | *(Pending)* | `[ ] Pending` | — |
