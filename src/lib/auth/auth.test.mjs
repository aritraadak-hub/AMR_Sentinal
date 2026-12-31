import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  APP_ROLES,
  canManageRoles,
  canPublishObservations,
  canReviewObservations,
  canViewAuditEvent,
  canViewStaging,
  getHighestRole,
  hasAnyRole,
  hasRole,
  isAppRole,
  normalizeRoles,
} from "./roles.ts";
import { getSafeRedirectPath } from "./redirects.ts";
import {
  validateDisplayName,
  validateInstitution,
  validatePublicationRequest,
  validateRationale,
  validateReviewTransition,
  validateRoleChange,
} from "./review-validation.ts";

describe("Phase 4 RBAC roles (D1–D8, HD-1)", () => {
  it("contains strictly the 3 DB roles and excludes mock viewer (D8)", () => {
    assert.deepEqual(APP_ROLES, ["researcher", "curator", "admin"]);
    assert.equal(isAppRole("viewer"), false);
    assert.equal(isAppRole("superadmin"), false);
    assert.equal(isAppRole("researcher"), true);
    assert.equal(isAppRole("curator"), true);
    assert.equal(isAppRole("admin"), true);
  });

  it("deduplicates and orders multi-role assignments by precedence", () => {
    assert.deepEqual(normalizeRoles(["researcher", "viewer", "admin", "curator", "admin"]), [
      "admin",
      "curator",
      "researcher",
    ]);
    assert.equal(getHighestRole(["researcher", "curator"]), "curator");
    assert.equal(getHighestRole([]), null);
    assert.equal(getHighestRole(null), null);
  });

  it("enforces staging, review, publish, and role-management boundaries (D2/D5)", () => {
    assert.equal(canViewStaging(null), false);
    assert.equal(canViewStaging(["researcher"]), false);
    assert.equal(canViewStaging(["curator"]), true);
    assert.equal(canViewStaging(["admin"]), true);

    assert.equal(canReviewObservations(["researcher"]), false);
    assert.equal(canReviewObservations(["curator"]), true);
    assert.equal(canReviewObservations(["admin"]), true);

    assert.equal(canPublishObservations(["curator"]), false);
    assert.equal(canPublishObservations(["admin"]), true);

    assert.equal(canManageRoles(["curator"]), false);
    assert.equal(canManageRoles(["admin"]), true);
    assert.equal(hasRole(["curator"], "curator"), true);
    assert.equal(hasAnyRole(["researcher"], ["curator", "admin"]), false);
  });

  it("enforces D4 & HD-1 audit event visibility", () => {
    assert.equal(canViewAuditEvent(null, "observation"), false);
    assert.equal(canViewAuditEvent(["researcher"], "observation"), false);

    assert.equal(canViewAuditEvent(["curator"], "observation"), true);
    assert.equal(canViewAuditEvent(["curator"], "dataset"), true);
    assert.equal(canViewAuditEvent(["curator"], "reference"), true);
    assert.equal(canViewAuditEvent(["curator"], "user_role"), false);
    assert.equal(canViewAuditEvent(["curator"], "user_profile"), false);

    assert.equal(canViewAuditEvent(["admin"], "user_role"), true);
    assert.equal(canViewAuditEvent(["admin"], "user_profile"), true);
  });
});

describe("Phase 4 safe redirect sanitizer", () => {
  it("allows valid same-origin relative paths including query and hash", () => {
    assert.equal(getSafeRedirectPath("/review"), "/review");
    assert.equal(getSafeRedirectPath("/dashboard?mode=susceptible#trends"), "/dashboard?mode=susceptible#trends");
    assert.equal(getSafeRedirectPath("/"), "/");
  });

  it("rejects open redirects, backslashes, control chars, and auth loops", () => {
    const attacks = [
      null,
      undefined,
      "",
      "   ",
      "https://evil.example/phish",
      "http://evil.example",
      "//evil.example/path",
      "/\\evil.example",
      "javascript:alert(1)",
      " /review",
      "/review\nSet-Cookie: a=b",
      "/login",
      "/login?next=/account",
      "/auth/callback?code=123",
    ];
    for (const candidate of attacks) {
      assert.equal(
        getSafeRedirectPath(candidate),
        "/dashboard",
        `Expected fallback for unsafe redirect: ${String(candidate)}`
      );
    }
  });
});

