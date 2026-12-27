import { useCallback, useEffect, useRef, useState, type CSSProperties, type FormEvent, type ReactNode } from "react";
import { createPortal } from "react-dom";
import { Link, useLocation, useSearchParams } from "react-router-dom";
import { Captcha } from "../components/Captcha";
import { hasAdBlocker } from "../lib/adblock";
import { Check, ChevronDown, KeyRound, LoaderCircle, ShieldAlert } from "lucide-react";
import { LAST_KEY, setKeyUntil } from "../lib/keytime";
import { Cover } from "../components/ScriptCard";
import { usePremiumKey, type PremiumKey } from "../lib/premium";
import { loadScripts } from "./Home";
import { API, loaderCode, rpc, run, supabase } from "../lib/supabase";
import { useAction, useApp, useLoad, useToast } from "../lib/state";
import { dateTime, keyState, until, type AccessKey } from "../lib/types";
import { SERVICE, ServiceIcon, ServicePicker, checkpoints, choiceClass, type Offer, type Service } from "../components/Service";
import { RobloxAvatar, isPremiumKey, useAvatars } from "../components/Roblox";
import { Badge, Button, Card, CopyButton, Empty, Field, Loading, PageHead, useTitle } from "../components/ui";

export const loadKeys = (userId: string) =>
  run<AccessKey[]>(supabase.from("access_keys").select().eq("user_id", userId).order("created_at", { ascending: false }).limit(10));

function useNow() {
  const [now, setNow] = useState(Date.now());
  useEffect(() => { const t = setInterval(() => setNow(Date.now()), 1000); return () => clearInterval(t); }, []);
  return now;
}

/** The Roblox account a key belongs to. */
function Account({ id, name, label = "Key for", premium }: { id: string; name: string | null; label?: string; premium?: boolean }) {
  const src = useAvatars([id])[id];
  return <span className="flex items-center gap-3"><RobloxAvatar src={src} name={name} size={52} premium={premium} /><span><span className="block text-sm text-mute">{label}</span><span className="block font-semibold">{name}</span></span></span>;
}

function AccountForm({ busy, onFind }: { busy: boolean; onFind: (name: string) => void }) {
  const [name, setName] = useState(() => recall(NAME) ?? "");
  return (
    <form onSubmit={(e) => { e.preventDefault(); onFind(name.trim()); }}>
      <label htmlFor="roblox" className="block text-3xl font-semibold tracking-tight sm:text-5xl">What is your Roblox username?</label>
      <p id="roblox-hint" className="mb-7 mt-3 text-mute sm:text-lg">The key is made for this account. We never ask for your password.</p>
      <div className="flex gap-3 max-lg:flex-col"><input id="roblox" aria-describedby="roblox-hint" required minLength={3} maxLength={21} pattern="@?[A-Za-z0-9_]{3,20}" title="3 to 20 letters, numbers or _" autoComplete="off" autoCapitalize="none" spellCheck={false} placeholder="Username, not display name" className="field min-h-14 text-lg" value={name} onChange={(e) => setName(e.target.value)} /><Button type="submit" className="min-h-14!" busy={busy}>Find my account</Button></div>
      <p className="mt-3 text-sm text-mute">Had a key before? It shows up here by itself.</p>
    </form>
  );
}

