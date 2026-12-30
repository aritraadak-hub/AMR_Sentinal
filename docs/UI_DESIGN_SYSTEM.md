# AMR Sentinel — UI Design System

**Version:** 0.2.0 (Phase 2 — UI/UX & Application Shell)  
**Theme:** Light, clean, publication-oriented scientific interface (green and white palette).

---

## 1. Visual Philosophy

AMR Sentinel prioritizes scientific legibility, restraint, and accessibility:

- **Light-mode first and only (current version):** Calm pale-green canvas (`#F5FAF6`) paired with crisp white cards (`#FFFFFF`).
- **Low visual noise:** Subtle borders (`#D9E7DD`), restrained elevation shadows (`rgba(20, 83, 45, 0.04)`), and moderate border radii (`rounded-lg`, `rounded-xl`).
- **No decorative clutter:** No glassmorphism, no flashy animations, no overwhelming dark-green backgrounds, and no fabricated statistics or placeholder charts.
- **Data honesty:** Unavailable metrics always display an em dash (`—`), never `0`.

---

## 2. Color Tokens

Defined in `src/app/globals.css` (both `:root` custom properties and Tailwind CSS v4 `@theme inline` tokens) and mirrored in `src/config/site.ts`.

| Token Name | Hex | CSS Variable | Tailwind Token | Usage |
| --- | --- | --- | --- | --- |
| Background | `#F5FAF6` | `--amr-background` | `bg-background` | Main viewport canvas, subtle table headers, empty-state backdrop |
| Surface (White) | `#FFFFFF` | `--amr-white` | `bg-surface` | Cards, sidebar, header, drawers, inputs |
| Primary | `#15803D` | `--amr-primary` | `text-primary`, `bg-primary` | Primary actions, active accents, focus indicators, icons |
| Forest Green | `#14532D` | `--amr-forest` | `text-forest`, `bg-forest` | Headings (`h1`–`h3`), KPI values, active navigation text |
| Emerald | `#16A34A` | `--amr-emerald` | `bg-emerald`, `text-emerald` | Status indicator dots, brand mark sentinel core |
| Light Green | `#DCFCE7` | `--amr-light-green` | `bg-light-green` | Active navigation pill, subtle status badges, text selection |
| Text | `#17352A` | `--amr-text` | `text-foreground` | Primary body copy and UI labels |
| Border | `#D9E7DD` | `--amr-border` | `border-border` | Card borders, sidebar/header dividers, table rules |

---

## 3. Typography

- **Primary Sans (`--font-sans`):** `Inter` (loaded via `next/font/google`, `display: "swap"`).
- **Monospace (`--font-mono`):** `JetBrains Mono` (loaded via `next/font/google`, `display: "swap"`) for identifiers, tokens, and future structured codes.
- **Numerical alignment:** `.tabular-nums` (`font-variant-numeric: tabular-nums`) is applied to KPI values and numerical UI displays.

### Heading Hierarchy

| Element | Classes | Purpose |
| --- | --- | --- |
| `h1` (Page title) | `text-2xl sm:text-3xl font-semibold tracking-tight text-forest` | One primary title per route |
| `h2` (Section title) | `text-base sm:text-lg font-semibold tracking-tight text-forest` | `SectionCard` and major content sections |
| `h3` (Sub-section / Empty state) | `text-sm sm:text-base font-semibold tracking-tight text-forest` | Sub-cards, empty states, feature titles |
| Eyebrow / Group label | `text-xs font-semibold uppercase tracking-[0.08em]` | Navigation groups, page eyebrows, table headers |
| Body copy | `text-sm sm:text-base leading-relaxed text-foreground/80` | Descriptions and explanatory prose |

---

## 4. Layout & Navigation Shell

- **Desktop (`lg` and above):**
  - Fixed-height sticky left sidebar (`AppSidebar`), default width `260px`, collapsible to `72px`.
  - Sticky top header (`AppHeader`, `h-16`) showing the current route title, semantic `Breadcrumbs`, and a restrained `Under Development` badge.
  - Main content container: centered `max-w-7xl` with responsive padding (`px-4 py-6 sm:px-6 lg:px-8 lg:py-8`).
