import {
  BookOpen,
  ClipboardCheck,
  Database,
  FileCheck2,
  Globe,
  Home,
  Info,
  LayoutDashboard,
  LogIn,
  Microscope,
  Pill,
  Shield,
  Table2,
  TrendingUp,
  User,
} from "lucide-react";
import type { NavIconKey } from "@/config/navigation";

interface NavIconProps {
  name: NavIconKey;
  className?: string;
}

export function NavIcon({ name, className }: NavIconProps) {
  switch (name) {
    case "home":
      return <Home className={className} aria-hidden="true" />;
    case "layout-dashboard":
      return <LayoutDashboard className={className} aria-hidden="true" />;
    case "globe":
      return <Globe className={className} aria-hidden="true" />;
    case "table":
      return <Table2 className={className} aria-hidden="true" />;
    case "trending-up":
      return <TrendingUp className={className} aria-hidden="true" />;
    case "database":
      return <Database className={className} aria-hidden="true" />;
    case "book-open":
      return <BookOpen className={className} aria-hidden="true" />;
    case "microscope":
      return <Microscope className={className} aria-hidden="true" />;
    case "pill":
      return <Pill className={className} aria-hidden="true" />;
    case "file-check":
      return <FileCheck2 className={className} aria-hidden="true" />;
    case "info":
      return <Info className={className} aria-hidden="true" />;
    case "clipboard-check":
      return <ClipboardCheck className={className} aria-hidden="true" />;
    case "user":
      return <User className={className} aria-hidden="true" />;
    case "log-in":
      return <LogIn className={className} aria-hidden="true" />;
    case "shield":
      return <Shield className={className} aria-hidden="true" />;
  }
}
