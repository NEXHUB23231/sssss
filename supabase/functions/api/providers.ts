// Link lockers used as checkpoints.
//   work.ink  https://blog.work.ink/using-the-key-system-to-make-money-with-your-software/
//             https://blog.work.ink/how-to-override-link-destinations-on-the-fly/
//   lootlabs  https://help.lootlabs.gg/en/article/lootlabs-redirect-api-anti-bypass-9o0tky/
//   linkvertise  dashboard > Settings > Anti-Bypassing (adds ?hash= to the target, valid for 10 seconds)
const WORKINK = Deno.env.get("WORKINK_API") ?? "https://work.ink/_api/v2";
const LOOTLABS = Deno.env.get("LOOTLABS_API") ?? "https://creators.lootlabs.gg/api/public";

const LINKVERTISE = Deno.env.get("LINKVERTISE_API") ?? "https://publisher.linkvertise.com/api/v1/anti_bypassing";

const get = async (url: string, init?: RequestInit) => (await fetch(url, { ...init, signal: AbortSignal.timeout(10_000) })).json();

/** The link for one visitor. `back` holds a one-time secret that only shows up after the last step. */
export async function lockerLink(provider: string, link: string, back: string, secret: string): Promise<string> {
  const join = link.includes("?") ? "&" : "?";
  if (provider === "workink") {
    // {TOKEN} has to stay literal, work.ink swaps it for the completion token
    const r = await get(`${WORKINK}/override?destination=${encodeURIComponent(`${back}&token={TOKEN}`)}`);
    if (!r?.sr) throw new Error("work.ink override failed");
    return `${link}${join}sr=${encodeURIComponent(r.sr)}`;
  }
  if (provider === "linkvertise") {
    if (!secret) throw new Error("linkvertise: no anti-bypass token saved");
    return link; // its target cannot be changed per visitor, the hash is the proof
  }
  if (!secret) throw new Error("lootlabs: no API token saved");
  const r = await get(`${LOOTLABS}/url_encryptor`, {
    method: "POST",
    headers: { "content-type": "application/json", accept: "application/json", authorization: `Bearer ${secret}` },
    body: JSON.stringify({ destination_url: back, api_token: secret }),
  });
  if (!r?.message || r.type === "error") throw new Error(`lootlabs: ${r?.message ?? "no answer"}`);
  return `${link}${join}data=${r.message}`; // already URL-encoded by lootlabs
}

/** Asks work.ink whether the token is real, and deletes it so it works once. */
export async function workinkProof(token: string): Promise<{ proof: string; link: string } | null> {
  if (!/^[0-9a-zA-Z-]{8,80}$/.test(token)) return null;
  const r = await get(`${WORKINK}/token/isValid/${token}?deleteToken=1`);
  return r?.valid === true && r.info?.linkId != null ? { proof: token, link: String(r.info.linkId) } : null;
}

/** Asks linkvertise whether this hash came from one of the publisher's own links. */
export async function linkvertiseProof(hash: string, token: string): Promise<{ proof: string; link: string } | null> {
  if (!/^[0-9a-zA-Z]{16,128}$/.test(hash)) return null;
  const res = await fetch(`${LINKVERTISE}?token=${encodeURIComponent(token)}&hash=${hash}`, { method: "POST", signal: AbortSignal.timeout(8_000) });
  const body = (await res.text()).trim();
  if (res.ok && (/^"?true"?$/i.test(body) || /"(status|valid)"\s*:\s*true/.test(body))) return { proof: hash, link: "" };
  console.warn("linkvertise said no:", res.status, body.slice(0, 120));
  return null;
}
