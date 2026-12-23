import { motion } from "framer-motion";
import { ArrowUpRight, Clock, Download, Unlock } from "lucide-react";
import { loaderCode } from "../lib/supabase";
import { CATEGORY_LABEL, date, type Category, type Script } from "../lib/types";
import { CopyButton, LinkButton } from "./ui";

const ACCENT: Record<Category, string> = { game: "text-blue", universal: "text-violet", utility: "text-ok" };
const DOT: Record<Category, string> = { game: "bg-blue", universal: "bg-violet", utility: "bg-ok" };

export function ScriptCard({ script }: { script: Script }) {
  const sub = script.game_name && script.game_name !== script.name ? script.game_name : "";
  return (
    <motion.article layout initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} whileHover={{ y: -4 }} transition={{ duration: 0.2 }}
      className="card group relative flex flex-col overflow-hidden rounded-2xl p-5 transition-[border-color,box-shadow] hover:border-line2 hover:shadow-[0_24px_60px_-30px_var(--violet)]">
      <span className="absolute inset-x-0 top-0 h-px scale-x-0 bg-gradient-to-r from-transparent via-blue to-transparent transition-transform duration-300 group-hover:scale-x-100" />
      <div className="flex items-start justify-between gap-3">
        <span className={`eyebrow ${ACCENT[script.category]}`}><span className={`size-1.5 rounded-full ${DOT[script.category]}`} />{CATEGORY_LABEL[script.category]}</span>
        <span className="rounded-md border border-line bg-black/20 px-2 py-0.5 font-mono text-xs text-mute">v{script.version}</span>
      </div>
      <h3 className="mt-3 text-lg font-semibold leading-snug">{script.name}</h3>
      {sub && <p className="text-sm text-faint">{sub}</p>}
      <p className="mt-3 line-clamp-2 min-h-[2.6em] text-sm text-mute">{script.description || "No description yet."}</p>
      <div className="my-4 flex items-center gap-4 border-t border-line pt-3 text-xs text-faint">
        <span className="inline-flex items-center gap-1.5"><Download size={13} />{script.loads.toLocaleString("en-US")}</span>
        <span className="inline-flex items-center gap-1.5"><Clock size={13} />{date(script.updated_at)}</span>
        {!script.needs_key && <span className="ml-auto inline-flex items-center gap-1 text-ok"><Unlock size={13} />No key</span>}
      </div>
      <div className="mt-auto flex gap-2">
        <LinkButton to={`/scripts/${script.slug}`} kind="ghost" small className="flex-1">VIEW<ArrowUpRight size={15} /></LinkButton>
        <CopyButton text={loaderCode(script.slug)} label="COPY LOADER" done="COPIED" kind="main" small className="flex-1" />
      </div>
    </motion.article>
  );
}
