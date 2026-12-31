"use client";

import { useState, type FormEvent } from "react";
import { CheckCircle2, Info, RotateCcw, Save } from "lucide-react";
import {
  MAX_DISPLAY_NAME_LENGTH,
  MAX_INSTITUTION_LENGTH,
  validateDisplayName,
  validateInstitution,
} from "@/lib/auth/review-validation";
import type { MockUserProfile } from "@/lib/mock/auth-preview";
import { cn } from "@/lib/cn";

interface AccountProfileFormProps {
  initialProfile: MockUserProfile;
}

export function AccountProfileForm({
  initialProfile,
}: AccountProfileFormProps) {
  const [displayName, setDisplayName] = useState(initialProfile.displayName);
  const [institution, setInstitution] = useState(initialProfile.institution);
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [displayNameInvalid, setDisplayNameInvalid] = useState(false);

  const isDirty =
    displayName !== initialProfile.displayName ||
    institution !== initialProfile.institution;

  function handleDiscard() {
    setDisplayName(initialProfile.displayName);
    setInstitution(initialProfile.institution);
    setDisplayNameInvalid(false);
    setErrorMessage(null);
    setStatusMessage(null);
  }

  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setStatusMessage(null);
    setErrorMessage(null);

    const nameCheck = validateDisplayName(displayName);
    if (!nameCheck.ok) {
      setDisplayNameInvalid(true);
      setErrorMessage(nameCheck.message);
      return;
    }

    const institutionCheck = validateInstitution(institution);
    if (!institutionCheck.ok) {
      setDisplayNameInvalid(false);
      setErrorMessage(institutionCheck.message);
      return;
    }

    setDisplayNameInvalid(false);
    setStatusMessage(
      "UI preview only: profile changes are validated locally and not saved to Supabase until Gates G2–G3 close."
    );
  }

  return (
    <form onSubmit={handleSubmit} noValidate className="space-y-5">
      {errorMessage ? (
        <div
          role="alert"
          className="flex items-start gap-2 rounded-lg border border-rose-300 bg-rose-50 px-3 py-2.5 text-xs font-medium text-rose-900"
        >
          <Info className="mt-0.5 h-4 w-4 shrink-0" aria-hidden="true" />
          <span>{errorMessage}</span>
        </div>
      ) : null}

      {statusMessage ? (
        <div
          role="status"
          className="flex items-start gap-2 rounded-lg border border-primary/30 bg-light-green/70 px-3 py-2.5 text-xs font-medium text-forest"
        >
          <Info
            className="mt-0.5 h-4 w-4 shrink-0 text-primary"
            aria-hidden="true"
          />
          <span>{statusMessage}</span>
        </div>
      ) : null}

      <div>
        <div className="mb-1.5 flex items-center justify-between gap-2">
          <label
            htmlFor="account-email"
            className="block text-xs font-medium text-foreground/85"
          >
            Email address (read-only)
          </label>
          {initialProfile.emailVerified ? (
            <span className="inline-flex items-center gap-1 rounded-full border border-border bg-light-green px-2 py-0.5 text-[11px] font-medium text-forest">
              <CheckCircle2 className="h-3 w-3 text-primary" aria-hidden="true" />
              Verified (mock)
            </span>
          ) : null}
        </div>
        <input
          id="account-email"
          type="email"
          value={initialProfile.email}
          readOnly
          aria-readonly="true"
          className="h-10 w-full cursor-default rounded-lg border border-border bg-background/70 px-3 text-sm text-foreground/75"
        />
        <p className="mt-1 text-xs text-foreground/60">
          Email changes will be managed through verified administrator workflows.
        </p>
      </div>

      <div>
        <label
          htmlFor="account-display-name"
          className="mb-1.5 block text-xs font-medium text-foreground/85"
        >
          Display name
        </label>
        <input
          id="account-display-name"
          type="text"
          maxLength={MAX_DISPLAY_NAME_LENGTH}
          value={displayName}
          onChange={(event) => {
            setDisplayName(event.target.value);
            if (statusMessage) setStatusMessage(null);
            if (displayNameInvalid) {
              setDisplayNameInvalid(false);
              setErrorMessage(null);
            }
          }}
          aria-invalid={displayNameInvalid ? "true" : undefined}
          aria-describedby={
            displayNameInvalid ? "account-display-name-error" : undefined
          }
          className={cn(
            "h-10 w-full rounded-lg border bg-surface px-3 text-sm text-foreground transition-colors",
            displayNameInvalid
              ? "border-rose-400"
              : "border-border hover:border-primary/50"
          )}
        />
        {displayNameInvalid ? (
          <p
            id="account-display-name-error"
            className="mt-1 text-xs text-rose-800"
          >
            Display name is required (1–{MAX_DISPLAY_NAME_LENGTH} characters).
          </p>
        ) : null}
      </div>

      <div>
        <label
          htmlFor="account-institution"
          className="mb-1.5 block text-xs font-medium text-foreground/85"
        >
          Institution / Affiliation
        </label>
        <input
          id="account-institution"
          type="text"
          maxLength={MAX_INSTITUTION_LENGTH}
          value={institution}
          onChange={(event) => {
            setInstitution(event.target.value);
            if (statusMessage) setStatusMessage(null);
          }}
          placeholder="Department, hospital, or surveillance network"
          className="h-10 w-full rounded-lg border border-border bg-surface px-3 text-sm text-foreground placeholder:text-foreground/45 transition-colors hover:border-primary/50"
        />
      </div>

      <div className="flex flex-wrap items-center justify-between gap-3 border-t border-border pt-4">
        <p className="text-xs text-foreground/65">
          {isDirty
            ? "Unsaved preview edits (no backend write)."
            : "Showing mock profile defaults."}
        </p>
        <div className="flex items-center gap-2">
          {isDirty ? (
            <button
              type="button"
              onClick={handleDiscard}
              className="inline-flex h-9 items-center gap-1.5 rounded-lg border border-border bg-surface px-3 text-xs font-medium text-forest transition-colors hover:bg-background"
            >
              <RotateCcw className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Discard edits
            </button>
          ) : null}
          <button
            type="submit"
            disabled={!isDirty}
            className="inline-flex h-9 items-center gap-2 rounded-lg bg-primary px-4 text-xs font-medium text-white transition-colors hover:bg-forest disabled:cursor-not-allowed disabled:opacity-55"
          >
            <Save className="h-3.5 w-3.5" aria-hidden="true" />
            Save changes (preview)
          </button>
        </div>
      </div>
    </form>
  );
}
