"use client";

import { useState, type FormEvent } from "react";
import { AlertCircle, ArrowLeft, Eye, EyeOff, Info, Lock } from "lucide-react";
import { cn } from "@/lib/cn";

type FormMode = "signin" | "reset";

export function LoginForm() {
  const [mode, setMode] = useState<FormMode>("signin");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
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

  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setErrorMessage(null);
    setStatusMessage(null);

    const trimmedEmail = email.trim();
    const isValidEmail = /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(trimmedEmail);

    if (!isValidEmail) {
      setEmailInvalid(true);
      setErrorMessage("Please enter a valid email address.");
      return;
    }
    setEmailInvalid(false);

    if (mode === "signin") {
      if (password.length < 12) {
        setPasswordInvalid(true);
        setErrorMessage("Password must be at least 12 characters long.");
        return;
      }
      setPasswordInvalid(false);
      setStatusMessage(
        "UI preview only: live authentication is pending Gates G2–G3. No credentials were transmitted or stored."
      );
      return;
    }

    setStatusMessage(
      "UI preview only: password reset requests are disabled until Supabase Auth is configured."
    );
  }

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-xl font-semibold tracking-tight text-forest sm:text-2xl">
          {mode === "signin" ? "Sign in to AMR Sentinel" : "Reset your password"}
        </h1>
        <p className="mt-1.5 text-sm leading-relaxed text-foreground/75">
          {mode === "signin"
            ? "Access curator review workflows and account settings. Accounts are provisioned by invitation."
            : "Enter the email address associated with your invited account to preview the reset flow."}
        </p>
      </div>

      {/* Inline preview-mode disclaimer */}
      <div
        className="flex items-start gap-2.5 rounded-lg border border-border bg-background px-3 py-2.5 text-xs leading-relaxed text-foreground/80"
        role="note"
      >
        <Info className="mt-0.5 h-4 w-4 shrink-0 text-primary" aria-hidden="true" />
        <span>
          <strong className="font-semibold text-forest">
            Presentation preview only.
          </strong>{" "}
          Do not enter real passwords. Live Supabase authentication is not active
          yet (pending Gates G2–G3).
        </span>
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
          <Info className="mt-0.5 h-4 w-4 shrink-0 text-primary" aria-hidden="true" />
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
            placeholder="researcher@example.org"
            className={cn(
              "h-10 w-full rounded-lg border bg-surface px-3 text-sm text-foreground placeholder:text-foreground/45 transition-colors",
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
                value={password}
                onChange={(event) => {
                  setPassword(event.target.value);
                  if (passwordInvalid) {
                    setPasswordInvalid(false);
                    setErrorMessage(null);
                  }
                }}
                aria-invalid={passwordInvalid ? "true" : undefined}
                aria-describedby={
                  passwordInvalid ? "login-password-error" : undefined
                }
                placeholder="Enter mock placeholder (12+ chars)"
                className={cn(
                  "h-10 w-full rounded-lg border bg-surface pl-3 pr-10 text-sm text-foreground placeholder:text-foreground/45 transition-colors",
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
            {passwordInvalid ? (
              <p id="login-password-error" className="mt-1 text-xs text-rose-800">
                Password must be at least 12 characters long (HD-3 policy).
              </p>
            ) : null}
          </div>
        ) : null}

        <button
          type="submit"
          className="inline-flex h-10 w-full items-center justify-center gap-2 rounded-lg bg-primary px-4 text-sm font-medium text-white transition-colors hover:bg-forest"
        >
          <Lock className="h-4 w-4" aria-hidden="true" />
          <span>
            {mode === "signin" ? "Preview sign in" : "Preview reset request"}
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
      ) : null}

      <div className="rounded-lg border border-border bg-background/70 px-3.5 py-3 text-xs leading-relaxed text-foreground/75">
        Public viewing of published surveillance data does not require an
        account. Curator access is invite-only and provisioned by project
        administrators.
      </div>
    </div>
  );
}