/** The active key with a live countdown. */
export function ActiveKey({ k, onExpire }: { k: Pick<AccessKey, "key" | "hours" | "expires_at" | "roblox_id" | "roblox_name">; onExpire: () => void }) {
  const left = Math.max(0, Date.parse(k.expires_at) - useNow());
  const done = left === 0;
  useEffect(() => { if (done) onExpire(); }, [done, onExpire]);
  const premium = isPremiumKey(k.key), total = k.hours * 36e5, life = k.hours === 0;
  useEffect(() => setKeyUntil(k.expires_at), [k.expires_at]);
  const days = Math.floor(left / 864e5);
  const parts = [[36e5, 1000, 2], [6e4, 60, 2], [1e3, 60, 2]] as const;
  const share = life ? 1 : Math.min(1, left / total), round = 2 * Math.PI * 54;
  return (
    <div className={premium ? "gold rounded-3xl border p-5 sm:p-7" : ""}>
      <div className="flex flex-wrap items-center justify-between gap-3">
        {k.roblox_id ? <Account id={k.roblox_id} name={k.roblox_name} label={premium ? "Premium key for" : undefined} premium={premium} /> : <span className="text-mute">Works in every script</span>}
        <Badge tone="active">Active</Badge>
      </div>
      <div className="mt-6 flex items-center gap-x-8 gap-y-6 max-sm:flex-col">
        <div role={life ? undefined : "timer"} aria-label={life ? undefined : "Time left"} className="relative grid size-40 shrink-0 place-items-center">
          <svg viewBox="0 0 120 120" aria-hidden="true" className="absolute inset-0 -rotate-90"><circle cx="60" cy="60" r="54" fill="none" stroke="rgb(255 255 255 / 0.1)" strokeWidth="7" />
            <circle cx="60" cy="60" r="54" fill="none" stroke={premium ? "#e2ac36" : "var(--brand)"} strokeWidth="7" strokeLinecap="round" strokeDasharray={round} strokeDashoffset={round * (1 - share)} style={{ transition: "stroke-dashoffset 1s linear" }} /></svg>
          <span className="text-center">{life ? <span className="block text-2xl font-semibold">Lifetime</span> : <><span className="block text-2xl font-semibold tabular-nums">{days > 3 ? `${days} days` : parts.map(([ms, mod, n]) => String(Math.floor(left / ms) % mod).padStart(n, "0")).join(":")}</span><span className="text-sm text-mute">left</span></>}</span>
        </div>
        <div className="w-full min-w-0 flex-1">
          <code className="block rounded-2xl border border-line2 bg-black/40 p-4 font-mono text-lg font-semibold [overflow-wrap:anywhere] sm:text-xl">{k.key}</code>
          <div className="mt-3 flex flex-wrap items-center gap-x-5 gap-y-2"><CopyButton text={k.key} label="Copy key" done="Copied" kind="main" className="max-sm:w-full" /><span className="text-sm text-mute max-sm:mx-auto">{life ? "Does not run out" : `Works until ${dateTime(k.expires_at)}`}</span></div>
        </div>
      </div>
    </div>
  );
}

type Step = { title: string; note: string; state: "done" | "now" | "later"; service?: Service };
/** One big panel: every step of the way on the left, the step to do now on the right. */
function Flow({ steps, children }: { steps: Step[]; children: ReactNode }) {
  const now = steps.findIndex((x) => x.state === "now"), at = now < 0 ? steps.length : now + 1;
  return (
    <div className="overflow-hidden rounded-[1.75rem] border border-line2 bg-panel md:grid md:grid-cols-[15rem_minmax(0,1fr)] lg:grid-cols-[17.5rem_minmax(0,1fr)]">
      <div className="rail p-5 md:p-7">
        <div className="md:hidden"><p className="flex justify-between gap-3 font-semibold"><span>{steps[at - 1].title}</span><span className="tabular-nums text-white/75">{now < 0 ? "Done" : `Step ${at} of ${steps.length}`}</span></p>
          <div aria-hidden="true" className="mt-3 flex gap-1.5">{steps.map((x, i) => <span key={i} className={`h-2 flex-1 rounded-full ${x.state === "done" ? "bg-beam" : x.state === "now" ? "bg-white/55" : "bg-white/15"}`} />)}</div></div>
        <ol aria-label="Steps" className="max-md:hidden">{steps.map((x, i) => (
          <li key={i} aria-current={x.state === "now" ? "step" : undefined} className={`relative flex gap-4 pb-7 last:pb-0 ${x.state === "later" ? "text-white/60" : ""}`}>
            {i < steps.length - 1 && <span aria-hidden="true" className={`absolute bottom-1 left-[1.1875rem] top-11 w-0.5 ${x.state === "done" ? "bg-brand" : "bg-white/20"}`} />}
            <span className={`grid size-10 shrink-0 place-items-center rounded-full border-2 font-semibold tabular-nums ${x.state === "done" ? "border-transparent bg-brand bg-origin-border text-onbrand" : x.state === "now" ? "now border-white bg-white text-black" : "border-white/30"}`}>
              {i === steps.length - 1 ? <KeyRound size={18} aria-hidden="true" /> : x.state === "done" ? <Check size={20} strokeWidth={3} aria-label="Done" /> : i + 1}</span>
            <span className="min-w-0 pt-0.5"><span className="flex items-center gap-2 font-semibold leading-tight">{x.title}{x.service && <ServiceIcon id={x.service} size={18} />}</span><span className="block break-words text-sm text-white/70">{x.note}</span></span>
          </li>))}</ol>
      </div>
      <div key={at} className="step-in min-w-0 p-5 sm:p-8 lg:p-10">{children}</div>
    </div>
  );
}
/** The steps for the left side; `done` counts finished checkpoints, -1 while the account is missing. */
function way({ name, done, total, hours, service, renew, ready }: { name: string | null; done: number; total: number; hours: number; service: Service | null; renew: boolean; ready?: boolean }): Step[] {
  return [
    { title: "Your account", note: name ?? "Your Roblox username", state: name ? "done" : "now" },
    { title: "Length", note: name && (done > 0 || ready) ? hours === 0 ? "Lifetime" : `${hours} hours` : "24 or 48 hours", state: !name ? "later" : done > 0 || ready ? "done" : "now" },
    ...Array.from({ length: total }, (_, i): Step => ({ title: total > 1 ? `Checkpoint ${i + 1}` : "Checkpoint", note: ready || i < done ? "Done" : i === done && done > 0 ? "Next" : "Waiting", state: ready || i < done ? "done" : i === done && done > 0 && name ? "now" : "later", service: service ?? undefined })),
    { title: renew ? "More time" : "Your key", note: ready ? "Ready to use" : renew ? "On the same key" : "Opens every free script", state: ready ? "done" : "later" },
  ];
}

