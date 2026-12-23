// NEXUS SCRIPTS loader API (Supabase Edge Function, all GET):
//   /api/health                              platform status for the website
//   /api/loader[?s=slug]                     the Lua loader itself
//   /api/find?place=&universe=[&s=slug]      which script fits this game
//   /api/check?key=&device=                  is the key valid on this device
//   /api/script?s=&key=&device=&mobile=0|1   the script (only with a valid key)
//   /api/gate/start?gate=TOKEN                 build the work.ink/lootlabs link
//   /api/gate/finish?gate=TOKEN[&token=&data=]  issue the key after the link
// Answers are always HTTP 200, because executors throw on other codes.
import { LOADER } from "./loader.ts";
import { buildLockerUrl, verifyCompletion } from "./providers.ts";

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
    const route = seg[seg.length - 2] === "gate" ? `gate/${seg[seg.length - 1]}` : seg[seg.length - 1];
    if (route === "loader") {
      const slug = q("s").replace(/[^a-z0-9-]/g, "");
      const lua = LOADER.replace("__API__", () => PUBLIC_API).replace("__SLUG__", () => slug);
      return new Response(lua, { headers: { ...headers, "content-type": "text/plain; charset=utf-8" } });
    }

    const [settings] = await db("site_settings?select=maintenance,site_url,lootlabs_tier,key_strict");
    if (route === "health") return json({ ok: true, maintenance: settings.maintenance });
    if (settings.maintenance) return fail("NEXUS SCRIPTS is under maintenance. Try again later");

    if (route === "find") {
      const script = await db("rpc/loader_find", { p_place: q("place"), p_universe: q("universe"), p_slug: q("s") });
      if (!script) return fail("This game is not supported yet");
      return json({ ok: true, ...script, site: settings.site_url });
    }
    if (route === "check") return json(await db("rpc/loader_check", { p_key: q("key"), p_device: q("device", 200) }));
    if (route === "script") {
      return json(await db("rpc/loader_script", {
        p_slug: q("s"), p_key: q("key"), p_device: q("device", 200), p_mobile: q("mobile") === "1",
      }));
    }

    if (route === "gate/start" || route === "gate/finish") {
      const token = q("gate", 80);
      const [gate] = await db(`key_gates?token=eq.${encodeURIComponent(token)}&select=token,provider,status,expires_at`);
      if (!gate) return fail("Unknown unlock link — start again from the key page");
      const [secret] = await db("private_config?select=workink_token,lootlabs_token");
      const cfg = { workink_token: secret.workink_token, lootlabs_token: secret.lootlabs_token,
        lootlabs_tier: settings.lootlabs_tier, strict: settings.key_strict };
      if (route === "gate/start") {
        if (new Date(gate.expires_at) <= new Date()) return fail("This unlock expired — start again");
        const dest = `${(settings.site_url || url.origin).replace(/\/+$/, "")}/unlock?gate=${gate.token}`;
        return json({ ok: true, url: await buildLockerUrl(gate.provider, dest, cfg) });
      }
      if (!(await verifyCompletion(gate.provider, url.searchParams, cfg))) {
        return fail("We could not confirm you finished the link. Please complete every step");
      }
      return json(await db("rpc/issue_key_for_gate", { p_token: token }));
    }
    return fail("Unknown address");
  } catch (e) {
    console.error(e);
    return fail("Server error. Try again in a moment");
  }
});
