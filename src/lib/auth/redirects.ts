/**
 * AMR Sentinel — Safe Internal Redirect Sanitizer
 *
 * Prevents open-redirect attacks on ?next=... auth redirects while keeping
 * navigation strictly within approved same-origin application paths.
 */

const DEFAULT_REDIRECT = "/dashboard";

const DISALLOWED_AUTH_LOOP_PREFIXES = [
  "/login",
  "/signup",
  "/admin-login",
  "/auth/callback",
] as const;

/**
 * Returns a safe same-origin relative path or `fallback` (default "/dashboard").
 * Rejects:
 *   - missing / non-string / blank inputs
 *   - absolute URLs (https://..., http://..., javascript:..., data:...)
 *   - protocol-relative URLs (//evil.com)
 *   - backslashes (\), control characters, newlines, or whitespace prefixes
 *   - auth loop paths (/login, /auth/callback)
 */
export function getSafeRedirectPath(
  rawNext: unknown,
  fallback: string = DEFAULT_REDIRECT
): string {
  const safeFallback =
    typeof fallback === "string" && fallback.startsWith("/") && !fallback.startsWith("//")
      ? fallback
      : DEFAULT_REDIRECT;

  if (typeof rawNext !== "string") {
    return safeFallback;
  }

  // Reject any leading/trailing whitespace or control characters (including CR/LF/TAB)
  if (/[\u0000-\u001f\u007f]/.test(rawNext) || rawNext !== rawNext.trim()) {
    return safeFallback;
  }

  if (rawNext.length === 0 || !rawNext.startsWith("/")) {
    return safeFallback;
  }

  // Reject protocol-relative paths and backslashes (browser normalization trick)
  if (rawNext.startsWith("//") || rawNext.includes("\\")) {
    return safeFallback;
  }

  // Verify the URL resolves strictly to the same origin placeholder
  let parsed: URL;
  try {
    parsed = new URL(rawNext, "http://amr-sentinel.local");
  } catch {
    return safeFallback;
  }

  if (parsed.origin !== "http://amr-sentinel.local") {
    return safeFallback;
  }

  const normalizedPathname = parsed.pathname;
  if (
    DISALLOWED_AUTH_LOOP_PREFIXES.some(
      (prefix) =>
        normalizedPathname === prefix || normalizedPathname.startsWith(`${prefix}/`)
    )
  ) {
    return safeFallback;
  }

  return `${parsed.pathname}${parsed.search}${parsed.hash}`;
}
