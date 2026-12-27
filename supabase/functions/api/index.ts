// NEXUS SCRIPTS loader API (Supabase Edge Function, GET unless it says POST):
//   /api/health                              platform status for the website
//   /api/ui?s=menu|premium|keywindow|premiere|update  NEXUSHUB UI for the loader
//   /api/loader[?s=slug]                     the Lua loader itself
//   /api/premium[?s=slug]                    the same loader for Premium keys
//   /api/find?place=&universe=[&s=slug&tier=premium]  which script fits this game
//   /api/news                                the global announcement, or null
//   /api/covers                              game pictures from Roblox, by script slug
//   /api/avatars?ids=1,2                     Roblox profile pictures by user id
//   /api/check?key=&device=[&rid=&rname=&exec=]  is the key valid on this device (rid, the Roblox id, is required)
//   /api/mine?device=&rid=                  the Premium key this device already uses, so it is not asked for
//   /api/script?s=&key=&device=&mobile=0|1   the script (only with a valid key)
//   /api/key/plans                           services and how many checkpoints each needs
//   /api/key/guard                           must this visitor turn off a VPN or ad blocker first
//   /api/key/captcha?s=                      a new puzzle, or human: true when this session has passed
//   /api/key/human?s=&x=                     the answer to the puzzle
//   /api/key/start[?device=&rid=&rname=]     new key session (the loader sends its HWID and player)
//   /api/key/account?s=&name=                the Roblox account the key is for
//   /api/key/status?s=                       progress, and the key once it is ready
//   /api/key/open?s=&hours=24|48[&provider=] link of the next checkpoint
//   /api/key/finish?s=&pass=[&token=]        return visit (token = work.ink token or linkvertise hash)
//   /api/trial/start?device=&rid=&rname=     24 hours of Premium, once for each player (the loader)
//   /api/trial/start?name=                   the same on the website; the key locks to the first device
//   /api/shop/start?name=&plan=              new order for Premium
//   /api/shop/check?s=                       looks for the purchase on Roblox
//   /api/live?device=&rid=&rname=&dname=&game=  I am online; answers with news for this player (executors without request)
//   /api/live/vote?device=&rid=&poll=&answer=  and  /api/live/join?device=&rid=&giveaway=
//   POST /api/admin {key, device, action, data}  the admin panel in the game (/ui/admin.lua on the website)
// Answers are always HTTP 200, because executors throw on other codes.
import { LOADER } from "./loader.ts";
import { PREMIUM } from "./premium.ts";
import { puzzle } from "./captcha.ts";
import { avatars, findPlayer, ownsPass } from "./avatars.ts";
import { covers } from "./covers.ts";
import { clientIp, country, usesVpn } from "./guard.ts";
import { linkvertiseProof, lockerLink, workinkProof } from "./providers.ts";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const PUBLIC_API = `${Deno.env.get("PUBLIC_SUPABASE_URL") ?? SUPABASE_URL}/functions/v1/api`;

/** The key of the website, public anyway: loaders use it to say that they are online. */
function publicKey() {
  try {
    const keys = JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") ?? "{}");
    if (keys.default) return String(keys.default);
  } catch { /* an older project */ }
  return Deno.env.get("SUPABASE_ANON_KEY") ?? "";
}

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

/** One click in the admin panel. The database checks the admin key before it does anything. */
async function gameAdmin(req: Request) {
  const text = await req.text();
  if (text.length > 10_000) return fail("This is too long");
  let b;
  try { b = JSON.parse(text); } catch { return fail("Unexpected request"); }
  const data = b?.data && typeof b.data === "object" && !Array.isArray(b.data) ? { ...b.data } : {};
  const action = String(b?.action ?? "");
  delete data.user_id;
  if (data.user && ["ban", "keys.give", "announce"].includes(action)) {
    const player = await findPlayer(String(data.user).trim().replace(/^@/, ""));
    if (!player) return fail("There is no Roblox account with that username");
    data.user = player.name;
    data.user_id = player.id;
  }
  const r = await db("rpc/game_admin", { p_key: String(b?.key ?? "").slice(0, 100), p_device: String(b?.device ?? "").slice(0, 200), p_action: action, p_data: data });
  if (r.denied) await new Promise((done) => setTimeout(done, 1000)); // slows guessing down
  return json(r);
}

