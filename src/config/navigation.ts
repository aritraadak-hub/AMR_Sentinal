export type NavIconKey =
  | "home"
  | "layout-dashboard"
  | "globe"
  | "table"
  | "trending-up"
  | "database"
  | "book-open"
  | "file-check"
  | "info"
  | "clipboard-check"
  | "user"
  | "log-in";

export interface NavItem {
  label: string;
  href: string;
  icon: NavIconKey;
  shortDescription: string;
  group: string;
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
        shortDescription: "Platform introduction, capabilities, and status.",
        group: "Overview",
      },
    ],
  },
  {
    id: "surveillance",
    label: "Surveillance",
    items: [
      {
        label: "Global Dashboard",
        href: "/dashboard",
        icon: "layout-dashboard",
        shortDescription:
          "Summary surveillance indicators, trends, and geographic coverage.",
        group: "Surveillance",
      },
      {
        label: "Resistance Map",
        href: "/map",
        icon: "globe",
        shortDescription:
          "Spatial distribution of verified antimicrobial resistance observations.",
        group: "Surveillance",
      },
      {
        label: "Resistance Explorer",
        href: "/explorer",
        icon: "table",
        shortDescription:
          "Structured filtering and inspection of resistance surveillance records.",
        group: "Surveillance",
      },
      {
        label: "Trend Analysis",
        href: "/trends",
        icon: "trending-up",
        shortDescription:
          "Longitudinal resistance patterns and comparative time-series views.",
        group: "Surveillance",
      },
    ],
  },
  {
    id: "research",
    label: "Research",
    items: [
      {
        label: "Dataset Library",
        href: "/datasets",
        icon: "database",
        shortDescription:
          "Catalog of ingested datasets with provenance and version metadata.",
        group: "Research",
      },
      {
        label: "Research Library",
        href: "/research",
        icon: "book-open",
        shortDescription:
          "Curated academic references, guidelines, and surveillance literature.",
        group: "Research",
      },
    ],
  },
  {
    id: "information",
    label: "Information",
    items: [
      {
        label: "Methodology",
        href: "/methodology",
        icon: "file-check",
        shortDescription:
          "Planned data provenance, harmonization, and reproducibility standards.",
        group: "Information",
      },
      {
        label: "About",
        href: "/about",
        icon: "info",
        shortDescription:
          "Platform purpose, research scope, and development status.",
        group: "Information",
      },
    ],
  },
  {
    id: "curation",
    label: "Curation (Preview)",
    items: [
      {
        label: "Review Workspace",
        href: "/review",
        icon: "clipboard-check",
        shortDescription:
          "Presentation-only staging review layout using mock preview records.",
        group: "Curation",
      },
    ],
  },
];

const SECONDARY_ROUTE_ITEMS: NavItem[] = [
  {
    label: "Account Profile",
    href: "/account",
    icon: "user",
    shortDescription: "Mock account profile and read-only role preview.",
    group: "Account",
  },
  {
    label: "Sign In",
    href: "/login",
    icon: "log-in",
    shortDescription: "Presentation-only sign-in preview.",
    group: "Account",
  },
];

export const ALL_NAV_ITEMS: NavItem[] = NAV_GROUPS.flatMap(
  (group) => group.items
);

const ALL_KNOWN_ITEMS: NavItem[] = [...ALL_NAV_ITEMS, ...SECONDARY_ROUTE_ITEMS];

export function getNavItemByPathname(pathname: string): NavItem {
  const exact = ALL_KNOWN_ITEMS.find((item) => item.href === pathname);
  if (exact) return exact;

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
