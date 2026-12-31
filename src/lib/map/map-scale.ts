/**
 * Pure colour-scale legend and region filtering helpers for the offline
 * Resistance Map (/map).
 *
 * Scientific integrity rules:
 * - Missing, null, zero-denominator, NaN, Infinity, or out-of-range values
 *   ALWAYS map to the explicit `no_data` swatch — never coerced to 0%.
 * - Each measurement mode (R, S, I, NS) uses a distinct polarity-appropriate
 *   sequential scale so % S is never visually confused with % R.
 */

import type {
  CategoryAggregate,
  MeasureType,
} from "@/lib/dashboard/aggregation";

export interface MapLegendBand {
  id: string;
  label: string;
  minInclusive: number | null;
  maxExclusive: number | null;
  swatchClass: string;
  tileClass: string;
}

const NO_DATA_BAND: MapLegendBand = {
  id: "no_data",
  label: "No / Null data (—)",
  minInclusive: null,
  maxExclusive: null,
  swatchClass: "border-border bg-background",
  tileClass: "border-dashed border-border bg-background/60 text-foreground/70",
};

const BAND_PALETTES: Record<MeasureType, readonly [string, string, string, string, string]> = {
  resistant: [
    "bg-rose-50 border-rose-200",
    "bg-rose-100 border-rose-300",
    "bg-rose-200 border-rose-400",
    "bg-rose-300 border-rose-500",
    "bg-rose-400 border-rose-600",
  ],
  susceptible: [
    "bg-emerald-50 border-emerald-200",
    "bg-emerald-100 border-emerald-300",
    "bg-emerald-200 border-emerald-400",
    "bg-emerald-300 border-emerald-500",
    "bg-emerald-400 border-emerald-600",
  ],
  intermediate: [
    "bg-amber-50 border-amber-200",
    "bg-amber-100 border-amber-300",
    "bg-amber-200 border-amber-400",
    "bg-amber-300 border-amber-500",
    "bg-amber-400 border-amber-600",
  ],
  non_susceptible: [
    "bg-orange-50 border-orange-200",
    "bg-orange-100 border-orange-300",
    "bg-orange-200 border-orange-400",
    "bg-orange-300 border-orange-500",
    "bg-orange-400 border-orange-600",
  ],
};

const BAND_RANGES: ReadonlyArray<{
  id: string;
  label: string;
  minInclusive: number;
  maxExclusive: number;
}> = [
  { id: "b1", label: "0–19.9%", minInclusive: 0, maxExclusive: 20 },
  { id: "b2", label: "20–39.9%", minInclusive: 20, maxExclusive: 40 },
  { id: "b3", label: "40–59.9%", minInclusive: 40, maxExclusive: 60 },
  { id: "b4", label: "60–79.9%", minInclusive: 60, maxExclusive: 80 },
  { id: "b5", label: "80–100%", minInclusive: 80, maxExclusive: 100.0001 },
];

export function getMapColorBands(measureType: MeasureType): MapLegendBand[] {
  const palette = BAND_PALETTES[measureType];
  const bands: MapLegendBand[] = BAND_RANGES.map((range, index) => {
    const classes = palette[index] ?? palette[0];
    return {
      ...range,
      swatchClass: classes,
      tileClass: `${classes} text-forest`,
    };
  });
  return [...bands, NO_DATA_BAND];
}

export function getMapBandForPercentage(
  pct: number | null | undefined,
  measureType: MeasureType
): MapLegendBand {
  if (
    pct === null ||
    pct === undefined ||
    !Number.isFinite(pct) ||
    pct < 0 ||
    pct > 100
  ) {
    return NO_DATA_BAND;
  }

  const bands = getMapColorBands(measureType);
  for (const band of bands) {
    if (
      band.minInclusive !== null &&
      band.maxExclusive !== null &&
      pct >= band.minInclusive &&
      pct < band.maxExclusive
    ) {
      return band;
    }
  }
  return NO_DATA_BAND;
}

export function filterMapRegions(
  regions: readonly CategoryAggregate[],
  selectedRegion: string
): CategoryAggregate[] {
  if (!selectedRegion) return [...regions];
  return regions.filter((entry) => entry.label === selectedRegion);
}
