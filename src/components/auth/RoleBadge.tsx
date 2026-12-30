import { Eye, FlaskConical, ShieldCheck, UserCheck } from "lucide-react";
import type { UserRole } from "@/lib/mock/auth-preview";
import { cn } from "@/lib/cn";

interface RoleBadgeProps {
  role: UserRole;
  className?: string;
}

const ROLE_META: Record<
  UserRole,
  { label: string; classes: string; icon: "viewer" | "researcher" | "curator" | "admin" }
> = {
  viewer: {
    label: "Viewer",
    classes: "border-border bg-background text-foreground/80",
    icon: "viewer",
  },
  researcher: {
    label: "Researcher",
    classes: "border-border bg-light-green/60 text-forest",
    icon: "researcher",
  },
  curator: {
    label: "Curator",
    classes: "border-primary/30 bg-light-green text-forest",
    icon: "curator",
  },
  admin: {
    label: "Admin",
    classes: "border-forest/35 bg-forest text-white",
    icon: "admin",
  },
};

export function RoleBadge({ role, className }: RoleBadgeProps) {
  const meta = ROLE_META[role];

  return (
    <span
      className={cn(
        "inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-xs font-medium whitespace-nowrap",
        meta.classes,
        className
      )}
    >
      {meta.icon === "viewer" ? (
        <Eye className="h-3 w-3 shrink-0" aria-hidden="true" />
      ) : meta.icon === "researcher" ? (
        <FlaskConical className="h-3 w-3 shrink-0" aria-hidden="true" />
      ) : meta.icon === "curator" ? (
        <UserCheck className="h-3 w-3 shrink-0" aria-hidden="true" />
      ) : (
        <ShieldCheck className="h-3 w-3 shrink-0" aria-hidden="true" />
      )}
      <span>{meta.label}</span>
    </span>
  );
}
