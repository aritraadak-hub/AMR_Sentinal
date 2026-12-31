/**
 * AMR Sentinel — Pure Curation, Publication & Role Validation Helpers
 *
 * Mirrors the validation guards drafted in Migration 0006
 * (supabase/migrations/20261230000006_auth_and_roles.sql) for immediate UI
 * feedback and offline unit testing. Database constraints & RPCs remain the
 * authoritative security boundary.
 */

import type { AppRole } from "./roles";

const VALID_APP_ROLES: readonly string[] = ["researcher", "curator", "admin"];

function actorHasRole(
  roles: readonly AppRole[] | null | undefined,
  target: AppRole
): boolean {
  return Array.isArray(roles) && roles.includes(target);
}

function actorHasAnyRole(
  roles: readonly AppRole[] | null | undefined,
  targets: readonly AppRole[]
): boolean {
  return Array.isArray(roles) && targets.some((target) => roles.includes(target));
}

export const VALID_QUALITY_STATUSES = [
  "pending",
  "verified",
  "flagged",
  "excluded",
] as const;

export type QualityStatus = (typeof VALID_QUALITY_STATUSES)[number];

export const MIN_RATIONALE_LENGTH = 5;
export const MAX_DISPLAY_NAME_LENGTH = 100;
export const MAX_INSTITUTION_LENGTH = 160;

export interface ObservationGateState {
  dataQualityStatus: QualityStatus;
  publicationEligible: boolean;
  isPublished: boolean;
  reportedMeasureType:
    | "resistant"
    | "susceptible"
    | "intermediate"
    | "non_susceptible"
    | null;
}

export type ValidationResult =
  | { ok: true; changed: boolean; normalizedRationale?: string }
  | { ok: false; code: "FORBIDDEN" | "INVALID_INPUT" | "GATE_VIOLATION" | "LAST_ADMIN"; message: string };

export function validateRationale(raw: unknown):
  | { ok: true; value: string }
  | { ok: false; message: string } {
  if (typeof raw !== "string") {
    return { ok: false, message: "Rationale text is required." };
  }
  const trimmed = raw.trim();
  if (trimmed.length < MIN_RATIONALE_LENGTH) {
    return {
      ok: false,
      message: `Rationale must be at least ${MIN_RATIONALE_LENGTH} non-whitespace characters.`,
    };
  }
  return { ok: true, value: trimmed };
}

export function validateDisplayName(raw: unknown):
  | { ok: true; value: string }
  | { ok: false; message: string } {
  if (typeof raw !== "string") {
    return { ok: false, message: "Display name is required." };
  }
  const trimmed = raw.trim();
  if (trimmed.length === 0) {
    return { ok: false, message: "Display name cannot be blank." };
  }
  if (trimmed.length > MAX_DISPLAY_NAME_LENGTH) {
    return {
      ok: false,
      message: `Display name must be ${MAX_DISPLAY_NAME_LENGTH} characters or fewer.`,
    };
  }
  return { ok: true, value: trimmed };
}

export function validateInstitution(raw: unknown):
  | { ok: true; value: string | null }
  | { ok: false; message: string } {
  if (raw === null || raw === undefined) {
    return { ok: true, value: null };
  }
  if (typeof raw !== "string") {
    return { ok: false, message: "Institution must be text." };
  }
  const trimmed = raw.trim();
  if (trimmed.length === 0) {
    return { ok: true, value: null };
  }
  if (trimmed.length > MAX_INSTITUTION_LENGTH) {
    return {
      ok: false,
      message: `Institution must be ${MAX_INSTITUTION_LENGTH} characters or fewer.`,
    };
  }
  return { ok: true, value: trimmed };
}

/**
 * Mirrors public.curator_review_observation() (D2):
 *   - Caller must hold curator or admin.
 *   - Never toggles is_published.
 *   - Requires explicit non-null boolean publicationEligible.
 *   - Rejects eligibility unless verified + non-null reportedMeasureType.
 *   - Rejects downgrading already-published rows.
 */
