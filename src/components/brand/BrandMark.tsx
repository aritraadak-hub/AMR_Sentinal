import { cn } from "@/lib/cn";

interface BrandMarkProps {
  className?: string;
  size?: number;
}

/**
 * Original minimal scientific mark combining a restrained shield silhouette
 * with a surveillance reticle and sentinel core node.
 */
export function BrandMark({ className, size = 32 }: BrandMarkProps) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 32 32"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
      className={cn("shrink-0", className)}
    >
      {/* Shield contour */}
      <path
        d="M16 2.5L26.5 6.8V15.4C26.5 21.8 22.1 26.8 16 29.5C9.9 26.8 5.5 21.8 5.5 15.4V6.8L16 2.5Z"
        fill="#FFFFFF"
        stroke="#14532D"
        strokeWidth="1.75"
        strokeLinejoin="round"
      />
      {/* Subtle light-green inner field */}
      <path
        d="M16 5.2L23.9 8.4V15.2C23.9 20.1 20.6 24 16 26.3C11.4 24 8.1 20.1 8.1 15.2V8.4L16 5.2Z"
        fill="#DCFCE7"
      />
      {/* Surveillance reticle ring */}
      <circle
        cx="16"
        cy="15.2"
        r="5.1"
        stroke="#15803D"
        strokeWidth="1.5"
      />
      {/* Crosshair ticks */}
      <path
        d="M16 8.3V10.6M16 19.8V22.1M9.1 15.2H11.4M20.6 15.2H22.9"
        stroke="#15803D"
        strokeWidth="1.4"
        strokeLinecap="round"
      />
      {/* Sentinel core node */}
      <circle cx="16" cy="15.2" r="2.2" fill="#16A34A" />
    </svg>
  );
}
