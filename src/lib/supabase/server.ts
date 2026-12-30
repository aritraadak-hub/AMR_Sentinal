import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import type { Database } from "@/lib/supabase/database.types";
import {
  assertServerContext,
  getSupabasePublicConfig,
  getSupabaseServerConfig,
} from "@/lib/supabase/env";

export type TypedSupabaseClient = SupabaseClient<Database>;

export class SupabaseConfigError extends Error {
  public readonly reason: "missing" | "invalid";
  public readonly missing: string[];
  public readonly invalid: string[];

  constructor(params: {
    message: string;
    reason: "missing" | "invalid";
    missing: string[];
    invalid: string[];
  }) {
    super(params.message);
    this.name = "SupabaseConfigError";
    this.reason = params.reason;
    this.missing = params.missing;
    this.invalid = params.invalid;
  }
}

export interface SafeSupabaseError {
  code: string;
  message: string;
  hint?: string;
}

/**
 * Formats Supabase/PostgREST or runtime errors safely without leaking
 * credentials, request headers, or stack traces.
 */
export function formatSupabaseError(error: unknown): SafeSupabaseError {
  if (error instanceof SupabaseConfigError) {
    return {
      code: "CONFIG_ERROR",
      message: error.message,
    };
  }

  if (typeof error === "object" && error !== null) {
    const maybeCode =
      "code" in error && typeof error.code === "string"
        ? error.code
        : "UNKNOWN_ERROR";
    const maybeMessage =
      "message" in error && typeof error.message === "string"
        ? error.message
        : "Unexpected database error.";
    const maybeHint =
      "hint" in error && typeof error.hint === "string"
        ? error.hint
        : undefined;

    return {
      code: maybeCode,
      message: maybeMessage,
      ...(maybeHint ? { hint: maybeHint } : {}),
    };
  }

  return {
    code: "UNKNOWN_ERROR",
    message: "Unexpected database error.",
  };
}

/**
 * Creates a server-side Supabase client scoped by the public anon key.
 * All queries strictly enforce PostgreSQL Row Level Security (RLS),
 * returning only explicitly published surveillance records.
 */
export function createSupabaseServerClient(): TypedSupabaseClient {
  assertServerContext("createSupabaseServerClient");

  const validation = getSupabasePublicConfig();
  if (!validation.ok) {
    throw new SupabaseConfigError(validation);
  }

  return createClient<Database>(
    validation.config.url,
    validation.config.anonKey,
    {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
        detectSessionInUrl: false,
      },
    }
  );
}

/**
 * Creates a privileged server-only Supabase client using SUPABASE_SERVICE_ROLE_KEY.
 *
 * SECURITY:
 *   - Never import or call this function in Client Components or browser bundles.
 *   - Service role bypasses RLS; reserve exclusively for trusted server-side
 *     ingestion, maintenance, or scheduled jobs in future approved phases.
 */
export function createSupabaseServiceClient(): TypedSupabaseClient {
  assertServerContext("createSupabaseServiceClient");

  const validation = getSupabaseServerConfig();
  if (!validation.ok) {
    throw new SupabaseConfigError(validation);
  }

  return createClient<Database>(
    validation.config.url,
    validation.config.serviceRoleKey,
    {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
        detectSessionInUrl: false,
      },
    }
  );
}