describe("Phase 4 curation, publication & role validation guards", () => {
  const pendingSusceptible = {
    dataQualityStatus: "pending",
    publicationEligible: false,
    isPublished: false,
    reportedMeasureType: "susceptible",
  };

  it("validates rationale, display name, and institution constraints", () => {
    assert.equal(validateRationale(" ok ").ok, false);
    assert.equal(validateRationale("  Verified table  ").ok, true);
    assert.equal(validateDisplayName("   ").ok, false);
    assert.equal(validateDisplayName("A".repeat(101)).ok, false);
    assert.equal(validateDisplayName("Dr. Test").ok, true);
    assert.equal(validateInstitution("   ").value, null);
    assert.equal(validateInstitution("A".repeat(161)).ok, false);
  });

  it("enforces curator_review_observation guards and idempotency (D2)", () => {
    assert.equal(
      validateReviewTransition({
        actorRoles: ["researcher"],
        current: pendingSusceptible,
        nextStatus: "verified",
        nextPublicationEligible: false,
        rationale: "Valid rationale",
      }).code,
      "FORBIDDEN"
    );

    assert.equal(
      validateReviewTransition({
        actorRoles: ["curator"],
        current: pendingSusceptible,
        nextStatus: "verified",
        nextPublicationEligible: null,
        rationale: "Explicit flag missing",
      }).code,
      "INVALID_INPUT"
    );

    assert.equal(
      validateReviewTransition({
        actorRoles: ["curator"],
        current: pendingSusceptible,
        nextStatus: "pending",
        nextPublicationEligible: true,
        rationale: "Premature eligibility",
      }).code,
      "GATE_VIOLATION"
    );

    assert.equal(
      validateReviewTransition({
        actorRoles: ["curator"],
        current: { ...pendingSusceptible, reportedMeasureType: null },
        nextStatus: "verified",
        nextPublicationEligible: true,
        rationale: "Missing polarity must block",
      }).code,
      "GATE_VIOLATION"
    );

    assert.equal(
      validateReviewTransition({
        actorRoles: ["curator"],
        current: {
          dataQualityStatus: "verified",
          publicationEligible: true,
          isPublished: true,
          reportedMeasureType: "susceptible",
        },
        nextStatus: "flagged",
        nextPublicationEligible: false,
        rationale: "Attempting downgrade of published row",
      }).code,
      "GATE_VIOLATION"
    );

    const noop = validateReviewTransition({
      actorRoles: ["curator"],
      current: pendingSusceptible,
      nextStatus: "pending",
      nextPublicationEligible: false,
      rationale: "No change check",
    });
    assert.deepEqual(noop, { ok: true, changed: false, normalizedRationale: "No change check" });
  });

  it("enforces admin-only single-row publication gate (D2)", () => {
    assert.equal(
      validatePublicationRequest({
        actorRoles: ["curator"],
        current: { ...pendingSusceptible, dataQualityStatus: "verified", publicationEligible: true },
        nextPublished: true,
        rationale: "Curator must not publish",
      }).code,
      "FORBIDDEN"
    );

    assert.equal(
      validatePublicationRequest({
        actorRoles: ["admin"],
        current: pendingSusceptible,
        nextPublished: true,
        rationale: "Must reject pending row",
      }).code,
      "GATE_VIOLATION"
    );

    const ok = validatePublicationRequest({
      actorRoles: ["admin"],
      current: { ...pendingSusceptible, dataQualityStatus: "verified", publicationEligible: true },
      nextPublished: true,
      rationale: "Gate passed in unit test fixture",
    });
    assert.equal(ok.ok, true);
    assert.equal(ok.changed, true);
  });

  it("enforces D5 last-admin protection and rejects removed viewer role (D8)", () => {
    assert.equal(
      validateRoleChange({
        actorRoles: ["admin"],
        targetRole: "viewer",
        targetCurrentlyHasRole: false,
        granted: true,
        currentAdminCount: 1,
        rationale: "Viewer must be rejected",
      }).code,
      "INVALID_INPUT"
    );

    assert.equal(
      validateRoleChange({
        actorRoles: ["admin"],
        targetRole: "admin",
        targetCurrentlyHasRole: true,
        granted: false,
        currentAdminCount: 1,
        rationale: "Trying to remove sole admin",
      }).code,
      "LAST_ADMIN"
    );

    const allowed = validateRoleChange({
      actorRoles: ["admin"],
      targetRole: "admin",
      targetCurrentlyHasRole: true,
      granted: false,
      currentAdminCount: 2,
      rationale: "Second active admin remains",
    });
    assert.equal(allowed.ok, true);
    assert.equal(allowed.changed, true);
  });
});
