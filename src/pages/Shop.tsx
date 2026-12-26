import { useCallback, useEffect, useState, type FormEvent } from "react";
import { Link } from "react-router-dom";
import { Check, ExternalLink, Infinity as Forever, KeyRound, LayoutDashboard, type LucideIcon } from "lucide-react";
import { API, rpc } from "../lib/supabase";
import { useAction, useApp } from "../lib/state";
import { RobloxAvatar, useAvatars } from "../components/Roblox";
import { Badge, Button, Card, CopyButton, Field, LinkButton, PageHead, buttonClass, useTitle } from "../components/ui";

type Order = { token: string; status: "open" | "waiting" | "done" | "rejected"; roblox_id: string; roblox_name: string; pass: string; price: number; email: boolean; instant: boolean; key: string | null };
const STORE = "nexus-order";
const recall = () => { try { return localStorage.getItem(STORE); } catch { return null; } };
const keep = (token: string | null) => { try { token ? localStorage.setItem(STORE, token) : localStorage.removeItem(STORE); } catch { /* private mode */ } };
const answer = async (route: string, params: Record<string, string>) => {
  const r = await (await fetch(`${API}/shop/${route}?${new URLSearchParams(params)}`)).json() as Order & { ok: boolean; error?: string };
  if (!r.ok) throw new Error(r.error ?? "Something went wrong. Try again");
  return r;
};

function Product({ icon: Icon, name, price, points, children, main, soon }: { icon: LucideIcon; name: string; price: string; points: string[]; children: React.ReactNode; main?: boolean; soon?: boolean }) {
  return (
    <section className={`panel flex flex-col p-6 sm:p-8 ${main ? "border-brand!" : ""}`}>
      <Icon size={30} className="text-link" aria-hidden="true" />
      <h2 className="mt-5 text-xl font-semibold">{name}</h2>
      <p className="mt-1 text-3xl font-semibold tracking-tight sm:text-4xl">{price}</p>
      <ul className="mb-8 mt-6 space-y-3">{points.map((p) => <li key={p} className="flex gap-3">{!soon && <Check size={18} className="mt-1 shrink-0 text-ok" aria-hidden="true" />}{p}</li>)}</ul>
      <div className="mt-auto">{children}</div>
    </section>
  );
}

export function Shop() {
  useTitle("Shop");
  const { settings } = useApp();
  const open = !!settings?.shop_open && !!settings.robux_pass;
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
  const show = buying || !!order;
  return (
    <>
      <PageHead title="Shop">Both keys open every script in the library. You pay only if you want to skip the checkpoints.</PageHead>
      {show && <Checkout order={order} setOrder={setOrder} onLeave={() => { keep(null); setOrder(undefined); setBuying(false); }} />}
      <div className="grid gap-5 lg:grid-cols-3">
        <Product icon={KeyRound} name="Free key" price="Free" points={["Works for 24 or 48 hours", "Every script, PC and mobile", "A few checkpoints each time"]}>
          <LinkButton to="/key" kind="ghost" className="w-full">Get a free key</LinkButton></Product>
        <Product main icon={Forever} name="Lifetime key" price={settings?.robux_price ? `${settings.robux_price.toLocaleString("en-US")} Robux` : "Coming soon"} points={["Pay once, the key does not run out", "No checkpoints and no ads", "Every script, new ones too", "Locked to one device"]}>
          <Button className="w-full" disabled={!open || show} onClick={() => { setBuying(true); window.scrollTo({ top: 0, behavior: "smooth" }); }}>{open ? "Buy Lifetime key" : "Opens soon"}</Button></Product>
        <Product soon icon={LayoutDashboard} name="Premium GUI" price="In the works" points={["A separate menu for Lifetime keys", "We are building it now", "No date yet"]}>
          <span className={`${buttonClass("ghost")} w-full opacity-60`}>Not ready yet</span></Product>
      </div>
      <Card className="mt-5 text-mute"><h2 className="mb-2 text-lg font-semibold text-ink">Before you buy</h2>
        <p>Lifetime means for as long as NEXUS SCRIPTS is running. Games change, so a script can stop working until it is updated. Using scripts can break the Roblox Terms of Use, so your account may be at risk. Need help? <Link to="/account/support" className="text-link hover:underline">Write to support</Link>.</p></Card>
    </>
  );
}

