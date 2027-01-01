"use client";

import { useEffect, useRef } from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { Lock, LogIn, Shield, User, UserPlus, X } from "lucide-react";
import { RoleBadge } from "@/components/auth/RoleBadge";
import { BrandMark } from "@/components/brand/BrandMark";
import { NavIcon } from "@/components/layout/NavIcon";
import { NAV_GROUPS } from "@/config/navigation";
import { SITE_CONFIG } from "@/config/site";
import { useAuthSession } from "@/lib/auth/auth-context";
import { canViewStaging } from "@/lib/auth/roles";
import { cn } from "@/lib/cn";

interface MobileNavigationProps {
  open: boolean;
  onClose: () => void;
  returnFocusRef: React.RefObject<HTMLButtonElement | null>;
}

export function MobileNavigation({
  open,
  onClose,
  returnFocusRef,
}: MobileNavigationProps) {
  const pathname = usePathname();
  const session = useAuthSession();
  const isStaff = canViewStaging(session?.roles);
  const closeButtonRef = useRef<HTMLButtonElement>(null);
  const panelRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!open) return;

    const triggerEl = returnFocusRef.current;
    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    closeButtonRef.current?.focus();

    function handleKeyDown(event: KeyboardEvent) {
      if (event.key === "Escape") {
        event.preventDefault();
        onClose();
        return;
      }

      if (event.key !== "Tab" || !panelRef.current) return;
      const focusables = Array.from(
        panelRef.current.querySelectorAll<HTMLElement>(
          'a[href], button:not([disabled]), input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])'
        )
      );
      if (focusables.length === 0) return;
      const first = focusables[0];
      const last = focusables[focusables.length - 1];

      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last?.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first?.focus();
      }
    }

    document.addEventListener("keydown", handleKeyDown);
    return () => {
      document.removeEventListener("keydown", handleKeyDown);
      document.body.style.overflow = previousOverflow;
      triggerEl?.focus();
    };
  }, [open, onClose, returnFocusRef]);

  if (!open) return null;

  return (
    <div
      id="mobile-navigation-drawer"
      role="dialog"
      aria-modal="true"
      aria-label="Navigation menu"
      className="fixed inset-0 z-50 flex lg:hidden"
    >
      <button
        type="button"
        aria-label="Close navigation menu"
        onClick={onClose}
        className="fixed inset-0 bg-forest/30"
      />

      <div
        ref={panelRef}
        className="relative z-10 flex h-full w-[280px] max-w-[85vw] flex-col border-r border-border bg-surface shadow-lg"
      >
        <div className="flex h-16 shrink-0 items-center justify-between border-b border-border px-4">
          <Link
            href="/"
            onClick={onClose}
            className="flex min-w-0 items-center gap-2.5"
          >
            <BrandMark size={28} />
            <div className="min-w-0">
              <div className="truncate text-sm font-semibold tracking-tight text-forest">
                {SITE_CONFIG.name}
              </div>
              <div className="truncate text-[11px] font-medium text-primary">
                {SITE_CONFIG.subtitle}
              </div>
            </div>
          </Link>

          <button
            ref={closeButtonRef}
            type="button"
            onClick={onClose}
            aria-label="Close navigation menu"
            className="inline-flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border border-border bg-surface text-forest transition-colors hover:bg-background"
          >
            <X className="h-5 w-5" aria-hidden="true" />
          </button>
        </div>

        <nav
          aria-label="Mobile navigation"
          className="flex-1 overflow-y-auto px-3 py-4"
        >
          <div className="space-y-5">
            {NAV_GROUPS.map((group) => {
              if (group.id === "curation" && !isStaff) {
                return null;
              }
              return (
                <div key={group.id}>
                  <h2 className="mb-1.5 px-3 text-[11px] font-semibold uppercase tracking-[0.08em] text-foreground/55">
                    {group.label}
                  </h2>
                  <ul className="space-y-1">
                    {group.items.map((item) => {
                      const isActive =
                        item.href === "/"
                          ? pathname === "/"
                          : pathname === item.href ||
                            pathname.startsWith(`${item.href}/`);
                      const isLocked = Boolean(item.requiresAuth && !session);

                      return (
                        <li key={item.href}>
                          <Link
                            href={item.href}
                            onClick={onClose}
                            aria-current={isActive ? "page" : undefined}
                            className={cn(
                              "flex items-center gap-3 rounded-lg px-3 py-2.5 text-sm font-medium transition-colors",
                              isActive
                                ? "bg-light-green text-forest"
                                : "text-foreground/80 hover:bg-background hover:text-forest"
                            )}
                          >
                            <NavIcon
                              name={item.icon}
                              className={cn(
                                "h-[18px] w-[18px] shrink-0",
                                isActive ? "text-primary" : "text-foreground/55"
                              )}
                            />
                            <span className="min-w-0 flex-1 truncate">
                              {item.label}
                            </span>
                            {isLocked ? (
                              <Lock
                                className="h-3.5 w-3.5 shrink-0 text-foreground/40"
                                aria-label="Account required"
                              />
                            ) : null}
                          </Link>
                        </li>
                      );
                    })}
                  </ul>
                </div>
              );
            })}
          </div>
        </nav>

        <div className="shrink-0 space-y-2 border-t border-border p-4">
          {session ? (
            <div className="rounded-lg border border-border bg-background p-3">
              <div className="flex items-center gap-2.5">
                <span
                  className="flex h-8 w-8 shrink-0 items-center justify-center rounded-full border border-primary/25 bg-light-green text-xs font-semibold text-forest"
                  aria-hidden="true"
                >
                  {session.initials}
                </span>
                <div className="min-w-0 flex-1">
                  <p className="truncate text-xs font-semibold text-forest">
                    {session.displayName}
                  </p>
                  <div className="mt-0.5 flex items-center gap-1.5">
                    {session.roles[0] ? (
                      <RoleBadge
                        role={session.roles[0]}
                        className="px-1.5 py-0 text-[10px]"
                      />
                    ) : (
                      <span className="rounded-full border border-border bg-surface px-1.5 py-0 text-[10px] font-medium text-forest">
                        Viewer
                      </span>
                    )}
                  </div>
                </div>
              </div>
              <Link
                href="/account"
                onClick={onClose}
                className="mt-2.5 inline-flex h-8 w-full items-center justify-center gap-1.5 rounded-md border border-border bg-surface px-2 text-xs font-medium text-forest transition-colors hover:bg-light-green/50"
              >
                <User className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
                Account Profile
              </Link>
            </div>
          ) : (
            <div className="space-y-2 rounded-lg border border-border bg-background p-3">
              <div className="grid grid-cols-2 gap-2">
                <Link
                  href="/login"
                  onClick={onClose}
                  className="inline-flex h-9 items-center justify-center gap-1.5 rounded-md border border-border bg-surface px-2 text-xs font-medium text-forest hover:bg-light-green/50"
                >
                  <LogIn className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
                  Sign In
                </Link>
                <Link
                  href="/signup"
                  onClick={onClose}
                  className="inline-flex h-9 items-center justify-center gap-1.5 rounded-md bg-primary px-2 text-xs font-medium text-white hover:bg-forest"
                >
                  <UserPlus className="h-3.5 w-3.5" aria-hidden="true" />
                  Sign Up
                </Link>
              </div>
              <Link
                href="/admin-login"
                onClick={onClose}
                className="inline-flex h-8 w-full items-center justify-center gap-1.5 rounded-md border border-border bg-surface px-2 text-[11px] font-medium text-forest hover:bg-light-green/50"
              >
                <Shield className="h-3 w-3 text-primary" aria-hidden="true" />
                Admin Portal Sign In
              </Link>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
