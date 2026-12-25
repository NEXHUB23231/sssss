import { useState } from "react";

/** Executors with their own icon in public/executors. `partial`: misses functions that bigger scripts may need. */
export const EXECUTORS: { id: string; name: string; platform: string; partial?: boolean }[] = [
  { id: "delta", name: "Delta", platform: "Android, iOS" },
  { id: "real", name: "Real", platform: "Windows" },
  { id: "madium", name: "Madium", platform: "Windows" },
  { id: "volt", name: "Volt", platform: "Windows" },
  { id: "wave", name: "Wave", platform: "Windows" },
  { id: "potassium", name: "Potassium", platform: "Windows" },
  { id: "solara", name: "Solara", platform: "Windows", partial: true },
  { id: "xeno", name: "Xeno", platform: "Windows", partial: true },
  { id: "opiumware", name: "Opiumware", platform: "macOS" },
];

/** The icon for a name as the loader reports it ("Delta 1.2.750"), or its first letter when it is not on the list. */
export function ExecutorIcon({ name, size = 22 }: { name: string; size?: number }) {
  const [failed, setFailed] = useState(false);
  const id = name.trim().toLowerCase().match(/^[a-z]+/)?.[0];
  const known = EXECUTORS.some((e) => e.id === id);
  return (
    <span aria-hidden="true" className="grid shrink-0 place-items-center overflow-hidden rounded-[24%] bg-white/15 font-semibold text-ink ring-1 ring-white/15" style={{ width: size, height: size, fontSize: size * 0.5 }}>
      {known && !failed ? <img src={`/executors/${id}.webp`} alt="" width={size} height={size} loading="lazy" onError={() => setFailed(true)} /> : name.trim()[0]?.toUpperCase() ?? "?"}
    </span>
  );
}

/** Icon and name in one line; a dash of text when the loader could not tell. */
export const ExecutorName = ({ name, empty = "Unknown executor" }: { name?: string | null; empty?: string }) =>
  <span className="flex min-w-0 items-center gap-2 text-sm text-mute">{name && <ExecutorIcon name={name} />}<span className="truncate">{name || empty}</span></span>;