const COLORS = ["#ffffff", "var(--brand)", "#5c9cdc", "#ffc857", "#4fe08f"];
/** Falls once over the page when a key is ready. */
function Confetti() {
  const [bits] = useState(() => Array.from({ length: 90 }, (_, i) => ({ "--x": `${Math.random() * 100}%`, "--w": `${Math.random() * 18 - 9}rem`, "--r": `${Math.random() * 1400 + 400}deg`, "--t": `${Math.random() * 1.8 + 2.2}s`, "--d": `${Math.random() * 0.9}s`, "--c": COLORS[i % COLORS.length] }) as CSSProperties));
  const [on, setOn] = useState(true);
  useEffect(() => { const t = setTimeout(() => setOn(false), 5200); return () => clearTimeout(t); }, []);
  return on ? createPortal(<div aria-hidden="true" className="confetti">{bits.map((style, i) => <i key={i} style={style} />)}</div>, document.body) : null;
}

/** Reasons a checkpoint does not count, each with the fix. */
function Trouble() {
  const list = [
    ["Finish every step", "Do all tasks on the checkpoint page and press its last button. It then sends you back here by itself."],
    ["Take your time", "A checkpoint that ends within seconds looks like a bypass and does not count."],
    ["Stay in one browser", "Your progress is saved in this browser. Do not switch to another one or to a private window."],
    ["Open it from here", "Each link works once. If it did not count, come back and open the checkpoint again."],
  ];
  return (
    <details className="panel group"><summary className="flex items-center justify-between gap-4 p-5 font-semibold">Checkpoint did not count?<ChevronDown size={18} aria-hidden="true" className="shrink-0 text-mute transition-transform group-open:rotate-180" /></summary>
      <ul className="grid gap-x-8 gap-y-4 px-5 pb-6 sm:grid-cols-2">{list.map(([title, text]) => <li key={title}><p className="font-medium">{title}</p><p className="mt-0.5 text-sm text-mute">{text}</p></li>)}</ul>
      <p className="border-t border-line px-5 py-4 text-sm text-mute">Still stuck? <Link to="/account/support" className="text-link">Open a support ticket</Link>.</p></details>
  );
}
/** Something to use the new key in. */
function PlayNow() {
  const { data } = useLoad(loadScripts);
  const list = (data ?? []).filter((x) => x.state === "working" && !x.premium && x.place_ids.length > 0 && !(x.release_at && Date.parse(x.release_at) > Date.now())).sort((a, b) => b.loads - a.loads).slice(0, 4);
  if (!list.length) return null;
  return (
    <section className="mt-12"><h2 className="text-2xl font-semibold">Use it in these games</h2>
      <ul className="mt-5 grid grid-cols-2 gap-4 lg:grid-cols-4">{list.map((x) => (
        <li key={x.id}><Link to={`/scripts/${x.slug}`} className="group block"><Cover script={x} className="rounded-xl ring-1 ring-white/15" /><span className="mt-2.5 block font-semibold leading-snug group-hover:underline">{x.name}</span></Link></li>))}</ul></section>
  );
}
export function KeyChecker({ onAttached }: { onAttached: () => void }) {
  const { act, busy } = useAction();
  const [value, setValue] = useState("");
  const [result, setResult] = useState<{ state: string; expires_at?: string; attached?: boolean }>();
  const submit = (e: FormEvent) => {
    e.preventDefault();
    void act(async () => {
      const r = await rpc<NonNullable<typeof result>>("check_key", { p_key: value });
      setResult(r);
      if (r.attached) onAttached();
    });
  };
  const text = !result ? "" : result.state === "unknown" ? "No such key on your account."
    : result.state === "active" ? `Active${result.expires_at! > "9" ? ", it does not run out" : ` until ${dateTime(result.expires_at!)}`}.${result.attached ? " Added to your account." : ""}`
    : result.state === "expired" ? `Expired ${dateTime(result.expires_at!)}. You can renew it on the Get key page.` : "This key was revoked.";
  return (
    <form onSubmit={submit}>
      <Field label="Key" hint={<span role="status">{text || "Adds a key to your account, so you can find it here again."}</span>}>{(id) =>
        <div className="flex gap-2"><input id={id} required value={value} onChange={(e) => setValue(e.target.value)} placeholder="NEXUS-24-…" autoComplete="off" spellCheck={false} className="field font-mono" /><Button type="submit" kind="ghost" small busy={busy}>Check</Button></div>}
      </Field>
    </form>
  );
}

