"use client";

import { useState } from "react";
import type { TrendSeries } from "@/lib/mock/dashboard-demo";
import { cn } from "@/lib/cn";

interface ResistanceTrendChartProps {
  series: TrendSeries[];
  caption: string;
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
 * Zero-dependency, responsive SVG multi-series resistance trend chart.
 * Built for publication-oriented clarity and keyboard accessibility.
 */
export function ResistanceTrendChart({
  series,
  caption,
}: ResistanceTrendChartProps) {
  const [hiddenIds, setHiddenIds] = useState<string[]>([]);
  const [activePoint, setActivePoint] = useState<{
    seriesLabel: string;
    year: number;
    pct: number;
    testedTotal: number;
    color: string;
  } | null>(null);

  const visibleSeries = series.filter((s) => !hiddenIds.includes(s.id));
  const years = Array.from(
    new Set(series.flatMap((s) => s.points.map((p) => p.year)))
  ).sort((a, b) => a - b);

  function toggleSeries(id: string) {
    setHiddenIds((prev) =>
      prev.includes(id) ? prev.filter((item) => item !== id) : [...prev, id]
    );
    setActivePoint(null);
  }

  function getX(year: number): number {
    if (years.length <= 1) return PAD_LEFT + PLOT_W / 2;
    const minY = years[0] as number;
    const maxY = years[years.length - 1] as number;
    return PAD_LEFT + ((year - minY) / (maxY - minY)) * PLOT_W;
  }

  function getY(pct: number): number {
    const clamped = Math.max(0, Math.min(100, pct));
    return PAD_TOP + PLOT_H - (clamped / 100) * PLOT_H;
  }

  return (
    <figure className="relative space-y-4">
      {/* Series legend toggles */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div
          className="flex flex-wrap items-center gap-2"
          role="group"
          aria-label="Toggle trend series visibility"
        >
          {series.map((item) => {
            const isHidden = hiddenIds.includes(item.id);
            return (
              <button
                key={item.id}
                type="button"
                aria-pressed={!isHidden}
                onClick={() => toggleSeries(item.id)}
                className={cn(
                  "inline-flex items-center gap-2 rounded-full border px-3 py-1 text-xs font-medium transition-colors",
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

        {/* Accessible live readout bar (avoids clipped mobile tooltips) */}
        <div
          className="min-h-[24px] text-xs text-foreground/75 tabular-nums"
          role="status"
          aria-live="polite"
        >
          {activePoint ? (
            <span className="inline-flex items-center gap-2 rounded-md border border-border bg-background px-2.5 py-1">
              <span
                className="h-2 w-2 rounded-full"
                style={{ backgroundColor: activePoint.color }}
                aria-hidden="true"
              />
              <span className="font-semibold text-forest">
                {activePoint.seriesLabel}
              </span>
              <span>· {activePoint.year}</span>
              <span className="font-mono font-semibold text-forest">
                {activePoint.pct.toFixed(1)}%
              </span>
              <span className="text-foreground/60">
                (n={activePoint.testedTotal.toLocaleString()})
              </span>
            </span>
          ) : (
            <span className="text-foreground/55">
              Hover or focus a data point to inspect values
            </span>
          )}
        </div>
      </div>

      {/* Responsive SVG canvas */}
      <div className="w-full overflow-x-auto rounded-lg border border-border bg-background/35 p-2 sm:p-3">
        <svg
          viewBox={`0 0 ${CHART_WIDTH} ${CHART_HEIGHT}`}
          role="img"
          aria-label={caption}
          className="h-auto w-full min-w-[520px]"
        >
          {/* Horizontal gridlines & Y axis labels */}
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

          {/* X axis labels */}
          {years.map((year) => {
            const x = getX(year);
            return (
              <text
                key={year}
                x={x}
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
            );
          })}

          {/* Y axis baseline */}
          <line
            x1={PAD_LEFT}
            x2={PAD_LEFT}
            y1={PAD_TOP}
            y2={PAD_TOP + PLOT_H}
            stroke="#D9E7DD"
            strokeWidth="1.25"
          />

          {/* Trend lines & interactive nodes */}
          {visibleSeries.map((item) => {
            const pathD = item.points
              .map(
                (pt, i) =>
                  `${i === 0 ? "M" : "L"} ${getX(pt.year).toFixed(1)} ${getY(
                    pt.pct
                  ).toFixed(1)}`
              )
              .join(" ");

            return (
              <g key={item.id}>
                {item.points.length > 1 ? (
                  <path
                    d={pathD}
                    fill="none"
                    stroke={item.color}
                    strokeWidth="2.25"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  />
                ) : null}
                {item.points.map((pt) => {
                  const cx = getX(pt.year);
                  const cy = getY(pt.pct);
                  const isActive =
                    activePoint?.seriesLabel === item.label &&
                    activePoint.year === pt.year;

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
                      aria-label={`${item.label}, ${pt.year}: ${pt.pct.toFixed(
                        1
                      )}% (n=${pt.testedTotal})`}
                      className="cursor-pointer outline-none focus:stroke-forest"
                      onMouseEnter={() =>
                        setActivePoint({
                          seriesLabel: item.label,
                          year: pt.year,
                          pct: pt.pct,
                          testedTotal: pt.testedTotal,
                          color: item.color,
                        })
                      }
                      onFocus={() =>
                        setActivePoint({
                          seriesLabel: item.label,
                          year: pt.year,
                          pct: pt.pct,
                          testedTotal: pt.testedTotal,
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

      {/* Screen-reader tabular fallback */}
      <div className="sr-only overflow-hidden">
        <table>
          <caption>{caption}</caption>
          <thead>
            <tr>
              <th scope="col">Series</th>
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
                  return <td key={y}>{pt ? `${pt.pct.toFixed(1)}%` : "—"}</td>;
                })}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </figure>
  );
}
