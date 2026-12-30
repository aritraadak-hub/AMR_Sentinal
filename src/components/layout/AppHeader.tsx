"use client";

import type { RefObject } from "react";
import { usePathname } from "next/navigation";
import { Menu } from "lucide-react";
import { UserMenu } from "@/components/auth/UserMenu";
import { Breadcrumbs } from "@/components/ui/Breadcrumbs";
import {
  getBreadcrumbsForPathname,
  getNavItemByPathname,
} from "@/config/navigation";
import { SITE_CONFIG } from "@/config/site";

interface AppHeaderProps {
  onOpenMobileMenu: () => void;
  mobileMenuOpen: boolean;
  mobileMenuButtonRef: RefObject<HTMLButtonElement | null>;
}

export function AppHeader({
  onOpenMobileMenu,
  mobileMenuOpen,
  mobileMenuButtonRef,
}: AppHeaderProps) {
  const pathname = usePathname();
  const currentItem = getNavItemByPathname(pathname);
  const breadcrumbs = getBreadcrumbsForPathname(pathname);

  return (
    <header className="sticky top-0 z-30 flex h-16 shrink-0 items-center justify-between gap-4 border-b border-border bg-surface px-4 sm:px-6 lg:px-8">
      <div className="flex min-w-0 items-center gap-3">
        <button
          ref={mobileMenuButtonRef}
          type="button"
          onClick={onOpenMobileMenu}
          aria-expanded={mobileMenuOpen}
          aria-controls="mobile-navigation-drawer"
          aria-label="Open navigation menu"
          className="inline-flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border border-border bg-surface text-forest transition-colors hover:bg-background lg:hidden"
        >
          <Menu className="h-5 w-5" aria-hidden="true" />
        </button>

        <div className="min-w-0">
          <p className="truncate text-sm font-semibold tracking-tight text-forest sm:text-base">
            {currentItem.label}
          </p>
          <Breadcrumbs items={breadcrumbs} className="hidden sm:block" />
        </div>
      </div>

      <div className="flex shrink-0 items-center gap-2">
        <span className="hidden items-center gap-1.5 rounded-full border border-border bg-light-green px-2.5 py-1 text-xs font-medium text-forest sm:inline-flex">
          <span
            className="h-1.5 w-1.5 rounded-full bg-emerald"
            aria-hidden="true"
          />
          <span>{SITE_CONFIG.phase.statusBadge}</span>
        </span>
        <UserMenu />
      </div>
    </header>
  );
}
