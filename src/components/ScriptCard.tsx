import { Link } from "react-router-dom";
import { useEffect, useState } from "react";
import { CalendarClock, Gem, KeyRound } from "lucide-react";
import { loaderCode } from "../lib/supabase";
import { useCovers } from "../lib/covers";
import { STATE_LABEL, ago, isPremiere, until, type Script } from "../lib/types";
import { CopyButton } from "./ui";

/** The game's picture; its name on a plain panel while there is none. */
export function Cover({ script, className = "", eager }: { script: Script; className?: string; eager?: boolean }) {
  const src = useCovers()[script.slug];
  return (
    <span className={`grid aspect-video w-full place-items-center overflow-hidden bg-white/[0.07] ${className}`}>
      {src ? <img src={src} alt="" width={768} height={432} loading={eager ? "eager" : "lazy"} referrerPolicy="no-referrer" className="size-full object-cover transition-transform duration-300 group-hover:scale-105 motion-reduce:transform-none" />
        : <span className="px-4 text-center text-lg font-semibold text-white/60">{script.game_name || script.name}</span>}
    </span>
  );
}

/** Redraws every second until the premiere. */
export function useCountdown(s: Script) {
  const [, tick] = useState(0);
  const on = isPremiere(s);
  useEffect(() => { if (!on) return; const t = setInterval(() => tick((n) => n + 1), 1000); return () => clearInterval(t); }, [on]);
  return on;
}
const DOT = { working: "bg-ok", updating: "bg-warn", offline: "bg-bad" };
export const StateLabel = ({ script: s }: { script: Script }) => <span className="inline-flex items-center gap-1.5"><span className={`size-2 rounded-full ${DOT[s.state]}`} />{STATE_LABEL[s.state]}</span>;

export const PremiumTag = ({ className = "" }: { className?: string }) => <span className={`goldfill inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-xs font-semibold ${className}`}><Gem size={12} aria-hidden="true" />Premium</span>;

export function ScriptCard({ script: s }: { script: Script }) {
  const game = s.game_name && s.game_name !== s.name ? `${s.game_name}, ` : "";
  const premiere = useCountdown(s);
  return (
    <li className={`panel group relative flex flex-col p-2.5 transition hover:-translate-y-1 motion-reduce:transform-none ${s.premium ? "gold goldcard" : "hover:border-brand/70"}`}>
      <div className="relative">
        <Cover script={s} className="rounded-xl" />
        {s.premium ? <PremiumTag className="absolute left-2.5 top-2.5" /> : <span className="absolute left-2.5 top-2.5 inline-flex items-center gap-1.5 rounded-full bg-black/75 px-2.5 py-1 text-xs font-medium">{s.needs_key ? <><KeyRound size={12} className="text-warn" />Key</> : <span className="text-ok">No key</span>}</span>}
        {premiere
          ? <span className="absolute right-2.5 top-2.5 inline-flex items-center gap-1.5 rounded-full bg-brand text-onbrand px-2.5 py-1 text-xs font-semibold tabular-nums"><CalendarClock size={12} />Premiere in {until(s.release_at!)}</span>
          : <time dateTime={s.updated_at} className="absolute right-2.5 top-2.5 rounded-full bg-black/75 px-2.5 py-1 text-xs font-medium">Updated {ago(s.updated_at)}</time>}
        {!premiere && <span className="absolute bottom-2.5 left-2.5 rounded-full bg-black/75 px-2.5 py-1 text-xs font-medium"><StateLabel script={s} /></span>}
      </div>
      <div className="flex flex-1 items-end justify-between gap-3 px-2.5 pb-2 pt-4">
        <div className="min-w-0">
          <h3 className="text-lg font-semibold leading-snug"><Link to={`/scripts/${s.slug}`} className="after:absolute after:inset-0 after:rounded-[1.25rem]">{s.name}</Link></h3>
          <p className="mt-0.5 text-sm text-mute">{game}{s.loads > 0 ? `${s.loads.toLocaleString("en-US")} ${s.loads === 1 ? "load" : "loads"}` : `${game ? "v" : "V"}ersion ${s.version}`}</p>
          {s.last_used_at && <p className="text-sm text-mute">Last used {ago(s.last_used_at)}</p>}
        </div>
        {!premiere && <CopyButton text={loaderCode(s)} label="Copy" small className="relative z-10 shrink-0" />}
      </div>
    </li>
  );
}
export const ScriptGrid = ({ scripts }: { scripts: Script[] }) => (
  <ul className="grid gap-5 sm:grid-cols-2 lg:grid-cols-3">{scripts.map((s) => <ScriptCard key={s.id} script={s} />)}</ul>
);
