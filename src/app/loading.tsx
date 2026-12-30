import { LoadingState } from "@/components/ui/LoadingState";

export default function Loading() {
  return (
    <div className="space-y-6">
      <LoadingState label="Loading AMR Sentinel view..." rows={4} />
    </div>
  );
}
