import type { MetadataRoute } from "next";

const SITE_URL =
  process.env.NEXT_PUBLIC_SITE_URL?.replace(/\/$/, "") ||
  "https://amr-sentinel.vercel.app";

const PUBLIC_ROUTES = [
  "/",
  "/dashboard",
  "/map",
  "/explorer",
  "/trends",
  "/datasets",
  "/research",
  "/organisms",
  "/antibiotics",
  "/methodology",
  "/about",
] as const;

export default function sitemap(): MetadataRoute.Sitemap {
  const lastModified = new Date("2026-12-31T00:00:00.000Z");

  return PUBLIC_ROUTES.map((route) => ({
    url: `${SITE_URL}${route === "/" ? "" : route}`,
    lastModified,
    changeFrequency: route === "/" || route === "/methodology" ? "monthly" : "weekly",
    priority: route === "/" ? 1 : route === "/dashboard" ? 0.9 : 0.7,
  }));
}
