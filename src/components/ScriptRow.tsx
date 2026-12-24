import { Link } from "react-router-dom";
import { loaderCode } from "../lib/supabase";
import { date, type Script } from "../lib/types";
import { CopyButton } from "./ui";

/** One line of the library. The whole row opens the script, the button copies the loader. */
export function ScriptRow({ script: s }: { script: Script }) {
  const game = s.game_name && s.game_name !== s.name ? `${s.game_name}, version` : "Version";
  return (
    <li className="group relative grid items-center gap-x-6 gap-y-3 py-5 sm:grid-cols-[1fr_auto] lg:grid-cols-[1fr_7rem_9rem_auto]">
      <div className="min-w-0">
        <h3 className="text-xl font-bold leading-tight sm:text-2xl">
          <Link to={`/scripts/${s.slug}`} className="after:absolute after:inset-0 group-hover:underline group-hover:decoration-2 group-hover:underline-offset-4">{s.name}</Link>
        </h3>
        <p className="mt-1 text-mute">{game} {s.version}<span className="lg:hidden">, updated {date(s.updated_at)}</span></p>
      </div>
      <p className="hidden text-mute lg:block">{s.needs_key ? "Needs a key" : "No key"}</p>
      <p className="hidden text-mute lg:block">{date(s.updated_at)}</p>
      <CopyButton text={loaderCode(s)} label="Copy loader" small className="relative z-10 max-sm:w-full" />
    </li>
  );
}
export const ScriptRows = ({ scripts }: { scripts: Script[] }) => (
  <ul className="divide-y divide-line border-y border-line">{scripts.map((s) => <ScriptRow key={s.id} script={s} />)}</ul>
);
