import { useCallback, useEffect, useState, type FormEvent } from "react";
import { Link } from "react-router-dom";
import { Bell, ExternalLink, EyeOff, Gauge, Gem, Lock, Zap, type LucideIcon } from "lucide-react";
import { API, loaderCode, rpc, run, supabase } from "../lib/supabase";
import { dateTime, type Plan } from "../lib/types";
import { useAction, useApp, useLoad } from "../lib/state";
import { RobloxAvatar, useAvatars } from "../components/Roblox";
import { ORDER, TRIAL } from "../lib/premium";
import { loadScripts } from "./Home";
import { ActiveKey } from "./Key";
import { Badge, Button, Card, CopyButton, Field, LinkButton, Loaded, PageHead, buttonClass, useTitle } from "../components/ui";

type Order = { token: string; status: "open" | "waiting" | "done" | "rejected"; roblox_id: string; roblox_name: string; pass: string; price: number; email: boolean; instant: boolean; owned: boolean; plan: string; expires_at: string | null; key: string | null };
const STORE = ORDER;
const recall = () => { try { return localStorage.getItem(STORE); } catch { return null; } };
const keep = (token: string | null) => { try { token ? localStorage.setItem(STORE, token) : localStorage.removeItem(STORE); } catch { /* private mode */ } };
const answer = async (route: string, params: Record<string, string>) => {
  const r = await (await fetch(`${API}/shop/${route}?${new URLSearchParams(params)}`)).json() as Order & { ok: boolean; error?: string };
  if (!r.ok) throw new Error(r.error ?? "Something went wrong. Try again");
  return r;
};

const perks: [LucideIcon, string, string][] = [
  [Zap, "No checkpoints", "One key for every script. No ads, no waiting."],
  [Lock, "Premium scripts", "Scripts that open only with a Premium key."],
  [Gem, "Premium menu", "A different, bigger menu made only for Premium: seven colours, six backgrounds, quick search, pinned options and saved profiles."],
  [Gauge, "FPS boost and full bright", "Turn off effects and dark places. A wider view too."],
  [EyeOff, "Hide my name", "For videos and streams, in the menu and above your head."],
  [Bell, "Discord report", "Your stats sent to your own channel while you are away."],
];
const priceOf = (p: Plan) => (p.price && p.pass ? p.price : null);

export function Shop() {
  useTitle("Premium");
  const { settings } = useApp();
  const plans = useLoad(() => run<Plan[]>(supabase.from("premium_plans").select().order("position")));
  const scripts = useLoad(loadScripts);
  const [picked, setPicked] = useState("month");
  const [order, setOrder] = useState<Order>();
  const [buying, setBuying] = useState(false);
  const load = useCallback(async () => {
    const token = recall();
    if (!token) return;
    const r = await rpc<Order & { ok: boolean }>("shop_order", { p_token: token }).catch(() => null);
    if (r?.ok) setOrder(r); else if (r) keep(null);
  }, []);
  useEffect(() => { void load(); }, [load]);
  // an order that waits for us: the key shows up without a refresh
  const waiting = order?.status === "waiting";
  useEffect(() => { if (!waiting) return; const t = setInterval(load, 30_000); return () => clearInterval(t); }, [waiting, load]);
  const plan = plans.data?.find((p) => p.id === picked), ready = !!settings?.shop_open && !!plan && !!priceOf(plan);
  return (
    <>
      <PageHead title="NEXUS Premium">Skip the checkpoints and get the Premium menu in every script.</PageHead>
      {(buying || order) && <Checkout plan={plan} order={order} setOrder={setOrder} onLeave={() => { keep(null); setOrder(undefined); setBuying(false); }} />}
      <div className="gold panel grid overflow-hidden lg:grid-cols-[1.15fr_1fr]">
        <Loaded load={plans}>{(list) => <div className="p-6 sm:p-9">
          <fieldset><legend className="mb-5 text-xl font-semibold">How long do you want it?</legend>
            <div className="grid gap-3 sm:grid-cols-2">{list.map((p) => (
              <label key={p.id} className={`plan ${p.id === picked ? "is-on" : ""}`}><input type="radio" name="plan" className="sr-only" checked={p.id === picked} onChange={() => setPicked(p.id)} />
                <span className="block text-lg font-semibold">{p.name}</span><span className="mt-1 block text-mute">{priceOf(p) ? `${p.price.toLocaleString("en-US")} Robux` : "Coming soon"}</span></label>))}</div></fieldset>
          <button type="button" className="goldbtn mt-6 w-full" disabled={!ready || (buying && !order) || (!!order && order.status !== "done")} onClick={() => { setOrder(undefined); setBuying(true); window.scrollTo({ top: 0, behavior: "smooth" }); }}>{ready ? `Get Premium for ${plan.name === "Lifetime" ? "life" : plan.name}` : "Opens soon"}</button>
          <p className="mt-4 text-sm text-mute">Already have Premium? A new plan is added to the time you have left, on the same key.</p></div>}</Loaded>
        <ul className="space-y-5 border-line p-6 max-lg:border-t sm:p-9 lg:border-l">{perks.filter(([, title]) => title !== "Premium scripts" || scripts.data?.some((x) => x.premium)).map(([Icon, title, text]) => <li key={title} className="flex gap-4"><Icon size={22} className="goldtext mt-0.5 shrink-0" aria-hidden="true" /><span><span className="block font-semibold">{title}</span><span className="mt-0.5 block text-mute">{text}</span></span></li>)}</ul>
      </div>
      {settings?.trial_on && <Trial />}
      <Card className="mt-5"><h2 className="text-xl font-semibold">Loader</h2>
        <p className="mb-5 mt-2 max-w-2xl text-mute">One loader for free and Premium keys. Join a supported game, run it and paste your key. With a Premium key it opens the Premium scripts and menu.</p>
        <code className="block rounded-2xl border border-line2 bg-black/40 p-4 font-mono text-sm [overflow-wrap:anywhere]">{loaderCode()}</code>
        <CopyButton text={loaderCode()} label="Copy loader" className="mt-4" /></Card>
      <div className="mt-5 grid gap-5 lg:grid-cols-2">
        <Card className="flex flex-col"><h2 className="text-lg font-semibold">Free key</h2><p className="mb-5 mt-2 text-mute">Every free script for 24 or 48 hours. You do a few checkpoints each time.</p><LinkButton to="/key" kind="ghost" className="mt-auto self-start">Get a free key</LinkButton></Card>
        <Card className="text-mute"><h2 className="mb-2 text-lg font-semibold text-ink">Before you buy</h2>
          <p>One key works on one device. Lifetime means for as long as NEXUS SCRIPTS is running. Games change, so a script can stop working until it is updated. Using scripts can break the Roblox Terms of Use, so your account may be at risk. Need help? <Link to="/account/support" className="text-link hover:underline">Write to support</Link>.</p></Card></div>
    </>
  );
}

