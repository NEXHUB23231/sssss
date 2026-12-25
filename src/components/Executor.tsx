import { useState } from "react";

export type System = "Windows" | "Phone" | "Mac";
type Executor = { id: string; name: string; system: System; on?: string; partial?: boolean; icon?: false };
/** `id` is the first word the executor reports, and its icon in public/executors. `partial`: misses functions that bigger scripts may need. */
export const EXECUTORS: Executor[] = [
  { id: "real", name: "Real", system: "Windows" },
  { id: "madium", name: "Madium", system: "Windows" },
  { id: "volt", name: "Volt", system: "Windows" },
  { id: "wave", name: "Wave", system: "Windows" },
  { id: "potassium", name: "Potassium", system: "Windows" },
  { id: "volcano", name: "Volcano", system: "Windows" },
  { id: "velocity", name: "Velocity", system: "Windows" },
  { id: "lynx", name: "Lynx", system: "Windows" },
  { id: "lucid", name: "Lucid", system: "Windows" },
  { id: "athena", name: "Athena", system: "Windows" },
  { id: "synapse", name: "Synapse Z", system: "Windows" },
  { id: "sirhurt", name: "SirHurt", system: "Windows" },
  { id: "isaeva", name: "Isaeva", system: "Windows" },
  { id: "solara", name: "Solara", system: "Windows", partial: true },
  { id: "xeno", name: "Xeno", system: "Windows", partial: true },
  { id: "jjsploit", name: "JJSploit", system: "Windows", partial: true, icon: false },
  { id: "delta", name: "Delta", system: "Phone", on: "Android and iPhone" },
  { id: "arceus", name: "Arceus X", system: "Phone", on: "Android", icon: false },
  { id: "codex", name: "Codex", system: "Phone", on: "Android" },
  { id: "vega", name: "Vega X", system: "Phone", on: "Android", icon: false },
  { id: "macsploit", name: "MacSploit", system: "Mac" },
  { id: "opiumware", name: "Opiumware", system: "Mac" },
];

/** The icon for a name as the loader reports it ("Delta 1.2.750"), or its first letter when it is not on the list. */
export function ExecutorIcon({ name, size = 22 }: { name: string; size?: number }) {
  const [failed, setFailed] = useState(false);
  const id = name.trim().toLowerCase().match(/^[a-z]+/)?.[0];
  const known = EXECUTORS.some((e) => e.id === id && e.icon !== false);
  return (
    <span aria-hidden="true" className="grid shrink-0 place-items-center overflow-hidden rounded-[24%] bg-white/15 font-semibold text-ink ring-1 ring-white/15" style={{ width: size, height: size, fontSize: size * 0.5 }}>
      {known && !failed ? <img src={`/executors/${id}.webp`} alt="" width={size} height={size} loading="lazy" onError={() => setFailed(true)} /> : name.trim()[0]?.toUpperCase() ?? "?"}
    </span>
  );
}

/** Icon and name in one line; a dash of text when the loader could not tell. */
export const ExecutorName = ({ name, empty = "Unknown executor" }: { name?: string | null; empty?: string }) =>
  <span className="flex min-w-0 items-center gap-2 text-sm text-mute">{name && <ExecutorIcon name={name} />}<span className="truncate">{name || empty}</span></span>;
