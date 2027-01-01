"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  Lock,
  LogIn,
  PanelLeftClose,
  PanelLeftOpen,
  Shield,
  UserPlus,
} from "lucide-react";
import { RoleBadge } from "@/components/auth/RoleBadge";
import { BrandMark } from "@/components/brand/BrandMark";
import { NavIcon } from "@/components/layout/NavIcon";
import { NAV_GROUPS } from "@/config/navigation";
import { SITE_CONFIG } from "@/config/site";
import { useAuthSession } from "@/lib/auth/auth-context";
import { canViewStaging } from "@/lib/auth/roles";
import { cn } from "@/lib/cn";

interface AppSidebarProps {
  collapsed: boolean;
  onToggleCollapse: () => void;
}

export function AppSidebar({ collapsed, onToggleCollapse }: AppSidebarProps) {
  const pathname = usePathname();
  const session = useAuthSession();
  const isStaff = canViewStaging(session?.roles);

  return (
    <aside
      aria-label="Primary sidebar navigation"
      className={cn(
        "sticky top-0 hidden h-screen shrink-0 flex-col border-r border-border bg-surface transition-[width] duration-200 lg:flex",
        collapsed ? "w-[76px]" : "w-[264px]"
      )}
    >
      {/* Brand header */}
      <div
        className={cn(
          "flex h-16 shrink-0 items-center border-b border-border",
          collapsed ? "justify-center px-3" : "justify-between px-5"
        )}
      >
        <Link
          href="/"
          className={cn(
            "flex min-w-0 items-center gap-3 rounded-lg py-1",
            collapsed && "justify-center"
          )}
          aria-label={`${SITE_CONFIG.name} — ${SITE_CONFIG.subtitle}`}
        >
          <BrandMark size={30} />
          {!collapsed ? (
            <div className="min-w-0">
              <div className="truncate text-sm font-semibold tracking-tight text-forest">
                {SITE_CONFIG.name}
              </div>
              <div className="truncate text-[11px] font-medium text-primary">
                {SITE_CONFIG.subtitle}
              </div>
            </div>
          ) : null}
        </Link>
      </div>

      {/* Grouped navigation */}
      <nav
        aria-label="Main navigation"
        className="flex-1 overflow-y-auto px-3 py-2.5"
      >
        <div className="space-y-3">
          {NAV_GROUPS.map((group) => {
            if (group.id === "curation" && !isStaff) {
              return null;
            }
            return (
              <div key={group.id}>
                {!collapsed ? (
                  <h2 className="mb-1 px-3 text-[10px] font-semibold uppercase tracking-[0.08em] text-foreground/55">
                    {group.label}
                  </h2>
                ) : (
                  <div
                    className="mx-auto mb-1.5 h-px w-6 bg-border"
                    aria-hidden="true"
                  />
                )}
                <ul className="space-y-0.5">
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
                          aria-current={isActive ? "page" : undefined}
                          title={collapsed ? item.label : undefined}
                          className={cn(
                            "group flex items-center gap-2.5 rounded-lg px-3 py-1.5 text-[13px] font-medium transition-colors",
                            collapsed && "justify-center px-0",
                            isActive
                              ? "bg-light-green text-forest"
                              : "text-foreground/80 hover:bg-background hover:text-forest"
                          )}
                        >
                          <NavIcon
                            name={item.icon}
                            className={cn(
                              "h-[18px] w-[18px] shrink-0 transition-colors",
                              isActive
                                ? "text-primary"
                                : "text-foreground/55 group-hover:text-primary"
                            )}
                          />
                          {!collapsed ? (
                            <>
                              <span className="min-w-0 flex-1 truncate">
                                {item.label}
                              </span>
                              {isLocked ? (
                                <Lock
                                  className="h-3 w-3 shrink-0 text-foreground/40"
                                  aria-label="Account required"
                                />
                              ) : null}
                            </>
                          ) : (
                            <span className="sr-only">{item.label}</span>
                          )}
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

      {/* Footer account & collapse toggle */}
      <div className="shrink-0 space-y-1.5 border-t border-border p-2.5">
        {!collapsed ? (
          session ? (
            <div className="rounded-lg border border-border bg-background p-2">
              <Link
                href="/account"
                aria-current={pathname === "/account" ? "page" : undefined}
                className="flex items-center gap-2.5 rounded-md p-1 transition-colors hover:bg-surface"
              >
                <span
                  className="flex h-7 w-7 shrink-0 items-center justify-center rounded-full border border-primary/25 bg-light-green text-[11px] font-semibold text-forest"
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
              </Link>
            </div>
          ) : (
            <div className="space-y-1.5 rounded-lg border border-border bg-background p-2">
              <Link
                href="/login"
                className="flex items-center justify-center gap-1.5 rounded-md border border-border bg-surface px-2.5 py-1.5 text-[11px] font-medium text-forest transition-colors hover:bg-light-green/50"
              >
                <LogIn className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
                Sign In
              </Link>
              <div className="grid grid-cols-2 gap-1.5">
                <Link
                  href="/signup"
                  className="flex items-center justify-center gap-1 rounded-md bg-primary px-2 py-1.5 text-[11px] font-medium text-white transition-colors hover:bg-forest"
                >
                  <UserPlus className="h-3 w-3" aria-hidden="true" />
                  Sign Up
                </Link>
                <Link
                  href="/admin-login"
                  className="flex items-center justify-center gap-1 rounded-md border border-border bg-surface px-2 py-1.5 text-[11px] font-medium text-forest transition-colors hover:bg-light-green/50"
                >
                  <Shield className="h-3 w-3 text-primary" aria-hidden="true" />
                  Admin
                </Link>
              </div>
            </div>
          )
        ) : (
          <Link
            href={session ? "/account" : "/login"}
            title={session ? session.displayName : "Sign In"}
            aria-label={session ? "Account profile" : "Sign In"}
            className="mx-auto flex h-9 w-9 items-center justify-center rounded-full border border-primary/25 bg-light-green text-xs font-semibold text-forest transition-colors hover:border-primary/50"
          >
            {session ? session.initials : <LogIn className="h-4 w-4 text-primary" />}
          </Link>
        )}

        <button
          type="button"
          onClick={onToggleCollapse}
          aria-expanded={!collapsed}
          aria-label={collapsed ? "Expand sidebar" : "Collapse sidebar"}
          title={collapsed ? "Expand sidebar" : "Collapse sidebar"}
          className={cn(
            "flex w-full items-center gap-2.5 rounded-lg border border-border bg-surface px-3 py-2 text-xs font-medium text-foreground/80 transition-colors hover:bg-background hover:text-forest",
            collapsed && "justify-center px-0"
          )}
        >
          {collapsed ? (
            <PanelLeftOpen className="h-4 w-4 text-primary" aria-hidden="true" />
          ) : (
            <>
              <PanelLeftClose
                className="h-4 w-4 shrink-0 text-primary"
                aria-hidden="true"
              />
              <span>Collapse sidebar</span>
            </>
          )}
        </button>
      </div>
    </aside>
  );
}