const STORE = "nexus-key-session", NAME = "nexus-roblox";
const remember = (token: string | null, name = STORE) => { try { token ? localStorage.setItem(name, token) : localStorage.removeItem(name); } catch { /* private mode */ } };
const recall = (name = STORE) => { try { return localStorage.getItem(name); } catch { return null; } };

type Progress = { roblox_id: string | null; roblox_name: string | null; service: Service | null; step: number; total: number; hours: number; device: boolean; key: string | null; expires_at: string | null; renew: string | null; expired_at: string | null; delete_at: string | null };
type Plans = { services: Offer[] };

async function ask<T>(route: string, params: Record<string, string> = {}): Promise<T> {
  const r = await fetch(`${API}/key/${route}?${new URLSearchParams(params)}`).then((x) => x.json());
  if (!r.ok) throw new Error(r.error || "Something went wrong");
  return r as T;
}
/** Starts the renewal of an expired key; fails when it still works, was revoked or is already deleted. */
async function startRenewal(key: string) {
  const { token } = await ask<{ token: string }>("start");
  const r = await rpc<Progress & { ok: boolean; error?: string }>("key_renew", { p_token: token, p_key: key });
  if (!r.ok) throw new Error(r.error || "This key cannot be renewed");
  return { token, state: r as Progress };
}

/** The expired key and how long it can still be renewed. */
function Expired({ k, id, name, deleteAt }: { k: string; id: string | null; name: string | null; deleteAt: string }) {
  useNow();
  return (
    <div>
      <div className="flex flex-wrap items-center justify-between gap-3">
        {id ? <Account id={id} name={name} /> : <h2 className="text-lg font-semibold">Your key</h2>}<Badge tone="expired">Expired</Badge>
      </div>
      <code className="mt-5 block rounded-2xl border border-dashed border-line2 bg-black/25 p-4 font-mono text-lg font-semibold text-mute [overflow-wrap:anywhere] sm:px-5">{k}</code>
      <p className="mt-4">Renew it and keep the same key, on the same device. <span className="text-warn">It is deleted in <span className="tabular-nums">{until(deleteAt)}</span>.</span></p>
    </div>
  );
}

