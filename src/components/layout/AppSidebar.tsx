"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { LogIn, PanelLeftClose, PanelLeftOpen } from "lucide-react";
import { RoleBadge } from "@/components/auth/RoleBadge";
import { BrandMark } from "@/components/brand/BrandMark";
import { NavIcon } from "@/components/layout/NavIcon";
import { NAV_GROUPS } from "@/config/navigation";
import { SITE_CONFIG } from "@/config/site";
import { MOCK_CURRENT_USER } from "@/lib/mock/auth-preview";
import { cn } from "@/lib/cn";

interface AppSidebarProps {
  collapsed: boolean;
  onToggleCollapse: () => void;
}

export function AppSidebar({ collapsed, onToggleCollapse }: AppSidebarProps) {
  const pathname = usePathname();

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
          {NAV_GROUPS.map((group) => (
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
                          <span className="truncate">{item.label}</span>
                        ) : (
                          <span className="sr-only">{item.label}</span>
                        )}
                      </Link>
                    </li>
                  );
                })}
              </ul>
            </div>
          ))}
        </div>
      </nav>

      {/* Footer account preview & collapse toggle */}
      <div className="shrink-0 space-y-1.5 border-t border-border p-2.5">
        {!collapsed ? (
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
                {MOCK_CURRENT_USER.initials}
              </span>
              <div className="min-w-0 flex-1">
                <p className="truncate text-xs font-semibold text-forest">
                  {MOCK_CURRENT_USER.displayName}
                </p>
                <div className="mt-0.5 flex items-center gap-1.5">
                  <RoleBadge
                    role={MOCK_CURRENT_USER.roles[0] ?? "researcher"}
                    className="px-1.5 py-0 text-[10px]"
                  />
                  <span className="font-mono text-[9px] text-foreground/55">
                    MOCK
                  </span>
                </div>
              </div>
            </Link>
            <Link
              href="/login"
              className="mt-2 flex items-center justify-center gap-1.5 rounded-md border border-border bg-surface px-2.5 py-1.5 text-[11px] font-medium text-forest transition-colors hover:bg-light-green/50"
            >
              <LogIn className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              Login Page Preview
            </Link>
          </div>
        ) : (
          <Link
            href="/account"
            title={`${MOCK_CURRENT_USER.displayName} (Mock)`}
            aria-label="Account profile preview"
            aria-current={pathname === "/account" ? "page" : undefined}
            className="mx-auto flex h-9 w-9 items-center justify-center rounded-full border border-primary/25 bg-light-green text-xs font-semibold text-forest transition-colors hover:border-primary/50"
          >
            {MOCK_CURRENT_USER.initials}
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
