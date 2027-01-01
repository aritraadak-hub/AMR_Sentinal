import { createServerClient } from "@supabase/ssr";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { getSafeRedirectPath } from "@/lib/auth/redirects";
import { normalizeRoles } from "@/lib/auth/roles";
import {
  deriveAccountTierLabel,
  deriveInitials,
  type SessionSummary,
} from "@/lib/auth/session-types";
import type { Database } from "@/lib/supabase/database.types";
import { getSupabasePublicConfig } from "@/lib/supabase/env";

/**
 * Creates a request-scoped Supabase server client wired to Next.js App Router
 * cookies. Uses the public anon key only — enforces full PostgreSQL RLS.
 * Returns null if Supabase public env vars are unconfigured.
 */
export async function createSupabaseAuthServerClient() {
  const validation = getSupabasePublicConfig();
  if (!validation.ok) {
    return null;
  }

  const cookieStore = await cookies();

  return createServerClient<Database>(
    validation.config.url,
    validation.config.anonKey,
    {
      cookies: {
        getAll() {
          return cookieStore.getAll();
        },
        setAll(cookiesToSet) {
          try {
            for (const { name, value, options } of cookiesToSet) {
              cookieStore.set(name, value, options);
            }
          } catch {
            // Server Components cannot mutate cookies directly; proxy.ts handles refresh.
          }
        },
      },
    }
  );
}

/**
 * Verifies the current authenticated session directly with Supabase Auth
 * (`auth.getUser()`, never trusting cookie payload alone) and loads the user's
 * own profile and roles via RLS. Returns null when signed out or unconfigured.
 */
export async function getSessionSummary(): Promise<SessionSummary | null> {
  try {
    const client = await createSupabaseAuthServerClient();
    if (!client) return null;

    const {
      data: { user },
      error: authError,
    } = await client.auth.getUser();

    if (authError || !user || !user.email) {
      return null;
    }

    const [{ data: profile }, { data: roleRows }] = await Promise.all([
      client
        .from("user_profiles")
        .select("display_name, institution")
        .eq("user_id", user.id)
        .maybeSingle(),
      client.from("user_roles").select("role").eq("user_id", user.id),
    ]);

    const roles = normalizeRoles((roleRows ?? []).map((row) => row.role));
    const meta = (user.user_metadata ?? {}) as Record<string, unknown>;
    const rawMetaName =
      typeof meta.display_name === "string"
        ? meta.display_name
        : typeof meta.full_name === "string"
          ? meta.full_name
          : "";
    const rawMetaInst =
      typeof meta.institution === "string" ? meta.institution : "";

    const displayName =
      profile?.display_name?.trim() ||
      rawMetaName.trim() ||
      user.email.split("@")[0] ||
      "AMR User";
    const institution = profile?.institution?.trim() || rawMetaInst.trim() || "";
    const provider =
      typeof user.app_metadata?.provider === "string"
        ? user.app_metadata.provider
        : "email";

    return {
      userId: user.id,
      email: user.email,
      displayName,
      institution,
      initials: deriveInitials(displayName, user.email),
      roles,
      accountLabel: deriveAccountTierLabel(roles),
      emailVerified: Boolean(user.email_confirmed_at),
      authProvider: provider === "email" ? "Email & Password" : provider,
      lastSignInAt: user.last_sign_in_at ?? null,
    };
  } catch {
    return null;
  }
}

/**
 * Defense-in-depth Server Component auth guard. Redirects unauthenticated
 * visitors cleanly to `/login?next=...` (or `/admin-login?next=...`).
 */
export async function requireSession(
  returnPath: string,
  loginRoute: "/login" | "/admin-login" = "/login"
): Promise<SessionSummary> {
  const session = await getSessionSummary();
  if (!session) {
    const safeNext = getSafeRedirectPath(returnPath, "/dashboard");
    redirect(`${loginRoute}?next=${encodeURIComponent(safeNext)}`);
  }
  return session;
}
