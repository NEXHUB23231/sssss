// Link-locker providers (work.ink / lootlabs), kept in one place.
//
// The endpoints below are the best-known public ones and may differ from your
// account's current API — CONFIRM them in your work.ink / lootlabs dashboard and,
// if needed, override without editing code via the WORKINK_API / LOOTLABS_API
// function secrets (supabase secrets set WORKINK_API=...).
//
// Gate security does NOT depend on these being exact: every unlock token is
// random, single-use, expires in 30 min and is tied to one account. Turn on
// "strict" in Admin > Key unlock only once you have confirmed verifyCompletion.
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

  if (provider === "lootlabs") {
    // LootLabs appends encrypted data on completion; its presence (with the
    // server-bound destination) is the signal. Add AES decrypt-verify here if wanted.
    return Boolean(params.get("data") || params.get("hash") || params.get("token"));
  }
  return true;
}
