import { Link } from "react-router-dom";
import { KeyRound } from "lucide-react";
import { loaderCode } from "../lib/supabase";
import { useCovers } from "../lib/covers";
import { ago, type Script } from "../lib/types";
import { CopyButton } from "./ui";

/** The game's picture; its name on a plain panel while there is none. */
export function Cover({ script, className = "", eager }: { script: Script; className?: string; eager?: boolean }) {
  const src = useCovers()[script.slug];
  return (
    <span className={`grid aspect-video w-full place-items-center overflow-hidden bg-[#16203a] ${className}`}>
      {src ? <img src={src} alt="" width={768} height={432} loading={eager ? "eager" : "lazy"} referrerPolicy="no-referrer" className="size-full object-cover" />
        : <span className="px-4 text-center text-lg font-semibold text-white/60">{script.game_name || script.name}</span>}
    </span>
  );
}

export function ScriptCard({ script: s }: { script: Script }) {
  const game = s.game_name && s.game_name !== s.name ? `${s.game_name}, ` : "";
  return (
    <li className="panel group relative flex flex-col p-2.5 transition-colors hover:border-link/70">
      <div className="relative">
        <Cover script={s} className="rounded-xl" />
        <span className="absolute left-2.5 top-2.5 inline-flex items-center gap-1.5 rounded-full bg-black/75 px-2.5 py-1 text-xs font-medium">{s.needs_key ? <><KeyRound size={12} className="text-warn" />Key</> : <span className="text-ok">No key</span>}</span>
        <time dateTime={s.updated_at} className="absolute right-2.5 top-2.5 rounded-full bg-black/75 px-2.5 py-1 text-xs font-medium">{ago(s.updated_at)}</time>
      </div>
      <div className="flex flex-1 items-end justify-between gap-3 px-2.5 pb-2 pt-4">
        <div className="min-w-0">
          <h3 className="text-lg font-semibold leading-snug"><Link to={`/scripts/${s.slug}`} className="after:absolute after:inset-0 after:rounded-[1.25rem]">{s.name}</Link></h3>
          <p className="mt-0.5 text-sm text-mute">{game}{s.loads > 0 ? `${s.loads.toLocaleString("en-US")} loads` : `${game ? "v" : "V"}ersion ${s.version}`}</p>
        </div>
        <CopyButton text={loaderCode(s)} label="Copy" small className="relative z-10 shrink-0" />
      </div>
    </li>
  );
}
export const ScriptGrid = ({ scripts }: { scripts: Script[] }) => (
  <ul className="grid gap-5 sm:grid-cols-2 lg:grid-cols-3">{scripts.map((s) => <ScriptCard key={s.id} script={s} />)}</ul>
);
