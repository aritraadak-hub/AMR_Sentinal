/**
 * AMR Sentinel — Canonical RBAC Role Definitions & Permission Helpers
 *
 * Aligns strictly with approved Phase 4.6 decisions D1–D8 & HD-1:
 *   - Exactly three authenticated roles: researcher, curator, admin (D8).
 *   - Anonymous visitors (user = null) hold public read-only access and are
 *     never stored as a database role.
 *   - Curators propose publication_eligible; only admins toggle is_published (D2).
 *   - Curators may read scientific data audit events only (observation, dataset,
 *     reference), including admin observation publish/unpublish events (D4/HD-1).
 *
 * NOTE: Pure TypeScript helpers for UI gating and server-side validation only.
 * Authoritative access enforcement always lives in PostgreSQL RLS & RPCs.
 */

export const APP_ROLES = ["researcher", "curator", "admin"] as const;

export type AppRole = (typeof APP_ROLES)[number];

export type AuditEntityType =
  | "observation"
  | "dataset"
  | "reference"
  | "user_role"
  | "user_profile";

export const CURATOR_AUDIT_ENTITY_TYPES: readonly AuditEntityType[] = [
  "observation",
  "dataset",
  "reference",
] as const;

/** Precedence order when a user holds multiple roles (highest first). */
export const ROLE_PRECEDENCE: readonly AppRole[] = [
  "admin",
  "curator",
  "researcher",
] as const;

export const ROLE_DESCRIPTIONS: Record<AppRole, string> = {
  researcher:
    "Read access to explicitly published surveillance data and future export tooling.",
  curator:
    "Inspects unpublished staging rows and proposes quality/eligibility review decisions (two-person workflow).",
  admin:
    "Full curation oversight, role administration, and single-row observation publish approval.",
};

export function isAppRole(value: unknown): value is AppRole {
  return (
    typeof value === "string" &&
    (APP_ROLES as readonly string[]).includes(value)
  );
}

/** Filters untrusted strings down to deduplicated valid AppRole entries. */
export function normalizeRoles(roles: readonly unknown[] | null | undefined): AppRole[] {
  if (!roles || roles.length === 0) {
    return [];
  }
  const seen = new Set<AppRole>();
  for (const candidate of roles) {
    if (isAppRole(candidate)) {
      seen.add(candidate);
    }
  }
  return ROLE_PRECEDENCE.filter((role) => seen.has(role));
}

export function getHighestRole(roles: readonly AppRole[] | null | undefined): AppRole | null {
  const normalized = normalizeRoles(roles);
  return normalized[0] ?? null;
}

export function hasRole(
  roles: readonly AppRole[] | null | undefined,
  target: AppRole
): boolean {
  return normalizeRoles(roles).includes(target);
}

export function hasAnyRole(
  roles: readonly AppRole[] | null | undefined,
  targets: readonly AppRole[]
): boolean {
  const normalized = normalizeRoles(roles);
  return targets.some((target) => normalized.includes(target));
}

/** Staging read access on the 7 AMR/reference tables (curator or admin only). */
export function canViewStaging(roles: readonly AppRole[] | null | undefined): boolean {
  return hasAnyRole(roles, ["curator", "admin"]);
}

/** Quality/eligibility review RPC access (never toggles is_published per D2). */
export function canReviewObservations(roles: readonly AppRole[] | null | undefined): boolean {
  return hasAnyRole(roles, ["curator", "admin"]);
}

/** Single-row observation publication toggle (admin only per D2). */
export function canPublishObservations(roles: readonly AppRole[] | null | undefined): boolean {
  return hasRole(roles, "admin");
}

/** Role grant/revoke RPC access (admin only per D5). */
export function canManageRoles(roles: readonly AppRole[] | null | undefined): boolean {
  return hasRole(roles, "admin");
}

/**
 * Audit trail read visibility (D4 & HD-1):
 *   - admin: all audit entity types.
 *   - curator: scientific data events only (observation, dataset, reference).
 *   - researcher / anonymous: none.
 */
export function canViewAuditEvent(
  roles: readonly AppRole[] | null | undefined,
  entityType: AuditEntityType
): boolean {
  if (hasRole(roles, "admin")) {
    return true;
  }
  if (hasRole(roles, "curator")) {
    return CURATOR_AUDIT_ENTITY_TYPES.includes(entityType);
  }
  return false;
}
