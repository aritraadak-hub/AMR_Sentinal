import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { describe, it } from "node:test";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const REPO_ROOT = path.resolve(__dirname, "..", "..", "..");

const M0007_PATH = path.join(
  REPO_ROOT,
  "supabase/migrations/20261230000007_reference_publish_rpcs.sql"
);
const V0007_PATH = path.join(
  REPO_ROOT,
  "supabase/verification/verify_migration_0007.sql"
);
const NEXT_CFG_PATH = path.join(REPO_ROOT, "next.config.ts");

describe("Migration 0007 (D1 reference/dataset publishing RPC draft) & deploy config", () => {
  it("defines all 3 RPCs with SECURITY DEFINER, empty search_path, and revoked PUBLIC/anon exec", () => {
    const sql = fs.readFileSync(M0007_PATH, "utf8");
    const codeOnly = sql.replace(/--.*$/gm, "");
    assert.ok(codeOnly.includes("BEGIN;"));
    assert.ok(codeOnly.includes("COMMIT;"));
    assert.ok(codeOnly.includes("public.admin_set_reference_publication"));
    assert.ok(codeOnly.includes("public.admin_set_dataset_publication"));
    assert.ok(codeOnly.includes("public.review_dataset_publish_readiness"));
    assert.equal((codeOnly.match(/SECURITY DEFINER/g) ?? []).length, 3);
    assert.equal((codeOnly.match(/SET search_path = ''/g) ?? []).length, 3);
    assert.equal((codeOnly.match(/FROM PUBLIC, anon;/g) ?? []).length, 3);
    assert.ok(sql.includes("('countries', 'regions', 'organisms', 'antibiotics', 'data_sources')"));
    assert.ok(sql.includes("public.has_role('admin')"));
    assert.ok(sql.includes("public.has_any_role(ARRAY['curator', 'admin'])"));
    assert.ok(sql.includes("INSERT INTO public.audit_events"));
    assert.ok(sql.includes("v_verified_obs = 0"));
    assert.ok(sql.includes("NON-DESTRUCTIVE ROLLBACK REFERENCE"));
  });

  it("includes rollback-safe verification SQL for Migration 0007", () => {
    const sql = fs.readFileSync(V0007_PATH, "utf8");
    assert.ok(sql.includes("-- R1:"));
    assert.ok(sql.includes("-- R2:"));
    assert.ok(sql.includes("PASS R3:"));
    assert.ok(sql.includes("PASS R4:"));
    assert.ok(sql.includes("PASS R5:"));
    assert.ok(sql.trimEnd().endsWith("ROLLBACK;"));
  });

  it("configures standard security headers in next.config.ts", () => {
    const cfg = fs.readFileSync(NEXT_CFG_PATH, "utf8");
    assert.ok(cfg.includes("poweredByHeader: false"));
    assert.ok(cfg.includes("X-Content-Type-Options"));
    assert.ok(cfg.includes("Referrer-Policy"));
    assert.ok(cfg.includes("X-Frame-Options"));
    assert.ok(cfg.includes("Permissions-Policy"));
  });

  it("keeps post_combined_805_verify.sql strictly read-only with C1–C6 checks", () => {
    const sql = fs.readFileSync(
      path.join(REPO_ROOT, "supabase/verification/post_combined_805_verify.sql"),
      "utf8"
    );
    const codeOnly = sql.replace(/--.*$/gm, "");
    assert.doesNotMatch(
      codeOnly,
      /\b(INSERT|UPDATE|DELETE|DROP|ALTER|TRUNCATE|CREATE|GRANT|REVOKE)\b/i
    );
    for (const label of ["C1", "C2", "C3", "C4", "C5", "C6"]) {
      assert.ok(sql.includes(`-- ${label}:`), `Missing check ${label}`);
    }
  });
});
