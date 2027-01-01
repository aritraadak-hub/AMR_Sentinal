"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { LogOut } from "lucide-react";
import { createSupabaseBrowserClient } from "@/lib/supabase/browser";

interface AccountSignOutButtonProps {
  className?: string;
  redirectTo?: string;
}

export function AccountSignOutButton({
  className,
  redirectTo = "/",
}: AccountSignOutButtonProps) {
  const router = useRouter();
  const [signingOut, setSigningOut] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);

  async function handleSignOut() {
    setErrorMessage(null);
    setSigningOut(true);
    try {
      const supabase = createSupabaseBrowserClient();
      if (!supabase) {
        setErrorMessage("Authentication is unavailable right now.");
        setSigningOut(false);
        return;
      }
      const { error } = await supabase.auth.signOut();
      if (error) {
        setErrorMessage(error.message || "Unable to sign out.");
        setSigningOut(false);
        return;
      }
      router.push(redirectTo);
      router.refresh();
    } catch {
      setErrorMessage("Unexpected error while signing out. Please try again.");
      setSigningOut(false);
    }
  }

  return (
    <div className="flex flex-col items-end gap-1">
      <button
        type="button"
        onClick={handleSignOut}
        disabled={signingOut}
        className={
          className ??
          "inline-flex h-9 items-center gap-2 rounded-lg border border-border bg-surface px-4 text-xs font-medium text-forest transition-colors hover:bg-light-green/60 disabled:cursor-not-allowed disabled:opacity-60"
        }
      >
        <LogOut className="h-4 w-4 text-primary" aria-hidden="true" />
        {signingOut ? "Signing out…" : "Sign out"}
      </button>
      {errorMessage ? (
        <p role="alert" className="text-[11px] font-medium text-rose-800">
          {errorMessage}
        </p>
      ) : null}
    </div>
  );
}
