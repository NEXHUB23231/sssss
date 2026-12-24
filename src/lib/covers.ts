import { useEffect, useState } from "react";
import { API } from "./supabase";

let request: Promise<Record<string, string>> | undefined;
const load = () => request ??= fetch(`${API}/covers`).then((r) => r.json()).then((d) => d.covers ?? {}).catch(() => { request = undefined; return {}; });

/** Game pictures from Roblox, by script slug. */
export function useCovers() {
  const [covers, setCovers] = useState<Record<string, string>>({});
  useEffect(() => { let on = true; void load().then((c) => on && setCovers(c)); return () => { on = false; }; }, []);
  return covers;
}
