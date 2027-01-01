import type { AppRole } from "@/lib/auth/roles";

export type AccountTierLabel = "Admin" | "Curator" | "Researcher" | "Viewer";

export interface SessionSummary {
  userId: string;
  email: string;
  displayName: string;
  institution: string;
  initials: string;
  roles: AppRole[];
  accountLabel: AccountTierLabel;
  emailVerified: boolean;
  authProvider: string;
  lastSignInAt: string | null;
}

export function deriveInitials(displayName: string, email: string): string {
  const source = displayName.trim() || email.split("@")[0] || "U";
  const parts = source.split(/\s+/).filter(Boolean);
  if (parts.length >= 2) {
    return `${parts[0]?.[0] ?? ""}${parts[1]?.[0] ?? ""}`.toUpperCase();
  }
  return source.slice(0, 2).toUpperCase();
}

export function deriveAccountTierLabel(roles: readonly AppRole[]): AccountTierLabel {
  if (roles.includes("admin")) return "Admin";
  if (roles.includes("curator")) return "Curator";
  if (roles.includes("researcher")) return "Researcher";
  return "Viewer";
}
