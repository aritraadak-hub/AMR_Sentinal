import { createServerClient } from "@supabase/ssr";
import { NextResponse, type NextRequest } from "next/server";
import { getSafeRedirectPath } from "@/lib/auth/redirects";
import { getSupabasePublicConfig } from "@/lib/supabase/env";

const PROTECTED_PREFIXES = [
  "/dashboard",
  "/explorer",
  "/trends",
  "/map",
  "/datasets",
  "/research",
  "/organisms",
  "/antibiotics",
  "/arg-analysis",
  "/model-evaluation",
  "/uncertainty",
  "/sampling",
  "/reports",
  "/account",
  "/review",
] as const;

function isProtectedPath(pathname: string): boolean {
  return PROTECTED_PREFIXES.some(
    (prefix) => pathname === prefix || pathname.startsWith(`${prefix}/`)
  );
}

/**
 * Next.js 16 Proxy:
 * - Refreshes Supabase SSR auth cookies safely across requests.
 * - Redirects unauthenticated visitors away from detailed surveillance,
 *   research, reference, account, and review routes to `/login?next=...`
 *   (or `/admin-login?next=/review` for `/review`).
 * - Leaves `/`, `/about`, `/methodology`, `/login`, `/signup`, `/admin-login`,
 *   `/auth/callback`, `/api/health/database`, `/robots.txt`, and `/sitemap.xml`
 *   publicly accessible.
 */
export async function proxy(request: NextRequest) {
  let response = NextResponse.next({ request });
  const validation = getSupabasePublicConfig();

  if (!validation.ok) {
    return response;
  }

  const supabase = createServerClient(
    validation.config.url,
    validation.config.anonKey,
    {
      cookies: {
        getAll() {
          return request.cookies.getAll();
        },
        setAll(cookiesToSet) {
          for (const { name, value } of cookiesToSet) {
            request.cookies.set(name, value);
          }
          response = NextResponse.next({ request });
          for (const { name, value, options } of cookiesToSet) {
            response.cookies.set(name, value, options);
          }
        },
      },
    }
  );

  const {
    data: { user },
  } = await supabase.auth.getUser();

  const { pathname, search } = request.nextUrl;

  if (!user && isProtectedPath(pathname)) {
    const safeNext = getSafeRedirectPath(`${pathname}${search}`, "/dashboard");
    const targetLogin =
      pathname === "/review" || pathname.startsWith("/review/")
        ? "/admin-login"
        : "/login";
    const loginUrl = request.nextUrl.clone();
    loginUrl.pathname = targetLogin;
    loginUrl.search = `?next=${encodeURIComponent(safeNext)}`;
    return NextResponse.redirect(loginUrl);
  }

  return response;
}

export const config = {
  matcher: [
    "/((?!_next/static|_next/image|favicon.ico|icon.svg|robots.txt|sitemap.xml|.*\\.(?:svg|png|jpg|jpeg|gif|webp|ico)$).*)",
  ],
};
