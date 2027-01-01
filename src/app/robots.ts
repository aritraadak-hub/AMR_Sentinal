import type { MetadataRoute } from "next";

const SITE_URL =
  process.env.NEXT_PUBLIC_SITE_URL?.replace(/\/$/, "") ||
  "https://amr-sentinel.vercel.app";

export default function robots(): MetadataRoute.Robots {
  return {
    rules: [
      {
        userAgent: "*",
        allow: ["/", "/about", "/methodology"],
        disallow: [
          "/api/",
          "/auth/",
          "/login",
          "/signup",
          "/admin-login",
          "/account",
          "/review",
          "/dashboard",
          "/explorer",
          "/trends",
          "/map",
          "/datasets",
          "/research",
          "/organisms",
          "/antibiotics",
        ],
      },
    ],
    sitemap: `${SITE_URL}/sitemap.xml`,
  };
}
