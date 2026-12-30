/**
 * Strict, zero-dependency validation for Supabase environment variables.
 * Never logs or includes raw secret values in returned error messages.
 */

export interface SupabasePublicConfig {
  url: string;
  anonKey: string;
}

export interface SupabaseServiceConfig extends SupabasePublicConfig {
  serviceRoleKey: string;
}

export type EnvValidationResult<T> =
  | { ok: true; config: T }
  | {
      ok: false;
      reason: "missing" | "invalid";
      missing: string[];
      invalid: string[];
      message: string;
    };

const PLACEHOLDER_PATTERNS = [
  /^your_/i,
  /^<.*>$/,
  /^replace[-_ ]?me/i,
  /^example/i,
  /^changeme/i,
];

function normalizeValue(raw: string | undefined): string | null {
  if (typeof raw !== "string") return null;
  const trimmed = raw.trim();
  return trimmed.length > 0 ? trimmed : null;
}

function isPlaceholder(value: string): boolean {
  return PLACEHOLDER_PATTERNS.some((pattern) => pattern.test(value));
}

function isValidHttpUrl(value: string): boolean {
  try {
    const parsed = new URL(value);
    return parsed.protocol === "https:" || parsed.protocol === "http:";
  } catch {
    return false;
  }
}

export function assertServerContext(caller: string): void {
  if (typeof window !== "undefined") {
    throw new Error(
      `${caller} must only be executed in a server-side context.`
    );
  }
}

/**
 * Validates the public Supabase URL and anon/publishable key.
 * Safe to call without throwing during build time or unconfigured startup.
 */
export function getSupabasePublicConfig(): EnvValidationResult<SupabasePublicConfig> {
  const missing: string[] = [];
  const invalid: string[] = [];

  const url = normalizeValue(process.env.NEXT_PUBLIC_SUPABASE_URL);
  const anonKey = normalizeValue(process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY);

  if (!url) {
    missing.push("NEXT_PUBLIC_SUPABASE_URL");
  } else if (isPlaceholder(url) || !isValidHttpUrl(url)) {
    invalid.push("NEXT_PUBLIC_SUPABASE_URL");
  }

  if (!anonKey) {
    missing.push("NEXT_PUBLIC_SUPABASE_ANON_KEY");
  } else if (isPlaceholder(anonKey) || anonKey.length < 20) {
    invalid.push("NEXT_PUBLIC_SUPABASE_ANON_KEY");
  }

  if (missing.length > 0 || invalid.length > 0) {
    const parts: string[] = [];
    if (missing.length > 0) {
      parts.push(`Missing environment variable(s): ${missing.join(", ")}`);
    }
    if (invalid.length > 0) {
      parts.push(
        `Invalid or placeholder environment variable(s): ${invalid.join(", ")}`
      );
    }

    return {
      ok: false,
      reason: invalid.length > 0 ? "invalid" : "missing",
      missing,
      invalid,
      message: `${parts.join(". ")}.`,
    };
  }

  return {
    ok: true,
    config: {
      url: url as string,
      anonKey: anonKey as string,
    },
  };
}

/**
 * Validates public Supabase config plus the server-only service-role key.
 * Throws immediately if invoked in a browser environment.
 */
export function getSupabaseServerConfig(): EnvValidationResult<SupabaseServiceConfig> {
  assertServerContext("getSupabaseServerConfig");

  const publicResult = getSupabasePublicConfig();
  const serviceRoleKey = normalizeValue(process.env.SUPABASE_SERVICE_ROLE_KEY);

  const missing = publicResult.ok ? [] : [...publicResult.missing];
  const invalid = publicResult.ok ? [] : [...publicResult.invalid];

  if (!serviceRoleKey) {
    missing.push("SUPABASE_SERVICE_ROLE_KEY");
  } else if (isPlaceholder(serviceRoleKey) || serviceRoleKey.length < 20) {
    invalid.push("SUPABASE_SERVICE_ROLE_KEY");
  }

  if (missing.length > 0 || invalid.length > 0 || !publicResult.ok) {
    const parts: string[] = [];
    if (missing.length > 0) {
      parts.push(`Missing environment variable(s): ${missing.join(", ")}`);
    }
    if (invalid.length > 0) {
      parts.push(
        `Invalid or placeholder environment variable(s): ${invalid.join(", ")}`
      );
    }

    return {
      ok: false,
      reason: invalid.length > 0 ? "invalid" : "missing",
      missing,
      invalid,
      message: `${parts.join(". ")}.`,
    };
  }

  return {
    ok: true,
    config: {
      ...publicResult.config,
      serviceRoleKey: serviceRoleKey as string,
    },
  };
}
