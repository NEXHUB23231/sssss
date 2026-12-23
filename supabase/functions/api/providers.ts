// Link-locker providers (work.ink / lootlabs), kept in one place.
// UNCONFIRMED: the endpoints below are guesses until checked against the provider's API docs.
// Without a confirmed completion check, a user can call gate/finish without doing the link.
const WORKINK_API = Deno.env.get("WORKINK_API") ?? "https://work.ink/_api/v2";
const LOOTLABS_API = Deno.env.get("LOOTLABS_API") ?? "https://be.lootlabs.gg/api";

export type Cfg = { workink_token: string; lootlabs_token: string; lootlabs_tier: number; strict: boolean };
const pick = (o: Record<string, unknown> | null, ...keys: string[]) => {
  for (const k of keys) { const v = k.split(".").reduce<unknown>((a, p) => (a as Record<string, unknown>)?.[p], o); if (v) return String(v); }
  return "";
};

/** Build the link the user must complete. Returns the destination unchanged for "free". */
export async function buildLockerUrl(provider: string, destination: string, cfg: Cfg): Promise<string> {
  if (provider === "free") return destination;

  if (provider === "lootlabs") {
    if (!cfg.lootlabs_token) throw new Error("lootlabs: no API token set in Admin > Key unlock");
    const u = new URL(`${LOOTLABS_API}/lootlinks/anti_bypass`);
    u.searchParams.set("api_token", cfg.lootlabs_token);
    u.searchParams.set("destination_url", destination);
    u.searchParams.set("tier_id", String(cfg.lootlabs_tier));
    const r = await fetch(u, { headers: { accept: "application/json" } }).then((x) => x.json()).catch(() => null);
    const link = pick(r, "message", "loot_url", "url", "data.url", "data.message");
    if (!link) throw new Error("lootlabs: no link returned — check the API token and the endpoint in providers.ts");
    return link;
  }

  if (provider === "workink") {
    if (!cfg.workink_token) throw new Error("workink: no API token set in Admin > Key unlock");
    const r = await fetch(`${WORKINK_API}/link`, {
      method: "POST",
      headers: { authorization: `Bearer ${cfg.workink_token}`, "content-type": "application/json", accept: "application/json" },
      body: JSON.stringify({ url: destination, destination }),
    }).then((x) => x.json()).catch(() => null);
    const link = pick(r, "url", "link", "short", "shortLink", "data.url", "data.link");
    if (!link) throw new Error("workink: no link returned — check the API token and the endpoint in providers.ts");
    return link;
  }
  throw new Error("Unknown provider");
}

/** Extra anti-bypass check on the provider's completion params. Only enforced in strict mode. */
export async function verifyCompletion(provider: string, params: URLSearchParams, cfg: Cfg): Promise<boolean> {
  if (!cfg.strict || provider === "free") return true;

  if (provider === "workink") {
    const token = params.get("token") ?? "";
    if (!token) return false;
    const r = await fetch(`${WORKINK_API}/token/isValid/${encodeURIComponent(token)}?api=${encodeURIComponent(cfg.workink_token)}`,
      { headers: { accept: "application/json" } }).then((x) => x.json()).catch(() => null);
    return Boolean(r && (r.valid ?? r.isValid ?? (r.data && (r.data.valid ?? r.data.isValid))));
  }

  // lootlabs: no confirmed way to check completion yet, so strict mode refuses
  return false;
}
