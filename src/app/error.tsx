"use client";

import { ErrorState } from "@/components/ui/ErrorState";

interface ErrorPageProps {
  error: Error & { digest?: string };
  reset: () => void;
}

export default function ErrorPage({ error, reset }: ErrorPageProps) {
  return (
    <div className="py-6">
      <ErrorState
        title="An error occurred while loading this page"
        description={
          error.digest
            ? `Reference ID: ${error.digest}. Please try reloading this view.`
            : "An unexpected rendering error occurred. Please try reloading this view."
        }
        onRetry={reset}
      />
    </div>
  );
}