/** The announcement for everyone; a problem here never stops the loader. */
async function news() {
  try {
    const [n] = await db("announcements?global=is.true&or=(ends_at.is.null,ends_at.gt.now)&order=created_at.desc&limit=1&select=id,title,body");
    return n ? { id: n.id, title: n.title, body: [...n.body].slice(0, 300).join("") } : null;
  } catch (e) {
    console.error(e);
    return null;
  }
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers });
  const url = new URL(req.url);
  if (req.method === "POST" && url.pathname.endsWith("/admin")) {
    return gameAdmin(req).catch((e) => { console.error(e); return fail("Server error. Try again in a moment"); });
  }
  if (req.method !== "GET") return fail("Use GET");
  const q = (name: string, max = 100) => (url.searchParams.get(name) ?? "").slice(0, max);

  try {
    const seg = url.pathname.split("/").filter(Boolean);
    const group = seg[seg.length - 2];
    const route = ["key", "shop", "trial", "live"].includes(group) ? `${group}/${seg[seg.length - 1]}` : seg[seg.length - 1];
    if (route === "loader" || route === "premium") {
      const slug = q("s").replace(/[^a-z0-9-]/g, "");
      const lua = LOADER.replace("__API__", () => PUBLIC_API).replace("__SLUG__", () => slug).replace("__TIER__", () => route)
        .replace("__REST__", () => PUBLIC_API.replace("/functions/v1/api", "/rest/v1")).replace("__ANON__", publicKey);
      return new Response(lua, { headers: { ...headers, "content-type": "text/plain; charset=utf-8" } });
    }

    const [settings] = await db("site_settings?select=maintenance,site_url,block_vpn,block_adblock,captcha,shop_open,trial_on");
    if (route === "health") return json({ ok: true, maintenance: settings.maintenance });
    if (route === "ui") { // second way to the menu files, for executors that cannot open the website
      const file = await fetch(`${settings.site_url}/ui/${["menu", "premium", "premiere", "update", "admin"].find((x) => x === q("s")) ?? "keywindow"}.lua`);
      return new Response(file.body, { headers: { ...headers, "content-type": "text/plain; charset=utf-8" } });
    }
    if (settings.maintenance) return fail("NEXUS SCRIPTS is under maintenance. Try again later");

    if (route === "covers") {
      const list = await covers(async () => {
        const [scripts, wanted] = await Promise.all([db("scripts?status=eq.published&select=slug,universe_id,place_ids&limit=1000"), db("game_requests?status=neq.rejected&select=id,place_id&order=created_at.desc&limit=60")]);
        return [...scripts, ...wanted.map((r: { id: string; place_id: string }) => ({ slug: `request-${r.id}`, universe_id: null, place_ids: [r.place_id] }))];
      });
      return Response.json({ ok: true, covers: list }, { headers: { ...headers, "cache-control": "public, max-age=1800" } });
    }
    // banned players, and everybody while the loader is closed from the game panel
    if (["find", "check", "script", "trial/start", "key/start"].includes(route)) {
      const block = await db("rpc/loader_gate", { p_device: q("device", 200), p_roblox_id: q("rid"), p_closed: !route.startsWith("key") });
      if (block) {
        const why = block.type === "ban" ? "You are banned" : "The loader is closed";
        return json({ ok: false, kind: "blocked", block, site: settings.site_url, error: why + (block.reason ? `: ${block.reason}` : "") });
      }
    }
    if (route === "live") return json({ ok: true, events: await db("rpc/live", { p_device: q("device", 200), p_id: q("rid"), p_name: q("rname"), p_display: q("dname"), p_game: q("game") }) });
    if (route === "live/vote") return json(await db("rpc/live_vote", { p_device: q("device", 200), p_id: q("rid"), p_poll: q("poll"), p_answer: Number(q("answer")) || 0 }));
    if (route === "live/join") return json(await db("rpc/live_join", { p_device: q("device", 200), p_id: q("rid"), p_giveaway: q("giveaway"), p_ip: clientIp(req) }));
    if (route === "find") {
      const [script, latest] = await Promise.all([db("rpc/loader_find", { p_place: q("place"), p_universe: q("universe"), p_slug: q("s"), p_premium: q("tier") === "premium" }), news()]);
      if (!script) return json({ ok: false, error: "This game is not supported yet", news: latest });
      return json({ ok: true, ...script, trial: settings.trial_on, site: settings.site_url, news: latest });
    }
    if (route === "news") return json({ ok: true, news: await news() });
    if (route === "avatars") return json({ ok: true, avatars: await avatars(q("ids", 2200).split(",")) });

    // players by country, for the map in the admin panel
    const place = async (id: string) => {
      if (country(req) && /^[1-9][0-9]{0,19}$/.test(id)) await db("rpc/player_seen", { p_roblox_id: id, p_country: country(req) }).catch((e) => console.error(e));
    };
    // who uses the key, for the admin panel; a problem here never stops the player
    const seen = async () => {
      if (!q("key") || !q("rid")) return;
      await db("rpc/loader_seen", { p_key: q("key"), p_device: q("device", 200), p_roblox_id: q("rid"), p_roblox_name: q("rname"), p_executor: q("exec"), p_slug: route === "script" ? q("s") : "" }).catch((e) => console.error(e));
      await place(q("rid"));
    };
    if ((route === "check" || route === "script") && q("key") && !/^[1-9][0-9]{0,19}$/.test(q("rid"))) {
      return fail("Your Roblox account was not recognised. Run the loader again");
    }
    if ((route === "check" || route === "script") && /^\s*NEXUS-PREMIUM/i.test(q("key"))) { // a trial key: one account, one device
      const problem = await db("rpc/trial_bind", { p_key: q("key"), p_device: q("device", 200), p_roblox_id: q("rid") });
      if (problem) return fail(problem);
    }
    if (route === "mine") return json({ ok: true, key: await db("rpc/device_premium", { p_device: q("device", 200), p_roblox_id: q("rid") }) });
    if (route === "check") {
      const r = await db("rpc/loader_check", { p_key: q("key"), p_device: q("device", 200) });
      if (r.ok) await seen();
      return json(r);
    }
    if (route === "script") {
      const r = await db("rpc/loader_script", {
        p_slug: q("s"), p_key: q("key"), p_device: q("device", 200), p_mobile: q("mobile") === "1",
      });
      if (!r.ok) return json(r);
      await seen();
      const plan = q("key") ? await db("rpc/premium_plan", { p_key: q("key") }) : null;
      return json(plan ? { ...r, premium: { plan, code: PREMIUM } } : r);
    }

    if (route === "trial/start") {
      if (!settings.trial_on) return fail("There is no trial right now");
      if (await usesVpn(clientIp(req), db)) return fail("Turn off your VPN or proxy to start the trial"); // always, whatever block_vpn says
      let player = { id: q("rid"), name: q("rname") };
      if (q("name")) {
        const found = await findPlayer(q("name").trim().replace(/^@/, ""));
        if (!found) return fail("There is no Roblox account with that username");
        player = found;
      } else if (!q("device") || !/^[1-9][0-9]{0,19}$/.test(player.id) || !/^[A-Za-z0-9_]{1,30}$/.test(player.name)) {
        return fail("Your Roblox account was not recognised. Run the loader again");
      }
      return json(await db("rpc/trial_start", { p_device: q("name") ? "" : q("device", 200), p_roblox_id: player.id, p_roblox_name: player.name, p_ip: clientIp(req) }));
    }
    if (route === "shop/start") {
      const [plan] = await db(`premium_plans?id=eq.${encodeURIComponent(q("plan").replace(/[^a-z]/g, ""))}&select=id,pass`);
      if (!settings.shop_open || !plan?.pass) return fail("The shop is closed right now");
      const player = await findPlayer(q("name").trim().replace(/^@/, ""));
      if (!player) return fail("There is no Roblox account with that username");
      return json(await db("rpc/shop_start", { p_plan: plan.id, p_roblox_id: player.id, p_roblox_name: player.name, p_had_pass: await ownsPass(player.id, plan.pass), p_ip: clientIp(req) }));
    }
    if (route === "shop/check") {
      const o = await db("rpc/shop_order", { p_token: q("s") });
      if (!o.ok || o.status === "done" || o.status === "rejected") return json(o);
      return json(await db("rpc/shop_check", { p_token: q("s"), p_has_pass: await ownsPass(o.roblox_id, o.pass) }));
    }
    if (route === "key/plans") return json(await db("rpc/key_plans", {}));
    if (route === "key/status") return json(await db("rpc/key_status", { p_token: q("s") }));
    if (route === "key/guard") return json({ ok: true, vpn: settings.block_vpn && await usesVpn(clientIp(req), db), adblock: settings.block_adblock, captcha: settings.captcha });
    if (route === "key/captcha") {
      const p = await puzzle();
      const r = await db("rpc/captcha_new", { p_token: q("s"), p_x: p.x });
      return json(r.ok && !r.human ? { ...r, ...p.view } : r);
    }
    if (route === "key/human") {
      const x = Number(q("x") || "NaN");
      const human = await db("rpc/captcha_answer", { p_token: q("s"), p_x: Number.isFinite(x) ? x : null });
      return human ? json({ ok: true }) : fail("That was not the right place. Try this one");
    }
    if (route === "key/start") {
      const r = await db("rpc/key_start", { p_device: q("device", 200), p_ip: clientIp(req) });
      if (r.ok && /^[1-9][0-9]{0,19}$/.test(q("rid")) && /^[A-Za-z0-9_]{1,30}$/.test(q("rname"))) {
        await db("rpc/key_account", { p_token: r.token, p_roblox_id: q("rid"), p_roblox_name: q("rname") });
      }
      return json(r);
    }
    if (route === "key/account") {
      const player = await findPlayer(q("name").trim().replace(/^@/, ""));
      if (!player) return fail("There is no Roblox account with that username");
      if (await db("rpc/loader_gate", { p_device: "", p_roblox_id: player.id, p_closed: false })) return fail("This Roblox account is banned");
      const r = await db("rpc/key_account", { p_token: q("s"), p_roblox_id: player.id, p_roblox_name: player.name });
      if (r.ok) await place(String(player.id));
      return json(r);
    }
    if (route === "key/open") {
      if (settings.block_vpn && await usesVpn(clientIp(req), db)) return fail("Turn off your VPN or proxy to get a key");
      if (settings.captcha && !(await db("rpc/captcha_passed", { p_token: q("s") }))) return fail("Tick “I am not a robot” first");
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
