"use client";

import { useState } from "react";
import type { MeasureType, TrendSeries } from "@/lib/dashboard/aggregation";
import { MEASURE_MODE_META } from "@/lib/dashboard/aggregation";
import { cn } from "@/lib/cn";

interface ResistanceTrendChartProps {
  measureType: MeasureType;
  series: TrendSeries[];
  hiddenSeriesIds: string[];
  onToggleSeries: (id: string) => void;
  caption: string;
}

interface ActivePointState {
  seriesId: string;
  seriesLabel: string;
  measureType: MeasureType;
  year: number;
  pct: number;
  astCount: number;
  numeratorCount: number;
  smallSampleRows: number;
  color: string;
}

const CHART_WIDTH = 720;
const CHART_HEIGHT = 280;
const PAD_LEFT = 48;
const PAD_RIGHT = 24;
const PAD_TOP = 20;
const PAD_BOTTOM = 42;
const PLOT_W = CHART_WIDTH - PAD_LEFT - PAD_RIGHT;
const PLOT_H = CHART_HEIGHT - PAD_TOP - PAD_BOTTOM;
const Y_TICKS = [0, 25, 50, 75, 100];

/**
 * Zero-dependency, responsive SVG multi-series trend chart for isolated
 * R, S, I, and NS measurement modes.
 */
