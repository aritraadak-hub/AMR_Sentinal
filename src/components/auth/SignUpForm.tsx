"use client";

import { useState, type FormEvent } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import {
  AlertCircle,
  CheckCircle2,
  Eye,
  EyeOff,
  FlaskConical,
  Globe,
  LogIn,
  UserPlus,
} from "lucide-react";
import {
  validateDisplayName,
  validateInstitution,
} from "@/lib/auth/review-validation";
import { createSupabaseBrowserClient } from "@/lib/supabase/browser";
import { cn } from "@/lib/cn";

type RequestedAccountType = "viewer" | "researcher";

function mapSignUpError(raw: string): string {
  const lower = raw.toLowerCase();
  if (
    lower.includes("signups not allowed") ||
    lower.includes("signup_disabled") ||
    lower.includes("disabled")
  ) {
    return "Public self-registration is currently disabled by the platform administrator. Contact the project administrator for an invited account, or sign in with an existing account.";
  }
  if (lower.includes("already registered") || lower.includes("already exists")) {
    return "An account with this email already exists. Try signing in instead.";
  }
  if (lower.includes("password")) {
    return "Password does not meet security requirements (minimum 12 characters).";
  }
  return raw || "Unable to create account. Please try again.";
}

export function SignUpForm() {
  const router = useRouter();
  const [accountType, setAccountType] =
    useState<RequestedAccountType>("viewer");
  const [displayName, setDisplayName] = useState("");
  const [institution, setInstitution] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [successMessage, setSuccessMessage] = useState<string | null>(null);

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setErrorMessage(null);
    setSuccessMessage(null);

    const nameCheck = validateDisplayName(displayName);
    if (!nameCheck.ok) {
      setErrorMessage(nameCheck.message);
      return;
    }

    if (accountType === "researcher" && institution.trim()) {
      const instCheck = validateInstitution(institution);
      if (!instCheck.ok) {
        setErrorMessage(instCheck.message);
        return;
      }
    }

    const trimmedEmail = email.trim();
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(trimmedEmail)) {
      setErrorMessage("Please enter a valid email address.");
      return;
    }

    if (password.length < 12) {
      setErrorMessage("Password must be at least 12 characters long.");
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
      const emailRedirectTo = `${window.location.origin}/auth/callback?next=/dashboard`;
      const { data, error } = await supabase.auth.signUp({
        email: trimmedEmail,
        password,
        options: {
          emailRedirectTo,
          data: {
            display_name: displayName.trim(),
            institution: institution.trim(),
            requested_account_type: accountType,
          },
        },
      });

      if (error) {
        setErrorMessage(mapSignUpError(error.message));
        return;
      }

      if (data.session) {
        setSuccessMessage("Account created! Redirecting to your dashboard...");
        router.push("/dashboard");
        router.refresh();
        return;
      }

      setSuccessMessage(
        "Account created! Check your email inbox for the confirmation link before signing in."
      );
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-semibold tracking-tight text-forest sm:text-2xl">
          Create an AMR Sentinel account
        </h1>
        <p className="mt-1.5 text-sm leading-relaxed text-foreground/75">
          Choose your account type to explore verified published antimicrobial
          resistance surveillance data.
        </p>
      </div>

      {/* Viewer vs Researcher account type selector */}
      <fieldset className="space-y-2">
        <legend className="text-xs font-semibold text-forest">
          Account Type
        </legend>
        <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
          <button
            type="button"
            aria-pressed={accountType === "viewer"}
            onClick={() => setAccountType("viewer")}
            className={cn(
              "flex flex-col items-start rounded-xl border p-3.5 text-left transition-colors",
              accountType === "viewer"
                ? "border-primary bg-light-green/50 ring-1 ring-primary/30"
                : "border-border bg-surface hover:border-primary/40"
            )}
          >
            <span className="flex items-center gap-1.5 text-xs font-semibold text-forest">
              <Globe className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Viewer Account
            </span>
            <span className="mt-1 text-[11px] leading-relaxed text-foreground/70">
              Read-only access to published observations, charts, and reference
              directories.
            </span>
          </button>

          <button
            type="button"
            aria-pressed={accountType === "researcher"}
            onClick={() => setAccountType("researcher")}
            className={cn(
              "flex flex-col items-start rounded-xl border p-3.5 text-left transition-colors",
              accountType === "researcher"
                ? "border-primary bg-light-green/50 ring-1 ring-primary/30"
                : "border-border bg-surface hover:border-primary/40"
            )}
          >
            <span className="flex items-center gap-1.5 text-xs font-semibold text-forest">
              <FlaskConical
                className="h-3.5 w-3.5 text-primary"
                aria-hidden="true"
              />
              Researcher Account
            </span>
            <span className="mt-1 text-[11px] leading-relaxed text-foreground/70">
              Adds institutional affiliation metadata for academic workflows &amp;
              reproducible exports.
            </span>
          </button>
        </div>
        <p className="text-[11px] text-foreground/60">
          Curator and Administrator permissions are strictly invite-only and
          never self-assigned during registration.
        </p>
      </fieldset>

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

      {successMessage ? (
        <div
          role="status"
          aria-live="polite"
          className="flex items-start gap-2.5 rounded-lg border border-primary/30 bg-light-green/70 px-3 py-2.5 text-xs font-medium text-forest"
        >
          <CheckCircle2
            className="mt-0.5 h-4 w-4 shrink-0 text-primary"
            aria-hidden="true"
          />
          <span>{successMessage}</span>
        </div>
      ) : null}

      <form onSubmit={handleSubmit} noValidate className="space-y-4">
        <div>
          <label
            htmlFor="signup-name"
            className="mb-1.5 block text-xs font-medium text-foreground/85"
          >
            Full / Display Name
          </label>
          <input
            id="signup-name"
            type="text"
            required
            disabled={submitting}
            value={displayName}
            onChange={(event) => setDisplayName(event.target.value)}
            placeholder="Dr. A. Researcher"
            className="h-10 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground placeholder:text-foreground/45 hover:border-primary/50 disabled:opacity-60"
          />
        </div>

        {accountType === "researcher" ? (
          <div>
            <label
              htmlFor="signup-institution"
              className="mb-1.5 block text-xs font-medium text-foreground/85"
            >
              Institution / Affiliation{" "}
              <span className="font-normal text-foreground/55">(optional)</span>
            </label>
            <input
              id="signup-institution"
              type="text"
              disabled={submitting}
              value={institution}
              onChange={(event) => setInstitution(event.target.value)}
              placeholder="University, hospital, or surveillance network"
              className="h-10 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground placeholder:text-foreground/45 hover:border-primary/50 disabled:opacity-60"
            />
          </div>
        ) : null}

        <div>
          <label
            htmlFor="signup-email"
            className="mb-1.5 block text-xs font-medium text-foreground/85"
          >
            Email address
          </label>
          <input
            id="signup-email"
            type="email"
            autoComplete="email"
            required
            disabled={submitting}
            value={email}
            onChange={(event) => setEmail(event.target.value)}
            placeholder="name@institution.org"
            className="h-10 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground placeholder:text-foreground/45 hover:border-primary/50 disabled:opacity-60"
          />
        </div>

        <div>
          <label
            htmlFor="signup-password"
            className="mb-1.5 block text-xs font-medium text-foreground/85"
          >
            Password{" "}
            <span className="font-normal text-foreground/55">(12+ chars)</span>
          </label>
          <div className="relative">
            <input
              id="signup-password"
              type={showPassword ? "text" : "password"}
              autoComplete="new-password"
              required
              disabled={submitting}
              value={password}
              onChange={(event) => setPassword(event.target.value)}
              placeholder="Minimum 12 characters"
              className="h-10 w-full rounded-lg border border-border bg-surface pl-3 pr-10 text-sm text-foreground placeholder:text-foreground/45 hover:border-primary/50 disabled:opacity-60"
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
          className="inline-flex h-10 w-full items-center justify-center gap-2 rounded-lg bg-primary px-4 text-sm font-medium text-white transition-colors hover:bg-forest disabled:cursor-not-allowed disabled:opacity-65"
        >
          <UserPlus className="h-4 w-4" aria-hidden="true" />
          <span>
            {submitting
              ? "Creating account..."
              : `Create ${accountType === "researcher" ? "Researcher" : "Viewer"} Account`}
          </span>
        </button>
      </form>

      <div className="flex items-center justify-between gap-2 border-t border-border pt-4 text-xs text-foreground/75">
        <span>Already have an account?</span>
        <Link
          href="/login"
          className="inline-flex items-center gap-1 font-semibold text-primary hover:text-forest"
        >
          <LogIn className="h-3.5 w-3.5" aria-hidden="true" />
          Sign In
        </Link>
      </div>
    </div>
  );
}
