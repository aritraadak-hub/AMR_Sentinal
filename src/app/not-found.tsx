import Link from "next/link";
import { ArrowLeft, FileSearch } from "lucide-react";
import { EmptyState } from "@/components/ui/EmptyState";

export default function NotFound() {
  return (
    <div className="py-10">
      <EmptyState
        icon={<FileSearch className="h-6 w-6" />}
        statusLabel="404 — Not Found"
        title="The requested page could not be found"
        description="The address you entered does not match a route in the AMR Sentinel platform. Use the sidebar navigation or return to the overview page."
        action={
          <Link
            href="/"
            className="inline-flex items-center gap-2 rounded-lg bg-primary px-4 py-2 text-sm font-medium text-white transition-colors hover:bg-forest"
          >
            <ArrowLeft className="h-4 w-4" aria-hidden="true" />
            Return to Overview
          </Link>
        }
      />
    </div>
  );
}
