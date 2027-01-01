"use client";

import { useState, type FormEvent } from "react";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import {
  AlertCircle,
  ArrowLeft,
  CheckCircle2,
  Eye,
  EyeOff,
  Lock,
  Shield,
  UserPlus,
} from "lucide-react";
import { getSafeRedirectPath } from "@/lib/auth/redirects";
import { createSupabaseBrowserClient } from "@/lib/supabase/browser";
import { cn } from "@/lib/cn";

type FormMode = "signin" | "reset";

function mapAuthError(raw: string): string {
  const lower = raw.toLowerCase();
  if (lower.includes("invalid login credentials")) {
    return "Invalid email or password. Check your credentials and try again.";
  }
  if (lower.includes("email not confirmed")) {
    return "Your email address has not been confirmed yet. Check your inbox for the verification link.";
  }
  if (lower.includes("too many requests") || lower.includes("rate limit")) {
    return "Too many attempts. Please wait a moment and try again.";
  }
  return raw || "Unable to complete sign-in. Please try again.";
}

export function LoginForm() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const nextPath = getSafeRedirectPath(searchParams.get("next"), "/dashboard");
  const callbackError = searchParams.get("error");

  const [mode, setMode] = useState<FormMode>("signin");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(
    callbackError === "callback_failed"
      ? "Email verification or reset link could not be validated. Please request a new link."
      : null
  );
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [emailInvalid, setEmailInvalid] = useState(false);
  const [passwordInvalid, setPasswordInvalid] = useState(false);

  function switchMode(nextMode: FormMode) {
    setMode(nextMode);
    setErrorMessage(null);
    setStatusMessage(null);
    setEmailInvalid(false);
    setPasswordInvalid(false);
  }

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setErrorMessage(null);
    setStatusMessage(null);

    const trimmedEmail = email.trim();
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(trimmedEmail)) {
      setEmailInvalid(true);
      setErrorMessage("Please enter a valid email address.");
      return;
    }
    setEmailInvalid(false);

    const supabase = createSupabaseBrowserClient();
    if (!supabase) {
      setErrorMessage(
        "Authentication service is not configured in this environment."
      );
      return;
    }

    if (mode === "reset") {
      setSubmitting(true);
      try {
        const redirectTo = `${window.location.origin}/auth/callback?next=/account`;
        const { error } = await supabase.auth.resetPasswordForEmail(
          trimmedEmail,
          { redirectTo }
        );
        if (error) {
          setErrorMessage(mapAuthError(error.message));
          return;
        }
        setStatusMessage(
          "If an account exists for that email, a password reset link has been sent."
        );
      } finally {
        setSubmitting(false);
      }
      return;
    }

    if (!password) {
      setPasswordInvalid(true);
      setErrorMessage("Please enter your password.");
      return;
    }
    setPasswordInvalid(false);

    setSubmitting(true);
    try {
      const { error } = await supabase.auth.signInWithPassword({
        email: trimmedEmail,
        password,
      });
      if (error) {
        setErrorMessage(mapAuthError(error.message));
        return;
      }

      setStatusMessage("Sign-in successful. Loading workspace...");
      router.push(nextPath);
      router.refresh();
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-semibold tracking-tight text-forest sm:text-2xl">
          {mode === "signin" ? "Sign in to AMR Sentinel" : "Reset your password"}
        </h1>
        <p className="mt-1.5 text-sm leading-relaxed text-foreground/75">
          {mode === "signin"
            ? "Access verified surveillance dashboards, observation tables, trend charts, and research citations."
            : "Enter your account email to receive a secure password reset link."}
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
          <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-primary" aria-hidden="true" />
          <span>{statusMessage}</span>
        </div>
      ) : null}

      <form onSubmit={handleSubmit} noValidate className="space-y-4">
        <div>
          <label
            htmlFor="login-email"
            className="mb-1.5 block text-xs font-medium text-foreground/85"
          >
            Email address
          </label>
          <input
            id="login-email"
            name="email"
            type="email"
            autoComplete="email"
            required
            disabled={submitting}
            value={email}
            onChange={(event) => {
              setEmail(event.target.value);
              if (emailInvalid) {
                setEmailInvalid(false);
                setErrorMessage(null);
              }
            }}
            aria-invalid={emailInvalid ? "true" : undefined}
            aria-describedby={emailInvalid ? "login-email-error" : undefined}
            placeholder="name@institution.org"
            className={cn(
              "h-10 w-full rounded-lg border bg-surface px-3 text-sm text-foreground placeholder:text-foreground/45 transition-colors disabled:opacity-60",
              emailInvalid ? "border-rose-400" : "border-border hover:border-primary/50"
            )}
          />
          {emailInvalid ? (
            <p id="login-email-error" className="mt-1 text-xs text-rose-800">
              Enter a valid email address.
            </p>
          ) : null}
        </div>

        {mode === "signin" ? (
          <div>
            <div className="mb-1.5 flex items-center justify-between gap-2">
              <label
                htmlFor="login-password"
                className="block text-xs font-medium text-foreground/85"
              >
                Password
              </label>
              <button
                type="button"
                onClick={() => switchMode("reset")}
                className="text-xs font-medium text-primary hover:text-forest"
              >
                Forgot password?
              </button>
            </div>
            <div className="relative">
              <input
                id="login-password"
                name="password"
                type={showPassword ? "text" : "password"}
                autoComplete="current-password"
                required
                disabled={submitting}
                value={password}
                onChange={(event) => {
                  setPassword(event.target.value);
                  if (passwordInvalid) {
                    setPasswordInvalid(false);
                    setErrorMessage(null);
                  }
                }}
                aria-invalid={passwordInvalid ? "true" : undefined}
                placeholder="Enter your password"
                className={cn(
                  "h-10 w-full rounded-lg border bg-surface pl-3 pr-10 text-sm text-foreground placeholder:text-foreground/45 transition-colors disabled:opacity-60",
                  passwordInvalid
                    ? "border-rose-400"
                    : "border-border hover:border-primary/50"
                )}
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
        ) : null}

        <button
          type="submit"
          disabled={submitting}
          className="inline-flex h-10 w-full items-center justify-center gap-2 rounded-lg bg-primary px-4 text-sm font-medium text-white transition-colors hover:bg-forest disabled:cursor-not-allowed disabled:opacity-65"
        >
          <Lock className="h-4 w-4" aria-hidden="true" />
          <span>
            {submitting
              ? mode === "signin"
                ? "Signing in..."
                : "Sending link..."
              : mode === "signin"
                ? "Sign In"
                : "Send Reset Link"}
          </span>
        </button>
      </form>

      {mode === "reset" ? (
        <button
          type="button"
          onClick={() => switchMode("signin")}
          className="inline-flex items-center gap-1.5 text-xs font-medium text-primary hover:text-forest"
        >
          <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" />
          Back to sign in
        </button>
      ) : (
        <div className="space-y-2.5 border-t border-border pt-4 text-xs">
          <div className="flex items-center justify-between gap-2 text-foreground/75">
            <span>Need a Viewer or Researcher account?</span>
            <Link
              href="/signup"
              className="inline-flex items-center gap-1 font-semibold text-primary hover:text-forest"
            >
              <UserPlus className="h-3.5 w-3.5" aria-hidden="true" />
              Sign Up
            </Link>
          </div>
          <Link
            href="/admin-login"
            className="flex items-center justify-center gap-1.5 rounded-lg border border-border bg-background/60 px-3 py-2 font-medium text-forest transition-colors hover:bg-light-green/50"
          >
            <Shield className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
            Administrator &amp; Curator Sign In
          </Link>
        </div>
      )}
    </div>
  );
}
