import { Suspense } from "react";
import type { Metadata } from "next";
import Link from "next/link";
import { ArrowLeft, Shield } from "lucide-react";
import { AdminLoginForm } from "@/components/auth/AdminLoginForm";
import { BrandMark } from "@/components/brand/BrandMark";
import { SITE_CONFIG } from "@/config/site";

export const metadata: Metadata = {
  title: "Admin Sign In",
  description:
    "Restricted administrator and curator authentication portal for AMR Sentinel governance.",
};

export default function AdminLoginPage() {
  return (
    <div className="flex min-h-[calc(100vh-4rem)] w-full flex-col items-center justify-center px-4 py-10 sm:px-6">
      <div className="w-full max-w-[448px] space-y-6">
        <div className="flex flex-col items-center text-center">
          <Link
            href="/"
            className="inline-flex items-center gap-3 rounded-lg px-2 py-1"
            aria-label={`${SITE_CONFIG.name} — Return to overview`}
          >
            <BrandMark size={36} />
            <div className="text-left">
              <div className="flex items-center gap-1.5 text-base font-semibold tracking-tight text-forest">
                <span>{SITE_CONFIG.name}</span>
                <Shield className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
              </div>
              <div className="text-[11px] font-medium text-primary">
                Administration Portal
              </div>
            </div>
          </Link>
        </div>

        <div className="rounded-xl border-2 border-forest/20 bg-surface p-6 shadow-[0_4px_16px_-4px_rgba(20,83,45,0.08)] sm:p-8">
          <Suspense
            fallback={
              <div className="py-8 text-center text-xs text-foreground/60">
                Loading administrator portal...
              </div>
            }
          >
            <AdminLoginForm />
          </Suspense>
        </div>

        <div className="flex items-center justify-center text-xs text-foreground/70">
          <Link
            href="/"
            className="inline-flex items-center gap-1.5 font-medium text-primary hover:text-forest"
          >
            <ArrowLeft className="h-3.5 w-3.5" aria-hidden="true" />
            Return to surveillance overview
          </Link>
        </div>
      </div>
    </div>
  );
}