type TrialKey = { key: string; expires_at: string; roblox_id: string; roblox_name: string };
/** One free day of Premium. The server allows it once for each Roblox account, device and network, without a VPN. */
function Trial() {
  const { act, busy } = useAction();
  const [name, setName] = useState("");
  const [mine, setMine] = useState<TrialKey | null>(() => { try { return JSON.parse(localStorage.getItem(TRIAL) ?? "null"); } catch { return null; } });
  const [, tick] = useState(0);
  const start = (e: FormEvent) => { e.preventDefault(); void act(async () => {
    const r = await (await fetch(`${API}/trial/start?${new URLSearchParams({ name: name.trim() })}`)).json() as TrialKey & { ok: boolean; error?: string };
    if (!r.ok) throw new Error(r.error ?? "Something went wrong. Try again");
    const k = { key: r.key, expires_at: r.expires_at, roblox_id: r.roblox_id, roblox_name: r.roblox_name };
    try { localStorage.setItem(TRIAL, JSON.stringify(k)); } catch { /* private mode */ }
    setMine(k);
  }, "Your trial key is ready"); };
  if (mine && Date.parse(mine.expires_at) > Date.now()) return <Card className="mt-5">
    <h2 className="mb-5 text-xl font-semibold">Your 24 hour trial</h2>
    <ActiveKey k={{ ...mine, hours: 24 }} onExpire={() => tick((n) => n + 1)} />
    <p className="mt-4 text-sm text-mute">The key works only on {mine.roblox_name} and locks to the first device you use it on. Run the loader below and paste it.</p></Card>;
  return <Card className="mt-5"><h2 className="text-xl font-semibold">Try it for 24 hours</h2>
    <p className="mb-5 mt-2 max-w-2xl text-mute">{mine ? "Your trial has ended. Pick a plan above to keep Premium." : "Free, once for each Roblox account, device and network. Turn off your VPN first."}</p>
    {!mine && <form onSubmit={start} className="flex max-w-2xl gap-3 max-sm:flex-col"><input aria-label="Roblox username" required minLength={3} maxLength={21} pattern="@?[A-Za-z0-9_]{3,20}" title="3 to 20 letters, numbers or _" autoComplete="off" autoCapitalize="none" spellCheck={false} placeholder="Roblox username" className="field" value={name} onChange={(e) => setName(e.target.value)} />
      <Button type="submit" busy={busy} className="shrink-0">Get my trial key</Button></form>}</Card>;
}

