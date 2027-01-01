"use client";

import { createContext, useContext, type ReactNode } from "react";
import type { SessionSummary } from "@/lib/auth/session-types";

const AuthSessionContext = createContext<SessionSummary | null>(null);

export function AuthSessionProvider({
  session,
  children,
}: {
  session: SessionSummary | null;
  children: ReactNode;
}) {
  return (
    <AuthSessionContext.Provider value={session}>
      {children}
    </AuthSessionContext.Provider>
  );
}

export function useAuthSession(): SessionSummary | null {
  return useContext(AuthSessionContext);
}
