import type { Metadata } from "next";
import { MapWorkspace } from "@/components/map/MapWorkspace";
import { PageHeader } from "@/components/ui/PageHeader";

export const metadata: Metadata = {
  title: "Resistance Map (Offline Preview)",
  description:
    "Offline geographic filter, R/S/I/NS measurement selector, colour legend, and verified-data empty state for AMR Sentinel.",
};

export default function MapPage() {
  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Surveillance"
        badge="Synthetic Demo / Offline"
        title="Resistance Map"
        description="Filter regional aggregates across isolated R, S, I, and NS modes with an explicit colour legend and honest empty state when verified data is unavailable."
      />

      <MapWorkspace />
    </div>
  );
}
