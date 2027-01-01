"use client";

import { createBrowserClient } from "@supabase/ssr";
import type { Database } from "@/lib/supabase/database.types";
import { getSupabasePublicConfig } from "@/lib/supabase/env";

let browserClient: ReturnType<typeof createBrowserClient<Database>> | null =
  null;

/**
 * Returns a singleton Supabase browser client using the public anon key only.
 * Returns null cleanly when public Supabase env vars are unconfigured.
 */
export function createSupabaseBrowserClient() {
  if (typeof window === "undefined") {
    throw new Error(
      "createSupabaseBrowserClient must only be called in browser code."
    );
  }
  if (browserClient) return browserClient;

  const validation = getSupabasePublicConfig();
  if (!validation.ok) {
    return null;
  }

  browserClient = createBrowserClient<Database>(
    validation.config.url,
    validation.config.anonKey
  );
  return browserClient;
}
