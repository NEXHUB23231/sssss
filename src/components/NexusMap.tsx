import { Link } from "react-router-dom";
import type { Script } from "../lib/types";

// Every published game is wired to the core. Real data: nodes come from the library.
const ROWS = [130, 230, 330, 430];

function trace(side: 1 | -1, y: number) {
  const startX = 320 + side * 46, startY = 280 + (y - 280) * 0.2;
  const bend = startX + side * 26;
  return `M${320 + side * 236} ${y} H${bend + side * Math.abs(y - startY)} L${bend} ${startY} H${startX}`;
}

export function NexusMap({ scripts }: { scripts: Script[] }) {
  const nodes = scripts.slice(0, 8).map((script, i) => {
    const side = (i % 2 ? -1 : 1) as 1 | -1;
    const y = ROWS[[1, 2, 0, 3][Math.floor(i / 2)]];
    return { script, side, y, d: trace(side, y) };
  });
  return (
    <div className="relative mx-auto aspect-[640/470] w-full max-w-[640px]">
      <svg viewBox="0 45 640 470" className="absolute inset-0 size-full" aria-hidden="true">
        <defs>
          <linearGradient id="nx" x1="0" y1="0" x2="1" y2="1"><stop stopColor="var(--violet)" /><stop offset="1" stopColor="var(--blue)" /></linearGradient>
          <radialGradient id="glow"><stop stopColor="var(--violet)" stopOpacity="0.55" /><stop offset="0.5" stopColor="var(--blue)" stopOpacity="0.16" /><stop offset="1" stopColor="var(--blue)" stopOpacity="0" /></radialGradient>
        </defs>
        <circle className="core-glow" cx="320" cy="280" r="190" fill="url(#glow)" />
        {[1, -1].flatMap((side) => ROWS.map((y) => (
          <path key={`${side}${y}`} d={trace(side as 1 | -1, y)} fill="none" stroke="rgb(150 160 255 / 0.36)" strokeWidth="1.5" />
        )))}
        {nodes.map((n, i) => (
          <path key={n.script.id} d={n.d} pathLength={100} fill="none" className="trace-pulse" strokeWidth="3" strokeLinecap="round"
            stroke={i % 2 ? "var(--blue)" : "var(--violet)"} style={{ animationDelay: `${-i * 0.83}s`, animationDirection: "reverse" }} />
        ))}
      </svg>
      <img src="/mark-256.png" alt="" className="pointer-events-none absolute left-1/2 top-1/2 w-[22%] -translate-x-1/2 -translate-y-1/2 drop-shadow-[0_6px_30px_rgba(80,120,255,0.5)]" />
      {nodes.map((n) => (
        <Link key={n.script.id} to={`/scripts/${n.script.slug}`} style={{ top: `${((n.y - 45) / 470) * 100}%`, [n.side === 1 ? "right" : "left"]: 0 }}
          className="glass absolute max-w-[34%] -translate-y-1/2 rounded-xl px-2.5 py-2 text-xs font-medium leading-tight transition hover:border-violet/60 hover:bg-violet/15 sm:px-3.5 sm:text-sm">
          {n.script.game_name || n.script.name}
        </Link>
      ))}
    </div>
  );
}
