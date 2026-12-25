import { useState } from "react";
import world from "./world.json"; // Natural Earth 1:110m (public domain), drawn in the Natural Earth projection

const names = new Intl.DisplayNames(["en"], { type: "region" });
const nameOf = (code: string) => { try { return code === "T1" ? "Tor network" : names.of(code) ?? code; } catch { return code; } };
const NONE = "rgb(255 255 255 / 0.09)", SHADES = ["color-mix(in oklab, var(--brand) 42%, var(--panel))", "color-mix(in oklab, var(--brand) 72%, var(--panel))", "var(--brand)", "#ffffff"]; // dark panel: lighter means more players

export function WorldMap({ rows }: { rows: { country: string; n: number }[] }) {
  const [over, setOver] = useState("");
  const count = new Map(rows.map((r) => [r.country, r.n]));
  const total = rows.reduce((sum, r) => sum + r.n, 0), max = Math.max(1, ...rows.map((r) => r.n));
  // steps grow with the busiest country: 1 / a few / many / most
  const limits = [...new Set([1, Math.ceil(max ** (1 / 3)), Math.ceil(max ** (2 / 3)), max])].sort((a, b) => a - b);
  const shade = (code: string) => { const n = count.get(code); return n ? SHADES[limits.length === 1 ? 1 : Math.round(limits.findIndex((l) => n <= l) * (SHADES.length - 1) / (limits.length - 1))] : NONE; };
  const people = (n: number) => `${n.toLocaleString("en-US")} ${n === 1 ? "player" : "players"}`;
  if (!total) return <p className="text-mute">Nobody has started the loader yet.</p>;
  const hover = (code: string) => ({ onMouseEnter: () => setOver(code), onMouseLeave: () => setOver(""), onClick: () => setOver(code) });
  const look = (code: string) => ({ fill: shade(code), stroke: over === code ? "#fff" : "var(--panel)", strokeWidth: over === code ? 1.2 : 0.6 });
  return (
    <>
      <p aria-live="polite" className="min-h-6 text-mute">{over ? <><strong className="font-semibold text-ink">{nameOf(over)}</strong>, {count.has(over) ? people(count.get(over)!) : "no players yet"}</> : `${people(total)} from ${rows.length} ${rows.length === 1 ? "country" : "countries"}`}</p>
      <div className="mt-4 grid grid-cols-[minmax(0,1fr)] gap-6 lg:grid-cols-[minmax(0,1fr)_16rem]">
        <div>
          <svg viewBox="0 18 960 436" role="img" aria-label="World map of players by country. The list next to it has the same numbers." className="block w-full">
            {world.shapes.map(([code, d], i) => <path key={i} d={d} {...(code ? { ...hover(code), ...look(code) } : { fill: NONE, stroke: "var(--panel)", strokeWidth: 0.6 })} />)}
            {(world.dots as [string, number, number][]).filter(([code]) => count.has(code)).map(([code, x, y]) => <circle key={code} cx={x} cy={y} r={5} {...hover(code)} {...look(code)} />)}
          </svg>
          <p aria-hidden="true" className="mt-2 flex items-center justify-end gap-2 text-xs text-mute">1{SHADES.map((c) => <span key={c} className="h-2.5 w-7 rounded-sm" style={{ background: c }} />)}{max > 1 ? max : ""} players</p>
        </div>
        <ol className="max-h-80 space-y-3 overflow-y-auto pr-1">{rows.map((r, i) => (
          <li key={r.country} onMouseEnter={() => setOver(r.country)} onMouseLeave={() => setOver("")}>
            <span className="flex justify-between gap-3"><span className="min-w-0 truncate"><span className="mr-2 inline-block w-5 text-right tabular-nums text-mute">{i + 1}</span>{nameOf(r.country)}</span><span className="shrink-0 tabular-nums">{r.n} <span className="text-mute">{Math.round((r.n / total) * 100)}%</span></span></span>
            <span className="mt-1.5 block h-1.5 rounded bg-white/[0.07]"><span className="block h-full rounded bg-beam" style={{ width: `${(r.n / max) * 100}%` }} /></span>
          </li>))}</ol>
      </div>
    </>
  );
}