export function ResistanceTrendChart({
  measureType,
  series,
  hiddenSeriesIds,
  onToggleSeries,
  caption,
}: ResistanceTrendChartProps) {
  const [activePoint, setActivePoint] = useState<ActivePointState | null>(null);
  const modeMeta = MEASURE_MODE_META[measureType];

  const visibleSeries = series.filter((s) => !hiddenSeriesIds.includes(s.id));
  const years = Array.from(
    new Set(series.flatMap((s) => s.points.map((p) => p.year)))
  ).sort((a, b) => a - b);

  // Instant stale-readout guard across measure mode, filter, or legend changes
  const validatedActivePoint: ActivePointState | null = (() => {
    if (!activePoint || activePoint.measureType !== measureType) return null;
    const matchedSeries = visibleSeries.find(
      (item) => item.id === activePoint.seriesId
    );
    if (!matchedSeries) return null;
    const matchedPoint = matchedSeries.points.find(
      (pt) =>
        pt.year === activePoint.year &&
        pt.pct !== null &&
        pt.pct === activePoint.pct &&
        pt.astCount === activePoint.astCount
    );
    return matchedPoint ? activePoint : null;
  })();

  function getX(year: number): number {
    if (years.length <= 1) return PAD_LEFT + PLOT_W / 2;
    const minY = years[0] ?? year;
    const maxY = years[years.length - 1] ?? year;
    if (maxY === minY) return PAD_LEFT + PLOT_W / 2;
    return PAD_LEFT + ((year - minY) / (maxY - minY)) * PLOT_W;
  }

  function getY(pct: number): number {
    const clamped = Math.max(0, Math.min(100, pct));
    return PAD_TOP + PLOT_H - (clamped / 100) * PLOT_H;
  }

  function buildPathSegments(points: TrendSeries["points"]): string[] {
    const sorted = [...points].sort((a, b) => a.year - b.year);
    const segments: string[] = [];
    let current: string[] = [];
    let prevYear: number | null = null;

    for (const pt of sorted) {
      if (pt.pct === null) {
        if (current.length > 1) segments.push(current.join(" "));
        current = [];
        prevYear = null;
        continue;
      }
      if (prevYear !== null && pt.year - prevYear > 1) {
        if (current.length > 1) segments.push(current.join(" "));
        current = [];
      }
      const cmd = current.length === 0 ? "M" : "L";
      current.push(`${cmd} ${getX(pt.year).toFixed(1)} ${getY(pt.pct).toFixed(1)}`);
      prevYear = pt.year;
    }

    if (current.length > 1) segments.push(current.join(" "));
    return segments;
  }

  return (
    <figure className="relative space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div
          className="flex flex-wrap items-center gap-2"
          role="group"
          aria-label={`Toggle ${modeMeta.label} trend series visibility`}
        >
          {series.map((item) => {
            const isHidden = hiddenSeriesIds.includes(item.id);
            return (
              <button
                key={item.id}
                type="button"
                aria-pressed={!isHidden}
                disabled={series.length <= 1}
                onClick={() => {
                  onToggleSeries(item.id);
                  setActivePoint(null);
                }}
                className={cn(
                  "inline-flex items-center gap-2 rounded-full border px-3 py-1 text-xs font-medium transition-colors disabled:cursor-default disabled:opacity-90",
                  isHidden
                    ? "border-border bg-background text-foreground/45 line-through"
                    : "border-border bg-surface text-forest hover:bg-light-green/50"
                )}
              >
                <span
                  className="h-2.5 w-2.5 shrink-0 rounded-full"
                  style={{
                    backgroundColor: isHidden ? "#D9E7DD" : item.color,
                  }}
                  aria-hidden="true"
                />
                <span>{item.label}</span>
              </button>
            );
          })}
        </div>

        <div
          className="min-h-[26px] text-xs text-foreground/75 tabular-nums"
          role="status"
          aria-live="polite"
        >
          {validatedActivePoint ? (
            <span className="inline-flex flex-wrap items-center gap-1.5 rounded-md border border-border bg-background px-2.5 py-1">
              <span
                className="h-2 w-2 rounded-full"
                style={{ backgroundColor: validatedActivePoint.color }}
                aria-hidden="true"
              />
              <span className="font-semibold text-forest">
                {validatedActivePoint.seriesLabel}
              </span>
              <span>· {validatedActivePoint.year}</span>
              <span className="font-mono font-semibold text-forest">
                {validatedActivePoint.pct.toFixed(1)}% {modeMeta.shortCode}
              </span>
              <span className="text-foreground/60">
                ({validatedActivePoint.numeratorCount.toLocaleString("en-US")}/
                {validatedActivePoint.astCount.toLocaleString("en-US")} ASTs)
              </span>
              {validatedActivePoint.smallSampleRows > 0 ? (
                <span className="rounded border border-amber-300 bg-amber-50 px-1 py-0.5 font-sans text-[10px] font-medium text-amber-900">
                  n&lt;30
                </span>
              ) : null}
            </span>
          ) : (
            <span className="text-foreground/55">
              Hover or focus a {modeMeta.shortCode} point to inspect values
            </span>
          )}
        </div>
      </div>

      <div className="w-full overflow-x-auto rounded-lg border border-border bg-background/35 p-2 sm:p-3">
        <svg
          viewBox={`0 0 ${CHART_WIDTH} ${CHART_HEIGHT}`}
          role="img"
          aria-label={caption}
          className="h-auto w-full min-w-[520px]"
        >
          {Y_TICKS.map((tick) => {
            const y = getY(tick);
            return (
              <g key={tick}>
                <line
                  x1={PAD_LEFT}
                  x2={CHART_WIDTH - PAD_RIGHT}
                  y1={y}
                  y2={y}
                  stroke="#D9E7DD"
                  strokeWidth="1"
                  strokeDasharray={tick === 0 ? undefined : "3 3"}
                />
                <text
                  x={PAD_LEFT - 10}
                  y={y + 4}
                  textAnchor="end"
                  fontSize="11"
                  fill="#17352A"
                  opacity="0.7"
                  className="tabular-nums"
                >
                  {tick}%
                </text>
              </g>
            );
          })}

          {years.map((year) => (
            <text
              key={year}
              x={getX(year)}
              y={CHART_HEIGHT - 14}
              textAnchor="middle"
              fontSize="11"
              fontWeight="500"
              fill="#17352A"
              opacity="0.8"
              className="tabular-nums"
            >
              {year}
            </text>
          ))}

          <line
            x1={PAD_LEFT}
            x2={PAD_LEFT}
            y1={PAD_TOP}
            y2={PAD_TOP + PLOT_H}
            stroke="#D9E7DD"
            strokeWidth="1.25"
          />

          {visibleSeries.map((item) => {
            const segments = buildPathSegments(item.points);
            return (
              <g key={item.id}>
                {segments.map((d, segIdx) => (
                  <path
                    key={`${item.id}-seg-${segIdx}`}
                    d={d}
                    fill="none"
                    stroke={item.color}
                    strokeWidth="2.25"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  />
                ))}
                {item.points.map((pt) => {
                  if (pt.pct === null) return null;
                  const pctValue = pt.pct;
                  const cx = getX(pt.year);
                  const cy = getY(pctValue);
                  const isActive =
                    validatedActivePoint?.seriesId === item.id &&
                    validatedActivePoint.year === pt.year;

                  return (
                    <circle
                      key={`${item.id}-${pt.year}`}
                      cx={cx}
                      cy={cy}
                      r={isActive ? 6 : 4.25}
                      fill={isActive ? item.color : "#FFFFFF"}
                      stroke={item.color}
                      strokeWidth="2.25"
                      tabIndex={0}
                      role="button"
                      aria-label={`${item.label}, ${pt.year}: ${pctValue.toFixed(
                        1
                      )}% ${modeMeta.shortCode} (${pt.numeratorCount} of ${pt.astCount} ASTs${
                        pt.smallSampleRows > 0 ? ", small sample n < 30" : ""
                      })`}
                      className="cursor-pointer outline-none focus:stroke-forest"
                      onMouseEnter={() =>
                        setActivePoint({
                          seriesId: item.id,
                          seriesLabel: item.label,
                          measureType,
                          year: pt.year,
                          pct: pctValue,
                          astCount: pt.astCount,
                          numeratorCount: pt.numeratorCount,
                          smallSampleRows: pt.smallSampleRows,
                          color: item.color,
                        })
                      }
                      onFocus={() =>
                        setActivePoint({
                          seriesId: item.id,
                          seriesLabel: item.label,
                          measureType,
                          year: pt.year,
                          pct: pctValue,
                          astCount: pt.astCount,
                          numeratorCount: pt.numeratorCount,
                          smallSampleRows: pt.smallSampleRows,
                          color: item.color,
                        })
                      }
                      onMouseLeave={() => setActivePoint(null)}
                      onBlur={() => setActivePoint(null)}
                    />
                  );
                })}
              </g>
            );
          })}
        </svg>
      </div>

      <figcaption className="text-xs leading-relaxed text-foreground/65">
        {caption}
      </figcaption>

      <div className="sr-only overflow-hidden">
        <table>
          <caption>{caption}</caption>
          <thead>
            <tr>
              <th scope="col">Series ({modeMeta.shortLabel})</th>
              {years.map((y) => (
                <th key={y} scope="col">
                  {y}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {visibleSeries.map((item) => (
              <tr key={item.id}>
                <th scope="row">{item.label}</th>
                {years.map((y) => {
                  const pt = item.points.find((p) => p.year === y);
                  return (
                    <td key={y}>
                      {pt && pt.pct !== null
                        ? `${pt.pct.toFixed(1)}% ${modeMeta.shortCode}`
                        : "—"}
                    </td>
                  );
                })}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </figure>
  );
}