/** Premium players have nothing to do here: their key opens the free scripts too. */
function PremiumPass({ mine }: { mine: PremiumKey }) {
  // bought plans differ in length, so the ring starts full and empties from here
  const [hours] = useState(() => mine.trial || !mine.expires_at ? 24 : Math.max(1, (Date.parse(mine.expires_at) - Date.now()) / 36e5));
  const [expired] = useState(() => () => window.location.reload());
  return (
    <div>
      <PageHead title="You have Premium">No checkpoints for you. Your Premium key opens every free script and every Premium script.</PageHead>
      <Card>
        {mine.expires_at ? <ActiveKey k={{ key: mine.key, hours, expires_at: mine.expires_at, roblox_id: mine.roblox_id, roblox_name: mine.roblox_name }} onExpire={expired} />
          : <><Account id={mine.roblox_id} name={mine.roblox_name} label="Premium key for" premium /><code className="mt-5 block rounded-2xl border border-line2 bg-black/40 p-4 font-mono text-lg font-semibold [overflow-wrap:anywhere]">{mine.key}</code><CopyButton text={mine.key} label="Copy key" kind="main" className="mt-4" /></>}
        <p className="mt-5 text-mute">Paste it into the loader once. After that the loader remembers your device and does not ask again.</p>
        <CopyButton text={loaderCode()} label="Copy loader" className="mt-4" />
      </Card>
      <PlayNow />
    </div>
  );
}

export function KeyPage() {
  useTitle("Get key");
  const { profile } = useApp();
  const [params] = useSearchParams();
  const [back] = useState(() => params.has("pass") || params.has("s")); // on the way through a checkpoint, or sent by the loader
  const premium = usePremiumKey();
  if (premium === undefined) return <Loading />;
  if (premium && !back) return <PremiumPass mine={premium} />;
  return (
    <div>
      <PageHead title="Get your key">One key opens every free script in the library. You need no account here, just your Roblox username.</PageHead>
      <p className="-mt-3 mb-6 text-mute">With <Link to="/shop" className="font-medium text-link hover:underline">Premium</Link> you skip all of this: no key to renew and no checkpoints.</p>
      <div className="space-y-5">
        {profile && profile.role !== "member" ? <VipKeys userId={profile.id} /> : <Checkpoints />}
      </div>
    </div>
  );
}

type Wall = { vpn: boolean; adblock: boolean };
type Guard = Wall & { captcha: boolean };
/** What the visitor has to turn off before a checkpoint opens. The server checks the VPN again on its own. */
async function findWall(onGuard?: (g: Guard) => void): Promise<Wall | undefined> {
  const [guard, adblock] = await Promise.all([ask<Guard>("guard"), hasAdBlocker()]);
  onGuard?.(guard);
  const wall = { vpn: guard.vpn, adblock: guard.adblock && adblock };
  return wall.vpn || wall.adblock ? wall : undefined;
}
function TurnOff({ wall }: { wall: Wall }) {
  const parts = [
    wall.vpn && ["Turn off your VPN or proxy", "Disconnect it in its app or in your browser. On a phone, look in the system settings too."],
    wall.adblock && ["Turn off your ad blocker", "Allow this website in uBlock, AdBlock or Brave Shields, and turn off a DNS that blocks ads. The checkpoint pages need it off too."],
  ].filter((x) => !!x);
  return (
    <Card className="border-warn/50!">
      <div className="flex items-center gap-3"><ShieldAlert size={28} aria-hidden="true" className="shrink-0 text-warn" /><h2 className="text-2xl font-semibold">Before you get your key</h2></div>
      <ul className="mt-5 space-y-4">{parts.map(([title, text]) => <li key={title}><h3 className="text-lg font-semibold">{title}</h3><p className="mt-1 text-mute">{text}</p></li>)}</ul>
      <Button className="mt-6 max-sm:w-full" onClick={() => location.reload()}>I turned it off, check again</Button>
      <p className="mt-4 text-sm text-mute">Your progress is saved. You can turn it back on once you have your key.</p>
    </Card>
  );
}

