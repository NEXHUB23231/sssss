// NEXUS SCRIPTS loader API (Supabase Edge Function, all GET):
//   /api/health                              platform status for the website
//   /api/loader[?s=slug]                     the Lua loader itself
//   /api/find?place=&universe=[&s=slug]      which script fits this game
//   /api/covers                              game pictures from Roblox, by script slug
//   /api/avatars?ids=1,2                     Roblox profile pictures by user id
//   /api/check?key=&device=[&rid=&rname=&exec=]  is the key valid on this device (rid, the Roblox id, is required)
//   /api/script?s=&key=&device=&mobile=0|1   the script (only with a valid key)
//   /api/key/plans                           services and how many checkpoints each needs
//   /api/key/start[?device=&rid=&rname=]     new key session (the loader sends its HWID and player)
//   /api/key/account?s=&name=                the Roblox account the key is for
//   /api/key/status?s=                       progress, and the key once it is ready
//   /api/key/open?s=&hours=24|48[&provider=] link of the next checkpoint
//   /api/key/finish?s=&pass=[&token=]        return visit (token = work.ink token or linkvertise hash)
// Answers are always HTTP 200, because executors throw on other codes.
import { LOADER } from "./loader.ts";
import { avatars, findPlayer } from "./avatars.ts";
import { covers } from "./covers.ts";
import { linkvertiseProof, lockerLink, workinkProof } from "./providers.ts";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const PUBLIC_API = `${Deno.env.get("PUBLIC_SUPABASE_URL") ?? SUPABASE_URL}/functions/v1/api`;

const headers = { "access-control-allow-origin": "*", "cache-control": "no-store" };
const json = (data: unknown) => Response.json(data, { headers });
const fail = (error: string) => json({ ok: false, error });

async function db(path: string, body?: unknown) {
  const res = await fetch(`${SUPABASE_URL}/rest/v1/${path}`, {
    method: body ? "POST" : "GET",
    headers: { apikey: SERVICE_KEY, authorization: `Bearer ${SERVICE_KEY}`, "content-type": "application/json" },
    body: body ? JSON.stringify(body) : undefined,
  });
  if (!res.ok) throw new Error(`${path}: ${res.status} ${await res.text()}`);
  return res.json();
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers });
  if (req.method !== "GET") return fail("Use GET");
  const url = new URL(req.url);
  const q = (name: string, max = 100) => (url.searchParams.get(name) ?? "").slice(0, max);

  try {
    const seg = url.pathname.split("/").filter(Boolean);
    const route = seg[seg.length - 2] === "key" ? `key/${seg[seg.length - 1]}` : seg[seg.length - 1];
    if (route === "loader") {
      const slug = q("s").replace(/[^a-z0-9-]/g, "");
      const lua = LOADER.replace("__API__", () => PUBLIC_API).replace("__SLUG__", () => slug);
      return new Response(lua, { headers: { ...headers, "content-type": "text/plain; charset=utf-8" } });
    }

    const [settings] = await db("site_settings?select=maintenance,site_url");
    if (route === "health") return json({ ok: true, maintenance: settings.maintenance });
    if (settings.maintenance) return fail("NEXUS SCRIPTS is under maintenance. Try again later");

    if (route === "covers") {
      const list = await covers(() => db("scripts?status=eq.published&select=slug,universe_id,place_ids&limit=1000"));
      return Response.json({ ok: true, covers: list }, { headers: { ...headers, "cache-control": "public, max-age=1800" } });
    }
    if (route === "find") {
      const script = await db("rpc/loader_find", { p_place: q("place"), p_universe: q("universe"), p_slug: q("s") });
      if (!script) return fail("This game is not supported yet");
      return json({ ok: true, ...script, site: settings.site_url });
    }
    if (route === "avatars") return json({ ok: true, avatars: await avatars(q("ids", 2200).split(",")) });

    // who uses the key, for the admin panel; a problem here never stops the player
    const seen = async () => {
      if (!q("key") || !q("rid")) return;
      await db("rpc/loader_seen", { p_key: q("key"), p_device: q("device", 200), p_roblox_id: q("rid"), p_roblox_name: q("rname"), p_executor: q("exec"), p_slug: route === "script" ? q("s") : "" }).catch((e) => console.error(e));
    };
    if ((route === "check" || route === "script") && q("key") && !/^[1-9][0-9]{0,19}$/.test(q("rid"))) {
      return fail("Your Roblox account was not recognised. Run the loader again");
    }
    if (route === "check") {
      const r = await db("rpc/loader_check", { p_key: q("key"), p_device: q("device", 200) });
      if (r.ok) await seen();
      return json(r);
    }
    if (route === "script") {
      const r = await db("rpc/loader_script", {
        p_slug: q("s"), p_key: q("key"), p_device: q("device", 200), p_mobile: q("mobile") === "1",
      });
      if (r.ok) await seen();
      return json(r);
    }

    if (route === "key/plans") return json(await db("rpc/key_plans", {}));
    if (route === "key/status") return json(await db("rpc/key_status", { p_token: q("s") }));
    if (route === "key/start") {
      const ip = (req.headers.get("x-forwarded-for") ?? "").split(",")[0].trim();
      const r = await db("rpc/key_start", { p_device: q("device", 200), p_ip: ip });
      if (r.ok && /^[1-9][0-9]{0,19}$/.test(q("rid")) && /^[A-Za-z0-9_]{1,30}$/.test(q("rname"))) {
        await db("rpc/key_account", { p_token: r.token, p_roblox_id: q("rid"), p_roblox_name: q("rname") });
      }
      return json(r);
    }
    if (route === "key/account") {
      const player = await findPlayer(q("name").trim().replace(/^@/, ""));
      if (!player) return fail("There is no Roblox account with that username");
      return json(await db("rpc/key_account", { p_token: q("s"), p_roblox_id: player.id, p_roblox_name: player.name }));
    }
    if (route === "key/open") {
      const r = await db("rpc/key_open", { p_token: q("s"), p_hours: Number(q("hours")) || 0, p_provider: q("provider") });
      if (!r.link) return json(r); // the key, or an error
      const back = `${settings.site_url}/key?s=${q("s")}&pass=${r.pass}`;
      try {
        const secret = await db("rpc/key_secret", { p_provider: r.provider });
        return json({ ok: true, url: await lockerLink(r.provider, r.link, back, secret) });
      } catch (e) {
        console.error(e);
        return fail("This checkpoint is not working right now. Try again later");
      }
    }
    if (route === "key/finish") {
      const args = { p_token: q("s"), p_pass: q("pass") };
      const expect = await db("rpc/key_expect", args);
      if (!expect.ok) return json(expect);
      const w = expect.provider === "workink" ? await workinkProof(q("token"))
        : expect.provider === "linkvertise" ? await linkvertiseProof(q("token", 200), await db("rpc/key_secret", { p_provider: "linkvertise" })) : null;
      return json(await db("rpc/key_pass", { ...args, p_proof: w?.proof ?? "", p_link_id: w?.link ?? "" }));
    }
    return fail("Unknown address");
  } catch (e) {
    console.error(e);
    return fail("Server error. Try again in a moment");
  }
});
