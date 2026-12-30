"use client";

import { useEffect, useRef, useState } from "react";
import Link from "next/link";
import {
  ChevronDown,
  ClipboardCheck,
  LogIn,
  LogOut,
  User,
} from "lucide-react";
import { RoleBadge } from "@/components/auth/RoleBadge";
import { MOCK_CURRENT_USER } from "@/lib/mock/auth-preview";
import { cn } from "@/lib/cn";

/**
 * Presentation-only user navigation menu demonstrating authenticated
 * header dropdown states using clearly labelled mock profile data.
 */
export function UserMenu() {
  const [open, setOpen] = useState(false);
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
        const nextIndex =
          currentIndex >= 0 ? (currentIndex + 1) % items.length : 0;
        items[nextIndex]?.focus();
      } else if (event.key === "ArrowUp") {
        event.preventDefault();
        const prevIndex =
          currentIndex >= 0
            ? (currentIndex - 1 + items.length) % items.length
            : items.length - 1;
        items[prevIndex]?.focus();
      } else if (event.key === "Home") {
        event.preventDefault();
        items[0]?.focus();
      } else if (event.key === "End") {
        event.preventDefault();
        items[items.length - 1]?.focus();
      }
    }

    document.addEventListener("mousedown", handlePointerDown);
    document.addEventListener("keydown", handleKeyDown);
    return () => {
      document.removeEventListener("mousedown", handlePointerDown);
      document.removeEventListener("keydown", handleKeyDown);
    };
  }, [open]);

  const primaryRole = MOCK_CURRENT_USER.roles[0];

  return (
    <div ref={containerRef} className="relative">
      <button
        ref={triggerRef}
        type="button"
        onClick={() => setOpen((prev) => !prev)}
        aria-haspopup="menu"
        aria-expanded={open}
        aria-label="Open account preview menu"
        className="inline-flex h-9 items-center gap-2 rounded-lg border border-border bg-surface px-2.5 text-xs font-medium text-forest transition-colors hover:bg-background"
      >
        <span
          className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full border border-primary/25 bg-light-green text-[11px] font-semibold text-forest"
          aria-hidden="true"
        >
          {MOCK_CURRENT_USER.initials}
        </span>
        <span className="hidden max-w-[120px] truncate md:inline">
          Account Preview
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
          aria-label="Account preview menu"
          className="absolute right-0 z-40 mt-2 w-64 rounded-xl border border-border bg-surface p-2 shadow-[0_8px_24px_-4px_rgba(20,83,45,0.12)]"
        >
          <div className="border-b border-border px-2.5 pb-2.5 pt-1.5">
            <div className="flex items-center justify-between gap-2">
              <p className="truncate text-xs font-semibold text-forest">
                {MOCK_CURRENT_USER.displayName}
              </p>
              <span className="rounded bg-background px-1.5 py-0.5 font-mono text-[10px] font-medium text-foreground/65">
                MOCK
              </span>
            </div>
            <p className="mt-0.5 truncate text-[11px] text-foreground/65">
              {MOCK_CURRENT_USER.email}
            </p>
            {primaryRole ? (
              <div className="mt-2">
                <RoleBadge role={primaryRole} />
              </div>
            ) : null}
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
            <Link
              href="/login"
              role="menuitem"
              onClick={() => setOpen(false)}
              className="flex items-center gap-2.5 rounded-lg px-2.5 py-2 text-xs font-medium text-foreground/85 transition-colors hover:bg-background hover:text-forest"
            >
              <LogIn className="h-4 w-4 text-primary" aria-hidden="true" />
              Login Page Preview
            </Link>
          </div>

          <div className="border-t border-border pt-1.5">
            <button
              type="button"
              role="menuitem"
              disabled
              className="flex w-full cursor-not-allowed items-center gap-2.5 rounded-lg px-2.5 py-2 text-left text-xs font-medium text-foreground/45"
            >
              <LogOut className="h-4 w-4" aria-hidden="true" />
              Sign out (auth inactive)
            </button>
          </div>
        </div>
      ) : null}
    </div>
  );
}
