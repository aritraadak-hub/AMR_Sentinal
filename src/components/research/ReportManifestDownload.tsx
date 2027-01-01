"use client";

import { Download } from "lucide-react";

interface ReportManifestDownloadProps {
  filename: string;
  manifest: Record<string, unknown>;
}

export function ReportManifestDownload({
  filename,
  manifest,
}: ReportManifestDownloadProps) {
  function handleDownload() {
    const json = JSON.stringify(manifest, null, 2);
    const blob = new Blob([json], { type: "application/json;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const anchor = document.createElement("a");
    anchor.href = url;
    anchor.download = filename;
    document.body.appendChild(anchor);
    anchor.click();
    anchor.remove();
    URL.revokeObjectURL(url);
  }

  return (
    <button
      type="button"
      onClick={handleDownload}
      className="inline-flex h-9 items-center gap-2 rounded-lg border border-border bg-surface px-3.5 text-xs font-medium text-forest transition-colors hover:bg-light-green/60"
    >
      <Download className="h-3.5 w-3.5 text-primary" aria-hidden="true" />
      Download JSON Manifest
    </button>
  );
}