function Checkpoints({ onAttached }: { onAttached?: () => void }) {
  const { profile } = useApp();
  const toast = useToast();
  const { act, busy } = useAction();
  const [params, setParams] = useSearchParams();
  const wanted = (useLocation().state as { renew?: string } | null)?.renew;
  const [plans, setPlans] = useState<Plans>();
  const [token, setToken] = useState<string | null>(null);
  const [state, setState] = useState<Progress>();
  const [error, setError] = useState("");
  const [wall, setWall] = useState<Wall>();
  const [captcha, setCaptcha] = useState(false);
  const [human, setHuman] = useState(false);
  const [choice, setChoice] = useState<Service>();
  const [hours, setHours] = useState<24 | 48>(24);
  const [editing, setEditing] = useState(false);
  const [checking, setChecking] = useState(() => params.has("pass") || params.has("token") || params.has("hash"));
  const [fresh, setFresh] = useState<"key" | "step">(); // what the visitor has just earned
  const ran = useRef(false);
  const attached = useRef(onAttached);
  attached.current = onAttached;

  const renew = useCallback(async (key: string) => {
    const r = await startRenewal(key);
    remember(r.token); remember(key, LAST_KEY); setKeyUntil(r.state.expired_at); setFresh(undefined); setHuman(false); setToken(r.token); setState(r.state);
    if (r.state.hours === 48) setHours(48);
  }, []);
  useEffect(() => {
    if (ran.current) return; // a checkpoint return may only be reported once
    ran.current = true;
    findWall((g) => setCaptcha(g.captcha)).then(setWall).catch(() => {});
    void (async () => {
      const s = params.get("s") ?? recall(), pass = params.get("pass") ?? "";
      const proof = params.get("token") ?? params.get("hash") ?? "";
      if (params.size) setParams({}, { replace: true }); // keep one-time codes out of the address bar
      try {
        setPlans(await ask<Plans>("plans"));
      } catch (e) {
        setError(e instanceof Error ? e.message : "The key server did not answer");
        return;
      }
      const last = wanted ?? recall(LAST_KEY);
      const again = () => { remember(null); return last ? renew(last).catch((e: Error) => { remember(null, LAST_KEY); setKeyUntil(null); if (wanted) toast(e.message, true); }) : undefined; };
      if (!s || (wanted && !pass && !proof)) { await again(); return; }
      try {
        if (pass || proof) await ask<Progress>("finish", { s, pass, token: proof }).then((r) => setFresh(r.key ? "key" : "step")).catch((e: Error) => toast(e.message, true));
        const now = await ask<Progress>("status", { s });
        if (now.key && Date.parse(now.expires_at!) <= Date.now()) { await renew(now.key).catch(() => { remember(null); remember(null, LAST_KEY); setKeyUntil(null); }); return; }
        remember(s); setToken(s); setState(now);
        if (now.renew && now.hours === 48) setHours(48);
      } catch {
        await again();
      }
    })().finally(() => setChecking(false));
  }, [params, setParams, toast, renew, wanted]);

  // a signed-in visitor also finds the key in the dashboard
  const key = state?.key, userId = profile?.id;
  const waiting = state?.renew, ended = state?.expired_at;
  useEffect(() => { if (key) remember(key, LAST_KEY); }, [key]);
  useEffect(() => { if (waiting && ended) { remember(waiting, LAST_KEY); setKeyUntil(ended); } }, [waiting, ended]);
  useEffect(() => { if (key && userId) rpc("check_key", { p_key: key }).then(() => attached.current?.()).catch(() => {}); }, [key, userId]);

  const service = plans?.services.find((x) => x.id === choice) ?? plans?.services[0];
  const session = async () => {
    const s = token ?? (await ask<{ token: string }>("start")).token;
    remember(s); setToken(s);
    return s;
  };
  const open = (hours: number) => act(async () => {
    const now = await findWall();
    if (now) { setWall(now); return; }
    const s = await session();
    const r = await ask<{ url?: string } & Progress>("open", { s, hours: String(hours), provider: service?.id ?? "" });
    if (r.url) window.location.href = r.url;
    else setState(r);
  });
  const find = (name: string) => act(async () => {
    const s = await session();
    const r = await ask<Progress>("account", { s, name });
    remember(r.roblox_name, NAME); setState(r); setEditing(false);
    if (r.renew && r.hours === 48) setHours(48);
  });
  const reset = () => { setKeyUntil(null); setFresh(undefined); setHuman(false); remember(null); remember(null, LAST_KEY); setToken(null); setState(undefined); };
  const old = state?.renew ?? null;
  const fresher = () => act(async () => {
    const r = await rpc<Progress & { ok: boolean }>("key_fresh", { p_token: token });
    if (!r.ok) { reset(); return; }
    remember(null, LAST_KEY); setKeyUntil(null); setState(r);
  });
  const startOver = () => (old ? act(() => renew(old)) : reset());
  const expired = useCallback(() => { if (key) renew(key).catch(reset); }, [key, renew]); // eslint-disable-line react-hooks/exhaustive-deps

  if (error) return <Empty title="Keys are not available">{error}</Empty>;
  if (checking) return <Card className="py-16! text-center"><LoaderCircle size={40} aria-hidden="true" className="mx-auto animate-spin text-brand" /><h2 role="status" className="mt-5 text-2xl font-semibold">Checking your checkpoint</h2><p className="mt-2 text-mute">This takes a few seconds. Do not close the page.</p></Card>;
  if (!plans) return <Loading />;
  if (state?.key && state.expires_at) return (<div>
    <Flow steps={way({ name: state.roblox_name, done: state.total, total: Math.max(state.step, 1), hours: state.hours, service: state.service, renew: false, ready: true })}>
      {fresh === "key" && <Confetti />}
      {fresh === "key" && <div role="status" className="mb-8 flex items-center gap-5 border-b border-line pb-8">
        <span className="burst grid size-16 shrink-0 place-items-center rounded-full bg-brand text-onbrand"><Check size={34} strokeWidth={3} aria-hidden="true" />{Array.from({ length: 10 }, (_, i) => <i key={i} style={{ "--a": `${i * 36}deg` } as CSSProperties} />)}</span>
        <span><span className="block text-3xl font-semibold tracking-tight sm:text-4xl">Your key is ready</span><span className="mt-1 block text-mute">Copy it and paste it into the loader window.</span></span></div>}
      <ActiveKey k={{ key: state.key, hours: state.hours, expires_at: state.expires_at, roblox_id: state.roblox_id, roblox_name: state.roblox_name }} onExpire={expired} />
      <p className="mt-6 text-sm text-mute">{state.device ? "Locked to the device you opened the loader on (HWID)." : "The key locks to the first device you use it on (HWID)."} This browser remembers it, other people do not see it. When it expires you can renew it here and keep the same key.</p>
    </Flow>
    <section className="panel mt-5 grid gap-x-8 gap-y-5 p-5 sm:p-7 md:grid-cols-3">{["Join a supported game and open your executor.", "Paste the loader and run it.", "Paste the key into the window that opens."].map((text, i) => (
      <div key={text} className="flex gap-4"><span className="grid size-9 shrink-0 place-items-center rounded-full bg-brand font-semibold text-onbrand">{i + 1}</span><span className="pt-1">{text}{i === 1 && <CopyButton text={loaderCode()} label="Copy loader" small className="mt-3 flex" />}</span></div>))}</section>
    <PlayNow />
  </div>);
  if (wall) return <TurnOff wall={wall} />;
  const known = state?.roblox_id && !editing;
  if (state && state.step > 0) { const left = state.total - state.step; return (<div className="space-y-5">
    <Flow steps={way({ name: known ? state.roblox_name : null, done: state.step, total: state.total, hours: state.hours, service: state.service, renew: !!old })}>
      {!known ? <AccountForm busy={busy} onFind={find} /> : <>
        <Account id={state.roblox_id!} name={state.roblox_name} />
        {fresh === "step" && <p role="status" className="mt-9 flex items-center gap-3 text-lg font-semibold text-ok"><span className="burst grid size-9 place-items-center rounded-full bg-ok text-black"><Check size={20} strokeWidth={3} aria-hidden="true" /></span>Checkpoint {state.step} counted</p>}
        <h2 className="mt-6 text-4xl font-semibold sm:text-5xl">{left === 1 ? "One more checkpoint" : `${left} more checkpoints`}</h2>
        <p className="mt-3 max-w-xl text-mute sm:text-lg">Your progress is saved in this browser. {state.service && SERVICE[state.service].name} brings you back here by itself after each one.</p>
        <Button busy={busy} className="mt-9 min-h-16! w-full text-lg" onClick={() => open(state.hours)}>{state.service && <ServiceIcon id={state.service} size={26} />}Open checkpoint {state.step + 1}</Button>
        <button type="button" className="mt-5 min-h-10 text-sm text-mute underline underline-offset-4 hover:text-ink" onClick={startOver}>Start over with another service or length</button>
      </>}
    </Flow><Trouble /></div>); }
  if (!service) return <Empty title="Keys are not available yet">Checkpoints are being set up. Check back soon.</Empty>;
  const steps = hours === 48 ? service.steps_48 : service.steps_24;
  return (<div className="space-y-5">
    <Flow steps={way({ name: known ? state!.roblox_name : null, done: 0, total: steps, hours, service: service.id, renew: !!old })}>
      {!known && !old ? <AccountForm busy={busy} onFind={find} /> : <>
        {old ? <div className="mb-9 border-b border-line pb-6"><Expired k={old} id={state!.roblox_id} name={state!.roblox_name} deleteAt={state!.delete_at!} />
            <button type="button" className="mt-2 min-h-10 text-sm text-mute underline underline-offset-4 hover:text-ink" disabled={busy} onClick={fresher}>Get a new key instead</button>{!known && <div className="mt-5"><AccountForm busy={busy} onFind={find} /></div>}</div>
          : <div className="mb-9 flex flex-wrap items-center justify-between gap-3"><Account id={state!.roblox_id!} name={state!.roblox_name} /><Button kind="ghost" small onClick={() => setEditing(true)}>Not you?</Button></div>}
        <fieldset>
          <legend className="mb-4 text-2xl font-semibold tracking-tight sm:text-3xl">{old ? "How much time do you want to add?" : "How long should the key work?"}</legend>
          <div className="grid grid-cols-2 gap-3 sm:gap-4">{([24, 48] as const).map((h) => (
            <label key={h} className={`${choiceClass(h === hours)} items-start! rounded-2xl! p-4! sm:p-7!`}>
              <input type="radio" name="hours" className="sr-only" checked={h === hours} onChange={() => setHours(h)} />
              <span><span className="block whitespace-nowrap text-2xl font-semibold tracking-tight sm:text-5xl">{h} hours</span><span className="mt-2 block whitespace-nowrap text-sm text-mute sm:text-base">{checkpoints(h === 48 ? service.steps_48 : service.steps_24)}</span></span>
            </label>))}</div>
        </fieldset>
        {plans.services.length > 1 && <div className="mt-9"><ServicePicker options={plans.services} value={service.id} hours={hours} onChange={setChoice} /></div>}
        {state?.device && <p className="mt-6 flex items-center gap-2 text-ok"><Check size={18} aria-hidden="true" />Your device was recognised. The key will work on it right away.</p>}
        <div className={`mt-9 grid gap-3 ${captcha ? "sm:grid-cols-2" : ""}`}>
          {captcha && <Captcha passed={human} onPass={() => setHuman(true)} start={session} ask={ask} />}
          <Button className="min-h-16! w-full text-lg" busy={busy} disabled={!known || (captcha && !human)} onClick={() => open(hours)}>Open {steps > 1 ? "checkpoint 1" : "the checkpoint"}</Button></div>
        <p className="mt-3 text-sm text-mute">{captcha && !human ? "Tick the box first, then open the checkpoint." : `${SERVICE[service.id].name} brings you back here by itself.`}</p>
      </>}
    </Flow>
    <Trouble />
  </div>);
}

