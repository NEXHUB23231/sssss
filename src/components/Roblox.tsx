import { KeyRound } from "lucide-react";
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

/** Premium keys are the only ones that start like this. */
export const isPremiumKey = (key?: string | null) => !!key?.startsWith("NEXUS-PREMIUM");

/** With a Premium key: a gold ring and a small key. */
export const RobloxAvatar = ({ src, name, size = 48, premium = false }: { src?: string; name?: string | null; size?: number; premium?: boolean }) => (
  <span className="relative shrink-0" style={{ width: size, height: size }}>
    <span aria-hidden="true" className={`grid size-full place-items-center overflow-hidden rounded-full bg-white/[0.07] font-semibold text-white/70 ${premium ? "goldring" : ""}`}>
      {src ? <img src={src} alt="" width={size} height={size} referrerPolicy="no-referrer" className="size-full object-cover" /> : (name?.[0] ?? "?").toUpperCase()}
    </span>
    {premium && <span role="img" aria-label="Premium key" title="Premium key" className="goldkey"><KeyRound size={12} strokeWidth={2.6} aria-hidden="true" /></span>}
  </span>
);
