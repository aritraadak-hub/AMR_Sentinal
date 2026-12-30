import { NextResponse } from "next/server";
import { checkSupabaseConnection } from "@/lib/supabase/health";

export const dynamic = "force-dynamic";

/**
 * Read-only database connectivity & schema readiness endpoint.
 * Exposes only sanitized status metadata (no credentials, no data rows, no writes).
 */
export async function GET() {
  const result = await checkSupabaseConnection();
  const httpStatus = result.status === "connected" ? 200 : 503;

  return NextResponse.json(result, {
    status: httpStatus,
    headers: {
      "Cache-Control": "no-store, max-age=0",
    },
  });
}
