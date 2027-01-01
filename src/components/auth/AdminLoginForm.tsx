"use client";

import { useState, type FormEvent } from "react";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import {
  AlertCircle,
  CheckCircle2,
  Eye,
  EyeOff,
  LogIn,
  Shield,
} from "lucide-react";
import { getSafeRedirectPath } from "@/lib/auth/redirects";
import { canViewStaging, normalizeRoles } from "@/lib/auth/roles";
import { createSupabaseBrowserClient } from "@/lib/supabase/browser";
import { cn } from "@/lib/cn";

export function AdminLoginForm() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const nextPath = getSafeRedirectPath(searchParams.get("next"), "/review");

  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [statusMessage, setStatusMessage] = useState<string | null>(null);

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setErrorMessage(null);
    setStatusMessage(null);

    const trimmedEmail = email.trim();
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(trimmedEmail)) {
      setErrorMessage("Please enter a valid administrator email address.");
      return;
    }
    if (!password) {
      setErrorMessage("Please enter your password.");
      return;
    }

    const supabase = createSupabaseBrowserClient();
    if (!supabase) {
      setErrorMessage(
        "Authentication service is not configured in this environment."
      );
      return;
    }

    setSubmitting(true);
    try {
      const { data, error } = await supabase.auth.signInWithPassword({
        email: trimmedEmail,
        password,
      });

      if (error || !data.user) {
        setErrorMessage(
          "Authentication failed. Verify your administrator credentials."
        );
        return;
      }

      // Authoritative role check against public.user_roles under RLS
      const { data: roleRows, error: roleError } = await supabase
        .from("user_roles")
        .select("role")
        .eq("user_id", data.user.id);

      const roles = normalizeRoles((roleRows ?? []).map((row) => row.role));
      if (roleError || !canViewStaging(roles)) {
        await supabase.auth.signOut();
        setErrorMessage(
          "Access denied. This portal is restricted to assigned Curator and Administrator accounts. Standard accounts should use the main Sign In page."
        );
        return;
      }

      setStatusMessage("Administrator access verified. Redirecting...");
      router.push(nextPath);
      router.refresh();
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <div className="space-y-5">
      <div className="space-y-2">
        <span className="inline-flex items-center gap-1.5 rounded-full border border-forest/25 bg-forest/5 px-2.5 py-0.5 text-[11px] font-semibold uppercase tracking-[0.06em] text-forest">
          <Shield className="h-3 w-3 text-primary" aria-hidden="true" />
          Restricted Access
        </span>
        <h1 className="text-xl font-semibold tracking-tight text-forest sm:text-2xl">
          Administrator &amp; Curator Sign In
        </h1>
        <p className="text-sm leading-relaxed text-foreground/75">
          Dedicated authentication portal for data curation, staging inspection,
          and publication governance. All access is enforced by PostgreSQL RLS.
        </p>
      </div>

      {errorMessage ? (
        <div
          role="alert"
          aria-live="assertive"
          className="flex items-start gap-2.5 rounded-lg border border-rose-300 bg-rose-50 px-3 py-2.5 text-xs font-medium text-rose-900"
        >
          <AlertCircle className="mt-0.5 h-4 w-4 shrink-0" aria-hidden="true" />
          <span>{errorMessage}</span>
        </div>
      ) : null}

      {statusMessage ? (
        <div
          role="status"
          aria-live="polite"
          className="flex items-start gap-2.5 rounded-lg border border-primary/30 bg-light-green/70 px-3 py-2.5 text-xs font-medium text-forest"
        >
          <CheckCircle2
            className="mt-0.5 h-4 w-4 shrink-0 text-primary"
            aria-hidden="true"
          />
          <span>{statusMessage}</span>
        </div>
      ) : null}

      <form onSubmit={handleSubmit} noValidate className="space-y-4">
        <div>
          <label
            htmlFor="admin-email"
            className="mb-1.5 block text-xs font-medium text-foreground/85"
          >
            Administrator email
          </label>
          <input
            id="admin-email"
            type="email"
            autoComplete="email"
            required
            disabled={submitting}
            value={email}
            onChange={(event) => setEmail(event.target.value)}
            placeholder="admin@institution.org"
            className={cn(
              "h-10 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground placeholder:text-foreground/45 hover:border-forest/50 disabled:opacity-60"
            )}
          />
        </div>

        <div>
          <label
            htmlFor="admin-password"
            className="mb-1.5 block text-xs font-medium text-foreground/85"
          >
            Password
          </label>
          <div className="relative">
            <input
              id="admin-password"
              type={showPassword ? "text" : "password"}
              autoComplete="current-password"
              required
              disabled={submitting}
              value={password}
              onChange={(event) => setPassword(event.target.value)}
              placeholder="Enter administrator password"
              className="h-10 w-full rounded-lg border border-border bg-surface pl-3 pr-10 text-sm text-foreground placeholder:text-foreground/45 hover:border-forest/50 disabled:opacity-60"
            />
            <button
              type="button"
              onClick={() => setShowPassword((prev) => !prev)}
              aria-label={showPassword ? "Hide password" : "Show password"}
              aria-pressed={showPassword}
              className="absolute inset-y-0 right-0 flex w-10 items-center justify-center rounded-r-lg text-foreground/60 hover:text-forest"
            >
              {showPassword ? (
                <EyeOff className="h-4 w-4" aria-hidden="true" />
              ) : (
                <Eye className="h-4 w-4" aria-hidden="true" />
              )}
            </button>
          </div>
        </div>

        <button
          type="submit"
          disabled={submitting}
          className="inline-flex h-10 w-full items-center justify-center gap-2 rounded-lg bg-forest px-4 text-sm font-medium text-white transition-colors hover:bg-primary disabled:cursor-not-allowed disabled:opacity-65"
        >
          <Shield className="h-4 w-4" aria-hidden="true" />
          <span>
            {submitting ? "Verifying privileges..." : "Sign In to Admin Portal"}
          </span>
        </button>
      </form>

      <div className="flex items-center justify-between gap-2 border-t border-border pt-4 text-xs text-foreground/75">
        <span>Viewer or Researcher?</span>
        <Link
          href="/login"
          className="inline-flex items-center gap-1 font-semibold text-primary hover:text-forest"
        >
          <LogIn className="h-3.5 w-3.5" aria-hidden="true" />
          Standard Sign In
        </Link>
      </div>
    </div>
  );
}
