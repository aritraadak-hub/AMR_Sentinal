import type { Metadata } from "next";
import Link from "next/link";
import { ArrowLeft } from "lucide-react";
import { LoginForm } from "@/components/auth/LoginForm";
import { BrandMark } from "@/components/brand/BrandMark";
import { SITE_CONFIG } from "@/config/site";

export const metadata: Metadata = {
  title: "Sign In (UI Preview)",
  description:
    "Presentation-only sign-in interface preview for AMR Sentinel. No live authentication is active.",
};

export default function LoginPage() {
  return (
    <div className="flex min-h-[calc(100vh-4rem)] w-full flex-col items-center justify-center px-4 py-10 sm:px-6">
      <div className="w-full max-w-[432px] space-y-6">
        {/* Brand header */}
        <div className="flex flex-col items-center text-center">
          <Link
            href="/"
            className="inline-flex items-center gap-3 rounded-lg px-2 py-1"
            aria-label={`${SITE_CONFIG.name} — Return to overview`}
          >
            <BrandMark size={36} />
            <div className="text-left">
              <div className="text-base font-semibold tracking-tight text-forest">
                {SITE_CONFIG.name}
              </div>
              <div className="text-[11px] font-medium text-primary">
                {SITE_CONFIG.subtitle}
              </div>
            </div>
          </Link>
          <p className="mt-2 max-w-sm text-xs leading-relaxed text-foreground/65">
            {SITE_CONFIG.fullName}
          </p>
        </div>

        {/* Focused sign-in card */}
        <div className="rounded-xl border border-border bg-surface p-6 shadow-[0_1px_2px_0_rgba(20,83,45,0.04)] sm:p-8">
          <LoginForm />
        </div>

        {/* Return navigation */}
        <div className="flex flex-wrap items-center justify-center gap-4 text-xs text-foreground/70">
          <Link
            href="/"
            className="inline-flex items-center gap-1.5 font-medium text-primary hover:text-forest"
          >
            <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" />
            Return to platform
          </Link>
          <span aria-hidden="true" className="hidden text-border sm:inline">
            |
          </span>
          <Link href="/account" className="hover:text-forest">
            Account preview
          </Link>
          <Link href="/review" className="hover:text-forest">
            Review preview
          </Link>
        </div>
      </div>
    </div>
  );
}
