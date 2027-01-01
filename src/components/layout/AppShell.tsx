"use client";

import { useRef, useState, type ReactNode } from "react";
import { usePathname } from "next/navigation";
import { AppHeader } from "@/components/layout/AppHeader";
import { AppSidebar } from "@/components/layout/AppSidebar";
import { MobileNavigation } from "@/components/layout/MobileNavigation";
import { SITE_CONFIG } from "@/config/site";
import { AuthSessionProvider } from "@/lib/auth/auth-context";
import type { SessionSummary } from "@/lib/auth/session-types";

interface AppShellProps {
  initialSession: SessionSummary | null;
  children: ReactNode;
}

const STANDALONE_AUTH_PATHS = new Set(["/login", "/signup", "/admin-login"]);

export function AppShell({ initialSession, children }: AppShellProps) {
  const pathname = usePathname();
  const [sidebarCollapsed, setSidebarCollapsed] = useState(false);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const mobileMenuButtonRef = useRef<HTMLButtonElement>(null);

  if (STANDALONE_AUTH_PATHS.has(pathname)) {
    return (
      <AuthSessionProvider session={initialSession}>
        <div className="flex min-h-screen w-full flex-col overflow-x-clip bg-background text-foreground">
          <a
            href="#main-content"
            className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-[60] focus:rounded-lg focus:bg-primary focus:px-4 focus:py-2 focus:text-sm focus:font-medium focus:text-white focus:shadow-md"
          >
            Skip to main content
          </a>
          <main id="main-content" className="flex flex-1 flex-col">
            {children}
          </main>
          <footer className="mt-auto border-t border-border bg-surface px-4 py-4 sm:px-6 lg:px-8">
            <div className="mx-auto flex w-full max-w-7xl flex-col gap-2 text-xs text-foreground/65 sm:flex-row sm:items-center sm:justify-between">
              <p>
                <span className="font-semibold text-forest">
                  {SITE_CONFIG.name}
                </span>{" "}
                — {SITE_CONFIG.fullName}
              </p>
              <p>
                {pathname === "/admin-login"
                  ? "Restricted Administrator & Curator Authentication"
                  : "Secure Account Access · Supabase Auth"}
              </p>
            </div>
          </footer>
        </div>
      </AuthSessionProvider>
    );
  }

  return (
    <AuthSessionProvider session={initialSession}>
      <div className="flex min-h-screen w-full overflow-x-clip bg-background text-foreground">
        <a
          href="#main-content"
          className="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-[60] focus:rounded-lg focus:bg-primary focus:px-4 focus:py-2 focus:text-sm focus:font-medium focus:text-white focus:shadow-md"
        >
          Skip to main content
        </a>

        <AppSidebar
          collapsed={sidebarCollapsed}
          onToggleCollapse={() => setSidebarCollapsed((prev) => !prev)}
        />

        <MobileNavigation
          open={mobileMenuOpen}
          onClose={() => setMobileMenuOpen(false)}
          returnFocusRef={mobileMenuButtonRef}
        />

        <div className="flex min-w-0 flex-1 flex-col">
          <AppHeader
            onOpenMobileMenu={() => setMobileMenuOpen(true)}
            mobileMenuOpen={mobileMenuOpen}
            mobileMenuButtonRef={mobileMenuButtonRef}
          />

          <main
            id="main-content"
            className="mx-auto w-full max-w-7xl flex-1 px-4 py-6 sm:px-6 lg:px-8 lg:py-8"
          >
            {children}
          </main>

          <footer className="mt-auto border-t border-border bg-surface px-4 py-4 sm:px-6 lg:px-8">
            <div className="mx-auto flex w-full max-w-7xl flex-col gap-2 text-xs text-foreground/65 sm:flex-row sm:items-center sm:justify-between">
              <p>
                <span className="font-semibold text-forest">
                  {SITE_CONFIG.name}
                </span>{" "}
                — {SITE_CONFIG.fullName}
              </p>
              <p>{SITE_CONFIG.phase.label}</p>
            </div>
          </footer>
        </div>
      </div>
    </AuthSessionProvider>
  );
}