function Checkout({ plan, order, setOrder, onLeave }: { plan?: Plan; order?: Order; setOrder: (o: Order) => void; onLeave: () => void }) {
  const { act, busy } = useAction();
  const [name, setName] = useState(""), [email, setEmail] = useState("");
  const avatar = useAvatars(order ? [order.roblox_id] : []);
  const start = (e: FormEvent) => { e.preventDefault(); void act(async () => { const o = await answer("start", { name: name.trim(), plan: plan?.id ?? "" }); keep(o.token); setOrder(o); }); };
  const check = () => act(async () => setOrder(await answer("check", { s: order!.token })));
  const send = (e: FormEvent) => { e.preventDefault(); void act(async () => { await rpc("shop_email", { p_token: order!.token, p_email: email }); setOrder({ ...order!, email: true }); }, "Email saved"); };
  const head = "text-2xl font-semibold tracking-tight sm:text-4xl";
  return (
    <section aria-live="polite" className="panel mb-5 p-6 sm:p-10">
      {order && <div className="mb-7 flex flex-wrap items-center gap-3"><RobloxAvatar src={avatar[order.roblox_id]} name={order.roblox_name} size={52} premium={order.status === "done"} /><span className="mr-auto"><span className="block text-sm text-mute">Premium, {order.plan}, for</span><span className="block font-semibold">{order.roblox_name}</span></span>
        {order.status === "done" && <Badge tone="active">Paid</Badge>}{order.status === "waiting" && <Badge tone="updating">Waiting for us</Badge>}</div>}
      {!order && <form onSubmit={start}><h2 className={head}>Which Roblox account will pay?</h2>
        {plan && <p className="mt-3 font-medium">Premium, {plan.name}: {plan.price.toLocaleString("en-US")} Robux</p>}
        <p className="mb-6 mt-3 max-w-2xl text-mute">For a key right after the purchase, first open Roblox settings, Privacy, and let everyone see your inventory. If you keep it private, we check your purchase by hand.</p>
        <div className="flex gap-3 max-sm:flex-col"><input aria-label="Roblox username" required minLength={3} maxLength={21} pattern="@?[A-Za-z0-9_]{3,20}" title="3 to 20 letters, numbers or _" autoComplete="off" autoCapitalize="none" spellCheck={false} placeholder="Roblox username" className="field" value={name} onChange={(e) => setName(e.target.value)} />
          <Button type="submit" busy={busy}>Continue</Button><Button kind="ghost" onClick={onLeave}>Cancel</Button></div></form>}
      {order?.status === "open" && <><h2 className={head}>Buy the pass on Roblox</h2>
        <p className="mb-6 mt-3 max-w-2xl text-mute">It costs {order.price.toLocaleString("en-US")} Robux. Buy it as {order.roblox_name}, then come back and press the second button. {order.instant ? "Your key shows up here at once." : order.owned ? "This account already has the pass: open your Roblox inventory, delete the pass there, then start this order again and buy it once more." : "Roblox does not let us see your purchase, so we check it by hand."}</p>
        <div className="flex flex-wrap gap-3 max-sm:flex-col"><a className={buttonClass("main")} href={`https://www.roblox.com/game-pass/${order.pass}`} target="_blank" rel="noreferrer"><ExternalLink size={16} aria-hidden="true" />Open the pass</a>
          <Button kind="ghost" busy={busy} onClick={check}>I bought it</Button><Button kind="ghost" onClick={onLeave}>Cancel</Button></div></>}
      {order?.status === "waiting" && <><h2 className={head}>We are checking your purchase</h2>
        <p className="mb-6 mt-3 max-w-2xl text-mute">The key shows up on this page, in this browser, once we have seen the payment. {order.email ? "We will also send it to your email." : "Leave your email and we will send it there too."}</p>
        {!order.email && <form onSubmit={send} className="grid max-w-xl items-end gap-3 sm:grid-cols-[1fr_auto]"><Field label="Email">{(id) => <input id={id} type="email" required maxLength={254} autoComplete="email" placeholder="you@gmail.com" className="field" value={email} onChange={(e) => setEmail(e.target.value)} />}</Field><Button type="submit" busy={busy}>Save</Button></form>}</>}
      {order?.status === "done" && order.key && <><h2 className={head}>Thank you, here is your key</h2>
        <code className="mt-6 block rounded-2xl border border-line2 bg-black/40 p-4 font-mono text-lg font-semibold [overflow-wrap:anywhere] sm:text-xl">{order.key}</code>
        <div className="mt-4 flex flex-wrap items-center gap-x-5 gap-y-3"><CopyButton text={order.key} label="Copy key" kind="main" /><CopyButton text={loaderCode()} label="Copy loader" /></div><p className="mt-4 text-sm text-mute">{order.expires_at ? `Works until ${dateTime(order.expires_at)}. ` : "Does not run out. "}Save the key somewhere safe. It locks to the first device you use it on.</p></>}
      {order?.status === "rejected" && <><h2 className={head}>We could not find this purchase</h2>
        <p className="mb-6 mt-3 max-w-2xl text-mute">If you did pay, <Link to="/account/support" className="text-link hover:underline">write to support</Link> with your Roblox username and the time of the purchase.</p><Button kind="ghost" onClick={onLeave}>Start over</Button></>}
    </section>
  );
}