/** VIP and staff: one key per account, so the account's key replaces the checkpoints instead of showing next to them. */
function VipKeys({ userId }: { userId: string }) {
  const { act, busy } = useAction();
  const load = useLoad(() => loadKeys(userId), [userId]);
  const claim = (hours: number) => act(async () => { await rpc("claim_key", { p_hours: hours }); await load.reload(); }, "Your key is ready");
  const waiting = load.data?.find((k) => keyState(k) === "expired");
  if (!load.data && !load.error) return <Loading />;
  const active = load.data?.find((k) => keyState(k) === "active");
  if (active) return <Card><ActiveKey k={active} onExpire={load.reload} /><p className="mt-5 border-t border-line pt-4 text-sm text-mute">This is your account's key. You can renew it when it expires.</p></Card>;
  return (
    <>
      <Card>
        <div className="flex flex-wrap items-center justify-between gap-4">
          <div><h2 className="text-lg font-semibold">{waiting ? "Renew your key" : "Skip the checkpoints"}</h2><p className="text-mute">{waiting ? "You keep the same key, without checkpoints." : "Included with your rank."}</p></div>
          <div className="flex gap-2"><Button small busy={busy} onClick={() => claim(24)}>24h key</Button><Button small busy={busy} onClick={() => claim(48)}>48h key</Button></div>
        </div>
      </Card>
      <Checkpoints onAttached={load.reload} />
    </>
  );
}