function Checkout({ order, setOrder, onLeave }: { order?: Order; setOrder: (o: Order) => void; onLeave: () => void }) {
  const { act, busy } = useAction();
  const [name, setName] = useState(""), [email, setEmail] = useState("");
  const avatar = useAvatars(order ? [order.roblox_id] : []);
  const start = (e: FormEvent) => { e.preventDefault(); void act(async () => { const o = await answer("start", { name: name.trim() }); keep(o.token); setOrder(o); }); };
  const check = () => act(async () => setOrder(await answer("check", { s: order!.token })));
  const send = (e: FormEvent) => { e.preventDefault(); void act(async () => { await rpc("shop_email", { p_token: order!.token, p_email: email }); setOrder({ ...order!, email: true }); }, "Email saved"); };
  const head = "text-2xl font-semibold tracking-tight sm:text-4xl";
  return (
    <section aria-live="polite" className="panel mb-5 p-6 sm:p-10">
      {order && <div className="mb-7 flex flex-wrap items-center gap-3"><RobloxAvatar src={avatar[order.roblox_id]} name={order.roblox_name} size={52} /><span className="mr-auto"><span className="block text-sm text-mute">Lifetime key for</span><span className="block font-semibold">{order.roblox_name}</span></span>
        {order.status === "done" && <Badge tone="active">Paid</Badge>}{order.status === "waiting" && <Badge tone="updating">Waiting for us</Badge>}</div>}
      {!order && <form onSubmit={start}><h2 className={head}>Which Roblox account will pay?</h2>
        <p className="mb-6 mt-3 max-w-2xl text-mute">For a key right after the purchase, first open Roblox settings, Privacy, and let everyone see your inventory. If you keep it private, we check your purchase by hand.</p>
        <div className="flex gap-3 max-sm:flex-col"><input aria-label="Roblox username" required minLength={3} maxLength={21} pattern="@?[A-Za-z0-9_]{3,20}" title="3 to 20 letters, numbers or _" autoComplete="off" autoCapitalize="none" spellCheck={false} placeholder="Roblox username" className="field" value={name} onChange={(e) => setName(e.target.value)} />
          <Button type="submit" busy={busy}>Continue</Button><Button kind="ghost" onClick={onLeave}>Cancel</Button></div></form>}
      {order?.status === "open" && <><h2 className={head}>Buy the pass on Roblox</h2>
        <p className="mb-6 mt-3 max-w-2xl text-mute">It costs {order.price.toLocaleString("en-US")} Robux. Buy it as {order.roblox_name}, then come back and press the second button. {order.instant ? "Your key shows up here at once." : "Roblox does not let us see your purchase, so we check it by hand."}</p>
        <div className="flex flex-wrap gap-3 max-sm:flex-col"><a className={buttonClass("main")} href={`https://www.roblox.com/game-pass/${order.pass}`} target="_blank" rel="noreferrer"><ExternalLink size={16} aria-hidden="true" />Open the pass</a>
          <Button kind="ghost" busy={busy} onClick={check}>I bought it</Button><Button kind="ghost" onClick={onLeave}>Cancel</Button></div></>}
      {order?.status === "waiting" && <><h2 className={head}>We are checking your purchase</h2>
        <p className="mb-6 mt-3 max-w-2xl text-mute">The key shows up on this page, in this browser, once we have seen the payment. {order.email ? "We will also send it to your email." : "Leave your email and we will send it there too."}</p>
        {!order.email && <form onSubmit={send} className="grid max-w-xl items-end gap-3 sm:grid-cols-[1fr_auto]"><Field label="Email">{(id) => <input id={id} type="email" required maxLength={254} autoComplete="email" placeholder="you@gmail.com" className="field" value={email} onChange={(e) => setEmail(e.target.value)} />}</Field><Button type="submit" busy={busy}>Save</Button></form>}</>}
      {order?.status === "done" && order.key && <><h2 className={head}>Thank you, here is your key</h2>
        <code className="mt-6 block rounded-2xl border border-line2 bg-black/40 p-4 font-mono text-lg font-semibold [overflow-wrap:anywhere] sm:text-xl">{order.key}</code>
        <div className="mt-4 flex flex-wrap items-center gap-x-5 gap-y-3"><CopyButton text={order.key} label="Copy key" kind="main" /><span className="text-sm text-mute">Save it somewhere safe. It locks to the first device you use it on.</span></div></>}
      {order?.status === "rejected" && <><h2 className={head}>We could not find this purchase</h2>
        <p className="mb-6 mt-3 max-w-2xl text-mute">If you did pay, <Link to="/account/support" className="text-link hover:underline">write to support</Link> with your Roblox username and the time of the purchase.</p><Button kind="ghost" onClick={onLeave}>Start over</Button></>}
    </section>
  );
}
