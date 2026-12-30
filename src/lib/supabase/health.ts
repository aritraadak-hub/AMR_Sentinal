import { getSupabasePublicConfig } from "@/lib/supabase/env";
import {
  createSupabaseServerClient,
  formatSupabaseError,
} from "@/lib/supabase/server";

export type DatabaseConnectionStatus =
  | "not_configured"
  | "invalid_config"
  | "connected"
  | "schema_missing"
  | "connection_error";

export interface DatabaseHealthResult {
  status: DatabaseConnectionStatus;
  configured: boolean;
  schemaReady: boolean;
  latencyMs: number | null;
  message: string;
  errorCode?: string;
  checkedAt: string;
}

const SCHEMA_MISSING_CODES = new Set(["42P01", "PGRST205"]);

/**
 * Safely verifies connectivity and schema readiness against Supabase PostgreSQL
 * using the read-only, RLS-enforced server client (anon key).
 *
 * Never throws, never mutates data, and never leaks credentials or rows.
 */
export async function checkSupabaseConnection(): Promise<DatabaseHealthResult> {
  const checkedAt = new Date().toISOString();
  const envCheck = getSupabasePublicConfig();

  if (!envCheck.ok) {
    return {
      status:
        envCheck.reason === "missing" ? "not_configured" : "invalid_config",
      configured: false,
      schemaReady: false,
      latencyMs: null,
      message: envCheck.message,
      checkedAt,
    };
  }

  const startedAt = Date.now();

  try {
    const client = createSupabaseServerClient();
    const { error } = await client
      .from("datasets")
      .select("id", { head: true, count: "exact" })
      .limit(1);

    const latencyMs = Date.now() - startedAt;

    if (error) {
      const safeError = formatSupabaseError(error);

      if (SCHEMA_MISSING_CODES.has(safeError.code)) {
        return {
          status: "schema_missing",
          configured: true,
          schemaReady: false,
          latencyMs,
          errorCode: safeError.code,
          message:
            "Supabase responded, but the AMR Sentinel schema has not been applied yet. Run the SQL migrations in supabase/migrations/.",
          checkedAt,
        };
      }

      return {
        status: "connection_error",
        configured: true,
        schemaReady: false,
        latencyMs,
        errorCode: safeError.code,
        message: "Supabase query failed during connection verification.",
        checkedAt,
      };
    }

    return {
      status: "connected",
      configured: true,
      schemaReady: true,
      latencyMs,
      message:
        "Connected to Supabase PostgreSQL and verified AMR Sentinel schema access.",
      checkedAt,
    };
  } catch (error) {
    const safeError = formatSupabaseError(error);
    return {
      status: "connection_error",
      configured: true,
      schemaReady: false,
      latencyMs: Date.now() - startedAt,
      errorCode: safeError.code,
      message: "Unable to establish a connection to Supabase.",
      checkedAt,
    };
  }
}