- **Tablet & Mobile (below `lg`):**
  - Sidebar hides behind an accessible menu button in `AppHeader`.
  - `MobileNavigation` opens a modal slide-over drawer (`role="dialog"`, `aria-modal="true"`) supporting Escape key dismissal, backdrop click, close button, and body scroll lock.
- **Skip Link:** Keyboard users can jump directly to `#main-content`.

### Route Groups

| Group | Route Label | Path |
| --- | --- | --- |
| Overview | Overview | `/` |
| Surveillance | Global Dashboard | `/dashboard` |
| Surveillance | Resistance Map | `/map` |
| Surveillance | Resistance Explorer | `/explorer` |
| Surveillance | Trend Analysis | `/trends` |
| Research | Dataset Library | `/datasets` |
| Research | Research Library | `/research` |
| Information | Methodology | `/methodology` |
| Information | About | `/about` |

Source of truth: `src/config/navigation.ts`.

---

## 5. Brand Identity

- **Component:** `src/components/brand/BrandMark.tsx`
- **Wordmark:** `AMR Sentinel`
- **Subtitle:** `AMR Research Platform`
- **Concept:** Minimal geometric shield silhouette (`#14532D` outline, `#DCFCE7` inner field) combined with a surveillance reticle ring (`#15803D`) and central sentinel node (`#16A34A`). Lightweight inline SVG with no gradients or external image requests.

---

## 6. Reusable Component Inventory

| Component | Path | Type | Purpose |
| --- | --- | --- | --- |
| `BrandMark` | `src/components/brand/BrandMark.tsx` | Server | Minimal scientific SVG mark |
| `AppShell` | `src/components/layout/AppShell.tsx` | Client | Coordinates sidebar collapse, mobile drawer, header, and main container |
| `AppSidebar` | `src/components/layout/AppSidebar.tsx` | Client | Collapsible desktop sidebar with grouped navigation & active states |
| `AppHeader` | `src/components/layout/AppHeader.tsx` | Client | Sticky header with mobile trigger, route title, breadcrumbs, status pill |
| `MobileNavigation` | `src/components/layout/MobileNavigation.tsx` | Client | Accessible slide-over drawer for mobile/tablet viewports |
| `Breadcrumbs` | `src/components/ui/Breadcrumbs.tsx` | Server | Semantic `nav[aria-label="Breadcrumb"]` trail |
| `PageHeader` | `src/components/ui/PageHeader.tsx` | Server | Scientific page heading, description, eyebrow, badge, and actions |
| `SectionCard` | `src/components/ui/SectionCard.tsx` | Server | White card container with green border and subtle shadow |
| `MetricCard` | `src/components/ui/MetricCard.tsx` | Server | Surveillance KPI card (defaults to em dash `—` when unavailable) |
| `EmptyState` | `src/components/ui/EmptyState.tsx` | Server | Honest empty/not-connected state with icon, status pill, and action slot |
| `LoadingState` | `src/components/ui/LoadingState.tsx` | Server | Accessible loading region (`role="status"`, `aria-busy="true"`) |
| `ErrorState` | `src/components/ui/ErrorState.tsx` | Client | Accessible error fallback (`role="alert"`) with optional retry button |
| `FilterBar` | `src/components/ui/FilterBar.tsx` | Server | Responsive toolbar shell with search input and filter slots |
| `DataTable` | `src/components/ui/DataTable.tsx` | Server | Accessible scrollable table shell with empty-row fallback |

---

## 7. Accessibility Standards

- Semantic landmarks: `<aside>`, `<header>`, `<nav>`, `<main>`, `<section>`, `<table>` with `<caption>` and `<th scope="col">`.
- High-contrast `:focus-visible` outlines (`2px solid #15803D`, `outline-offset: 2px`) across interactive controls.
- `aria-current="page"` on active navigation links and final breadcrumb items.
- `aria-expanded` on the desktop sidebar collapse control and mobile navigation trigger.
- `prefers-reduced-motion: reduce` globally disables transitions and animations.
- `overflow-x: hidden` on `html` and `body`, plus horizontal scroll isolation (`overflow-x-auto`) inside `DataTable` to prevent viewport overflow on mobile.
