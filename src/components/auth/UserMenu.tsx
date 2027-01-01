"use client";

import { useEffect, useRef, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import {
  ChevronDown,
  ClipboardCheck,
  LogIn,
  LogOut,
  Shield,
  User,
  UserPlus,
} from "lucide-react";
import { RoleBadge } from "@/components/auth/RoleBadge";
import { useAuthSession } from "@/lib/auth/auth-context";
import { canViewStaging } from "@/lib/auth/roles";
import { createSupabaseBrowserClient } from "@/lib/supabase/browser";
import { cn } from "@/lib/cn";

export function UserMenu() {
  const session = useAuthSession();
  const router = useRouter();
  const [open, setOpen] = useState(false);
  const [signingOut, setSigningOut] = useState(false);
  const containerRef = useRef<HTMLDivElement>(null);
  const triggerRef = useRef<HTMLButtonElement>(null);
  const menuRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!open) return;

    const getFocusableItems = () =>
      Array.from(
        menuRef.current?.querySelectorAll<HTMLElement>(
          '[role="menuitem"]:not([disabled])'
        ) ?? []
      );

    getFocusableItems()[0]?.focus();

    function handlePointerDown(event: MouseEvent) {
      if (
        containerRef.current &&
        !containerRef.current.contains(event.target as Node)
      ) {
        setOpen(false);
      }
    }

    function handleKeyDown(event: KeyboardEvent) {
      if (event.key === "Escape") {
        event.preventDefault();
        setOpen(false);
        triggerRef.current?.focus();
        return;
      }

      const items = getFocusableItems();
      if (items.length === 0) return;
      const currentIndex = items.indexOf(
        document.activeElement as HTMLElement
      );

      if (event.key === "ArrowDown") {
        event.preventDefault();
        items[(currentIndex + 1 + items.length) % items.length]?.focus();
      } else if (event.key === "ArrowUp") {
        event.preventDefault();
        items[(currentIndex - 1 + items.length) % items.length]?.focus();
      }
    }

    document.addEventListener("mousedown", handlePointerDown);
    document.addEventListener("keydown", handleKeyDown);
    return () => {
      document.removeEventListener("mousedown", handlePointerDown);
      document.removeEventListener("keydown", handleKeyDown);
    };
  }, [open]);

  async function handleSignOut() {
    setSigningOut(true);
    try {
      const supabase = createSupabaseBrowserClient();
      if (supabase) {
        await supabase.auth.signOut();
      }
    } finally {
      setOpen(false);
      setSigningOut(false);
      router.push("/");
      router.refresh();
    }
  }

  if (!session) {
    return (
      <div className="flex items-center gap-2">
        <Link
          href="/login"
          className="inline-flex h-9 items-center gap-1.5 rounded-lg border border-border bg-surface px-3 text-xs font-medium text-forest transition-colors hover:bg-background"
        >
          <LogIn className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
          <span>Sign In</span>
        </Link>
        <Link
          href="/signup"
          className="hidden h-9 items-center gap-1.5 rounded-lg bg-primary px-3 text-xs font-medium text-white transition-colors hover:bg-forest sm:inline-flex"
        >
          <UserPlus className="h-3.5 w-3.5" aria-hidden="true" />
          <span>Sign Up</span>
        </Link>
      </div>
    );
  }

  const primaryRole = session.roles[0];
  const isStaff = canViewStaging(session.roles);

  return (
    <div ref={containerRef} className="relative">
      <button
        ref={triggerRef}
        type="button"
        onClick={() => setOpen((prev) => !prev)}
        aria-haspopup="menu"
        aria-expanded={open}
        aria-label="Open account menu"
        className="inline-flex h-9 items-center gap-2 rounded-lg border border-border bg-surface px-2.5 text-xs font-medium text-forest transition-colors hover:bg-background"
      >
        <span
          className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full border border-primary/25 bg-light-green text-[11px] font-semibold text-forest"
          aria-hidden="true"
        >
          {session.initials}
        </span>
        <span className="hidden max-w-[130px] truncate md:inline">
          {session.displayName}
        </span>
        <ChevronDown
          className={cn(
            "h-3.5 w-3.5 text-foreground/60 transition-transform",
            open && "rotate-180"
          )}
          aria-hidden="true"
        />
      </button>

      {open ? (
        <div
          ref={menuRef}
          role="menu"
          aria-label="Account menu"
          className="absolute right-0 z-40 mt-2 w-64 rounded-xl border border-border bg-surface p-2 shadow-[0_8px_24px_-4px_rgba(20,83,45,0.12)]"
        >
          <div className="border-b border-border px-2.5 pb-2.5 pt-1.5">
            <p className="truncate text-xs font-semibold text-forest">
              {session.displayName}
            </p>
            <p className="mt-0.5 truncate text-[11px] text-foreground/65">
              {session.email}
            </p>
            <div className="mt-2 flex flex-wrap items-center gap-1.5">
              {primaryRole ? (
                <RoleBadge role={primaryRole} />
              ) : (
                <span className="inline-flex items-center rounded-full border border-border bg-background px-2 py-0.5 text-[11px] font-medium text-forest">
                  Viewer
                </span>
              )}
            </div>
          </div>

          <div className="space-y-0.5 py-1.5">
            <Link
              href="/account"
              role="menuitem"
              onClick={() => setOpen(false)}
              className="flex items-center gap-2.5 rounded-lg px-2.5 py-2 text-xs font-medium text-foreground/85 transition-colors hover:bg-background hover:text-forest"
            >
              <User className="h-4 w-4 text-primary" aria-hidden="true" />
              Account Profile
            </Link>
            {isStaff ? (
              <Link
                href="/review"
                role="menuitem"
                onClick={() => setOpen(false)}
                className="flex items-center gap-2.5 rounded-lg px-2.5 py-2 text-xs font-medium text-foreground/85 transition-colors hover:bg-background hover:text-forest"
              >
                <ClipboardCheck
                  className="h-4 w-4 text-primary"
                  aria-hidden="true"
                />
                Review Workspace
              </Link>
            ) : (
              <Link
                href="/admin-login"
                role="menuitem"
                onClick={() => setOpen(false)}
                className="flex items-center gap-2.5 rounded-lg px-2.5 py-2 text-xs font-medium text-foreground/75 transition-colors hover:bg-background hover:text-forest"
              >
                <Shield className="h-4 w-4 text-primary" aria-hidden="true" />
                Admin Portal
              </Link>
            )}
          </div>

          <div className="border-t border-border pt-1.5">
            <button
              type="button"
              role="menuitem"
              disabled={signingOut}
              onClick={handleSignOut}
              className="flex w-full items-center gap-2.5 rounded-lg px-2.5 py-2 text-left text-xs font-medium text-rose-800 transition-colors hover:bg-rose-50 disabled:opacity-60"
            >
              <LogOut className="h-4 w-4" aria-hidden="true" />
              {signingOut ? "Signing out..." : "Sign out"}
            </button>
          </div>
        </div>
      ) : null}
    </div>
  );
}
