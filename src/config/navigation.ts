export type NavIconKey =
  | "home"
  | "layout-dashboard"
  | "globe"
  | "table"
  | "trending-up"
  | "database"
  | "book-open"
  | "microscope"
  | "pill"
  | "file-check"
  | "info"
  | "clipboard-check"
  | "user"
  | "log-in"
  | "shield"
  | "dna"
  | "gauge"
  | "scale"
  | "compass"
  | "file-text";

export interface NavItem {
  label: string;
  href: string;
  icon: NavIconKey;
  shortDescription: string;
  group: string;
  requiresAuth?: boolean;
  requiresRole?: "curator" | "admin";
}

export interface NavGroup {
  id: string;
  label: string;
  items: NavItem[];
}

export interface BreadcrumbItem {
  label: string;
  href?: string;
}

export const NAV_GROUPS: NavGroup[] = [
  {
    id: "overview",
    label: "Overview",
    items: [
      {
        label: "Overview",
        href: "/",
        icon: "home",
        shortDescription: "Research portal summary, live counts, and evidence boundaries.",
        group: "Overview",
      },
    ],
  },
  {
    id: "research_modules",
    label: "Research Sections",
    items: [
      {
        label: "Research Dashboard",
        href: "/dashboard",
        icon: "layout-dashboard",
        shortDescription: "Real published surveillance KPIs, charts, and exports.",
        group: "Research Sections",
        requiresAuth: true,
      },
      {
        label: "Dataset Management",
        href: "/datasets",
        icon: "database",
        shortDescription: "Published datasets, versions, coverage, and SHA-256 provenance.",
        group: "Research Sections",
        requiresAuth: true,
      },
      {
        label: "ARG Analysis",
        href: "/arg-analysis",
        icon: "dna",
        shortDescription: "PRJEB107017 assembly metadata (ARG gene matrix pending).",
        group: "Research Sections",
        requiresAuth: true,
      },
      {
        label: "Model Evaluation",
        href: "/model-evaluation",
        icon: "gauge",
        shortDescription: "Protocol & reserved output view (not yet evaluated).",
        group: "Research Sections",
        requiresAuth: true,
      },
      {
        label: "Uncertainty Analysis",
        href: "/uncertainty",
        icon: "scale",
        shortDescription: "Observational uncertainty live; model calibration pending.",
        group: "Research Sections",
        requiresAuth: true,
      },
      {
        label: "Sampling Evaluation",
        href: "/sampling",
        icon: "compass",
        shortDescription: "Sampling strategies & budget curves (not yet evaluated).",
        group: "Research Sections",
        requiresAuth: true,
      },
      {
        label: "Geographic View",
        href: "/map",
        icon: "globe",
        shortDescription: "Regional surveillance summaries across isolated R/S/I/NS modes.",
        group: "Research Sections",
        requiresAuth: true,
      },
      {
        label: "Research Reports",
        href: "/reports",
        icon: "file-text",
        shortDescription: "Reproducible manifests, baseline report & pending experiments.",
        group: "Research Sections",
        requiresAuth: true,
      },
    ],
  },
  {
    id: "supporting_data",
    label: "Surveillance Tools",
    items: [
      {
        label: "Resistance Explorer",
        href: "/explorer",
        icon: "table",
        shortDescription: "Searchable, sortable, filterable verified observation table.",
        group: "Surveillance Tools",
        requiresAuth: true,
      },
      {
        label: "Trend Analysis",
        href: "/trends",
        icon: "trending-up",
        shortDescription: "Longitudinal organism and antibiotic trajectories.",
        group: "Surveillance Tools",
        requiresAuth: true,
      },
      {
        label: "Primary Sources",
        href: "/research",
        icon: "book-open",
        shortDescription: "Primary surveillance sources and copyable citations.",
        group: "Surveillance Tools",
        requiresAuth: true,
      },
      {
        label: "Organisms",
        href: "/organisms",
        icon: "microscope",
        shortDescription: "Published bacterial taxonomy, NCBI links, and subsets.",
        group: "Surveillance Tools",
        requiresAuth: true,
      },
      {
        label: "Antibiotics",
        href: "/antibiotics",
        icon: "pill",
        shortDescription: "Published antimicrobial agents, ATC codes, and AWaRe status.",
        group: "Surveillance Tools",
        requiresAuth: true,
      },
    ],
  },
  {
    id: "information",
    label: "Methodology & Info",
    items: [
      {
        label: "Methodology & Limits",
        href: "/methodology",
        icon: "file-check",
        shortDescription: "Variable audit, bias, metrics, quality gates & reproducibility.",
        group: "Methodology & Info",
      },
      {
        label: "About",
        href: "/about",
        icon: "info",
        shortDescription: "Platform purpose, governance, and surveillance scope.",
        group: "Methodology & Info",
      },
    ],
  },
  {
    id: "curation",
    label: "Administration",
    items: [
      {
        label: "Review Workspace",
        href: "/review",
        icon: "clipboard-check",
        shortDescription: "Restricted staging & scientific review workspace (curator/admin).",
        group: "Administration",
        requiresAuth: true,
        requiresRole: "curator",
      },
    ],
  },
];

const SECONDARY_ROUTE_ITEMS: NavItem[] = [
  {
    label: "Account Profile",
    href: "/account",
    icon: "user",
    shortDescription: "Profile settings, assigned roles, and session status.",
    group: "Account",
    requiresAuth: true,
  },
  {
    label: "Sign In",
    href: "/login",
    icon: "log-in",
    shortDescription: "Sign in to access detailed surveillance views.",
    group: "Account",
  },
  {
    label: "Create Account",
    href: "/signup",
    icon: "user",
    shortDescription: "Register a Viewer or Researcher account.",
    group: "Account",
  },
  {
    label: "Admin Sign In",
    href: "/admin-login",
    icon: "shield",
    shortDescription: "Restricted administrator & curator sign-in portal.",
    group: "Administration",
  },
];

export const ALL_NAV_ITEMS: NavItem[] = NAV_GROUPS.flatMap(
  (group) => group.items
);

const ALL_KNOWN_ITEMS: NavItem[] = [...ALL_NAV_ITEMS, ...SECONDARY_ROUTE_ITEMS];

export function getNavItemByPathname(pathname: string): NavItem {
  const normalized =
    pathname.length > 1 && pathname.endsWith("/")
      ? pathname.slice(0, -1)
      : pathname;
  const matched = ALL_KNOWN_ITEMS.find((item) => item.href === normalized);
  if (matched) return matched;

  return {
    label: "Overview",
    href: "/",
    icon: "home",
    shortDescription: "AMR Sentinel research platform.",
    group: "Overview",
  };
}

export function getBreadcrumbsForPathname(pathname: string): BreadcrumbItem[] {
  const normalized =
    pathname.length > 1 && pathname.endsWith("/")
      ? pathname.slice(0, -1)
      : pathname;

  if (normalized === "/") {
    return [{ label: "AMR Sentinel" }, { label: "Overview" }];
  }

  const item = ALL_KNOWN_ITEMS.find((entry) => entry.href === normalized);
  if (!item) {
    return [{ label: "AMR Sentinel", href: "/" }, { label: "Page Not Found" }];
  }

  return [
    { label: "AMR Sentinel", href: "/" },
    { label: item.group },
    { label: item.label },
  ];
}
