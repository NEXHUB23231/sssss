import { useEffect, useState } from "react";
import { API } from "../lib/supabase";

/** Roblox profile pictures by user id. */
export function useAvatars(ids: string[]) {
  const [map, setMap] = useState<Record<string, string>>({});
  const list = [...new Set(ids)].sort().join(",");
  useEffect(() => {
    if (!list) return;
    let on = true;
    const all = list.split(","), parts = Array.from({ length: Math.ceil(all.length / 100) }, (_, i) => all.slice(i * 100, i * 100 + 100));
    for (const part of parts) fetch(`${API}/avatars?ids=${part}`).then((r) => r.json()).then((d) => on && setMap((m) => ({ ...m, ...d.avatars }))).catch(() => {});
    return () => { on = false; };
  }, [list]);
  return map;
}

export const RobloxAvatar = ({ src, name, size = 48 }: { src?: string; name?: string | null; size?: number }) => (
  <span aria-hidden="true" style={{ width: size, height: size }} className="grid shrink-0 place-items-center overflow-hidden rounded-full bg-white/[0.07] font-semibold text-white/70">
    {src ? <img src={src} alt="" width={size} height={size} referrerPolicy="no-referrer" className="size-full object-cover" /> : (name?.[0] ?? "?").toUpperCase()}
  </span>
);
