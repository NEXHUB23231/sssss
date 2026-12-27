import { useEffect, useState } from "react";
import { rpc } from "./supabase";

/** What this browser keeps about Premium: the trial key, and the code of the last order. */
export const TRIAL = "nexus-trial", ORDER = "nexus-order";
export type PremiumKey = { key: string; expires_at: string | null; roblox_id: string; roblox_name: string; trial: boolean };
const stored = (name: string) => { try { return localStorage.getItem(name); } catch { return null; } };

/** The Premium key of this visitor; undefined while looking, null when there is none. */
export function usePremiumKey() {
  const [mine, setMine] = useState<PremiumKey | null>();
  useEffect(() => {
    let live = true;
    void (async () => {
      const works = (k: { expires_at: string | null }) => !k.expires_at || Date.parse(k.expires_at) > Date.now();
      const token = stored(ORDER);
      const order = token ? await rpc<Omit<PremiumKey, "trial"> & { ok: boolean; status: string }>("shop_order", { p_token: token }).catch(() => null) : null;
      let trial: Omit<PremiumKey, "trial"> | null = null;
      try { trial = JSON.parse(stored(TRIAL) ?? "null"); } catch { /* damaged entry */ }
      const found = order?.ok && order.status === "done" && order.key && works(order) ? { ...order, trial: false } : trial?.key && works(trial) ? { ...trial, trial: true } : null;
      if (live) setMine(found);
    })();
    return () => { live = false; };
  }, []);
  return mine;
}