export function validateReviewTransition(params: {
  actorRoles: readonly AppRole[] | null | undefined;
  current: ObservationGateState;
  nextStatus: unknown;
  nextPublicationEligible: unknown;
  rationale: unknown;
}): ValidationResult {
  if (!actorHasAnyRole(params.actorRoles, ["curator", "admin"])) {
    return {
      ok: false,
      code: "FORBIDDEN",
      message: "Curator or admin role required.",
    };
  }

  const rationaleCheck = validateRationale(params.rationale);
  if (!rationaleCheck.ok) {
    return { ok: false, code: "INVALID_INPUT", message: rationaleCheck.message };
  }

  if (
    typeof params.nextStatus !== "string" ||
    !(VALID_QUALITY_STATUSES as readonly string[]).includes(params.nextStatus)
  ) {
    return {
      ok: false,
      code: "INVALID_INPUT",
      message: "Invalid data quality status.",
    };
  }

  if (typeof params.nextPublicationEligible !== "boolean") {
    return {
      ok: false,
      code: "INVALID_INPUT",
      message: "publication_eligible must be explicitly true or false.",
    };
  }

  const nextStatus = params.nextStatus as QualityStatus;

  if (params.nextPublicationEligible && nextStatus !== "verified") {
    return {
      ok: false,
      code: "GATE_VIOLATION",
      message:
        "Cannot mark observation publication_eligible unless data_quality_status is verified.",
    };
  }

  if (params.nextPublicationEligible && params.current.reportedMeasureType === null) {
    return {
      ok: false,
      code: "GATE_VIOLATION",
      message:
        "Cannot mark observation publication_eligible when reported_measure_type is NULL.",
    };
  }

  if (
    params.current.isPublished &&
    (nextStatus !== "verified" || !params.nextPublicationEligible)
  ) {
    return {
      ok: false,
      code: "GATE_VIOLATION",
      message:
        "Cannot downgrade status or eligibility on an already-published observation; unpublish as admin first.",
    };
  }

  const changed =
    params.current.dataQualityStatus !== nextStatus ||
    params.current.publicationEligible !== params.nextPublicationEligible;

  return {
    ok: true,
    changed,
    normalizedRationale: rationaleCheck.value,
  };
}

/**
 * Mirrors public.admin_set_observation_publication() (D2 + obs_publication_gate):
 *   - Caller must hold admin.
 *   - Publishing requires verified, publicationEligible = true, and non-null
 *     reportedMeasureType.
 */
export function validatePublicationRequest(params: {
  actorRoles: readonly AppRole[] | null | undefined;
  current: ObservationGateState;
  nextPublished: unknown;
  rationale: unknown;
}): ValidationResult {
  if (!actorHasRole(params.actorRoles, "admin")) {
    return {
      ok: false,
      code: "FORBIDDEN",
      message: "Admin role required.",
    };
  }

  if (typeof params.nextPublished !== "boolean") {
    return {
      ok: false,
      code: "INVALID_INPUT",
      message: "is_published must be explicitly true or false.",
    };
  }

  const rationaleCheck = validateRationale(params.rationale);
  if (!rationaleCheck.ok) {
    return { ok: false, code: "INVALID_INPUT", message: rationaleCheck.message };
  }

  if (
    params.nextPublished &&
    (params.current.dataQualityStatus !== "verified" ||
      !params.current.publicationEligible ||
      params.current.reportedMeasureType === null)
  ) {
    return {
      ok: false,
      code: "GATE_VIOLATION",
      message:
        "Cannot publish observation: requires verified status, publication_eligible = true, and non-null reported_measure_type.",
    };
  }

  return {
    ok: true,
    changed: params.current.isPublished !== params.nextPublished,
    normalizedRationale: rationaleCheck.value,
  };
}

/**
 * Mirrors public.admin_set_user_role() (D5):
 *   - Caller must hold admin.
 *   - Rejects unknown roles (including removed mock "viewer" per D8).
 *   - Prevents removing the last remaining admin account.
 */
export function validateRoleChange(params: {
  actorRoles: readonly AppRole[] | null | undefined;
  targetRole: unknown;
  targetCurrentlyHasRole: boolean;
  granted: unknown;
  currentAdminCount: number;
  rationale: unknown;
}): ValidationResult {
  if (!actorHasRole(params.actorRoles, "admin")) {
    return {
      ok: false,
      code: "FORBIDDEN",
      message: "Admin role required.",
    };
  }

  if (
    typeof params.targetRole !== "string" ||
    !VALID_APP_ROLES.includes(params.targetRole)
  ) {
    return {
      ok: false,
      code: "INVALID_INPUT",
      message: "Invalid role. Allowed: researcher, curator, admin.",
    };
  }

  if (typeof params.granted !== "boolean") {
    return {
      ok: false,
      code: "INVALID_INPUT",
      message: "granted flag must be explicitly true or false.",
    };
  }

  const rationaleCheck = validateRationale(params.rationale);
  if (!rationaleCheck.ok) {
    return { ok: false, code: "INVALID_INPUT", message: rationaleCheck.message };
  }

  if (params.granted) {
    return {
      ok: true,
      changed: !params.targetCurrentlyHasRole,
      normalizedRationale: rationaleCheck.value,
    };
  }

  if (!params.targetCurrentlyHasRole) {
    return {
      ok: true,
      changed: false,
      normalizedRationale: rationaleCheck.value,
    };
  }

  if (params.targetRole === "admin" && params.currentAdminCount <= 1) {
    return {
      ok: false,
      code: "LAST_ADMIN",
      message: "Cannot remove the last remaining admin account (D5).",
    };
  }

  return {
    ok: true,
    changed: true,
    normalizedRationale: rationaleCheck.value,
  };
}
