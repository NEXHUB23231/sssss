import { useEffect, useRef, useState, type FormEvent } from "react";
import { useSearchParams } from "react-router-dom";
import { hasAdBlocker } from "../lib/adblock";
import { ShieldAlert } from "lucide-react";
import { API, rpc, run, supabase } from "../lib/supabase";
import { useAction, useApp, useLoad, useToast } from "../lib/state";
import { dateTime, keyState, type AccessKey } from "../lib/types";
import { SERVICE, ServiceIcon, ServicePicker, checkpoints, choiceClass, type Offer, type Service } from "../components/Service";
import { RobloxAvatar, useAvatars } from "../components/Roblox";
import { Badge, Button, Card, CopyButton, Empty, Field, Loading, useTitle } from "../components/ui";

export const loadKeys = (userId: string) =>
  run<AccessKey[]>(supabase.from("access_keys").select().eq("user_id", userId).order("created_at", { ascending: false }).limit(10));

function useNow() {
  const [now, setNow] = useState(Date.now());
  useEffect(() => { const t = setInterval(() => setNow(Date.now()), 1000); return () => clearInterval(t); }, []);
  return now;
}

/** The Roblox account a key belongs to. */
function Account({ id, name, label = "Key for" }: { id: string; name: string | null; label?: string }) {
  const src = useAvatars([id])[id];
  return <span className="flex items-center gap-3"><RobloxAvatar src={src} name={name} size={52} /><span><span className="block text-sm text-mute">{label}</span><span className="block font-semibold">{name}</span></span></span>;
}

function AccountForm({ busy, onFind }: { busy: boolean; onFind: (name: string) => void }) {
  const [name, setName] = useState("");
  return (
    <form onSubmit={(e) => { e.preventDefault(); onFind(name.trim()); }}>
      <label htmlFor="roblox" className="text-lg font-bold">What is your Roblox username?</label>
      <p id="roblox-hint" className="mb-3 mt-1 text-mute">The key is made for this account. We never ask for your password.</p>
      <div className="flex gap-2 max-sm:flex-col"><input id="roblox" aria-describedby="roblox-hint" required minLength={3} maxLength={21} pattern="@?[A-Za-z0-9_]{3,20}" title="3 to 20 letters, numbers or _" autoComplete="off" autoCapitalize="none" spellCheck={false} placeholder="Username, not display name" className="field" value={name} onChange={(e) => setName(e.target.value)} /><Button type="submit" busy={busy}>Find my account</Button></div>
    </form>
  );
}

/** The active key with a live countdown. */
export function ActiveKey({ k, onExpire }: { k: Pick<AccessKey, "key" | "hours" | "expires_at" | "roblox_id" | "roblox_name">; onExpire: () => void }) {
  const left = Math.max(0, Date.parse(k.expires_at) - useNow());
  const done = left === 0;
  useEffect(() => { if (done) onExpire(); }, [done, onExpire]);
  const total = k.hours * 36e5;
  const part = (ms: number, mod: number) => String(Math.floor(left / ms) % mod).padStart(2, "0");
  return (
    <div>
      <div className="flex flex-wrap items-center justify-between gap-3">
        {k.roblox_id ? <Account id={k.roblox_id} name={k.roblox_name} /> : <Badge tone="active">Active</Badge>}
        <span className="font-mono text-sm text-mute">Expires {dateTime(k.expires_at)}</span>
      </div>
      <code className="mt-4 block break-all font-mono text-lg font-semibold sm:text-xl">{k.key}</code>
      <div className="mt-4 h-1.5 overflow-hidden rounded-full bg-white/10"><div className="bg-brand h-full rounded-full" style={{ width: `${(left / total) * 100}%` }} /></div>
      <div className="mt-4 flex flex-wrap items-center justify-between gap-3">
        <span className="font-mono text-2xl font-semibold tabular-nums">{part(36e5, 1000)}:{part(6e4, 60)}:{part(1e3, 60)}</span>
        <CopyButton text={k.key} label="Copy key" done="Copied" kind="main" small />
      </div>
    </div>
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
    : result.state === "active" ? `Active until ${dateTime(result.expires_at!)}.${result.attached ? " Added to your account." : ""}`
    : result.state === "expired" ? `Expired ${dateTime(result.expires_at!)}.` : "This key was revoked.";
  return (
    <form onSubmit={submit}>
      <Field label="Check or add a key" hint={<span role="status">{text || "Adds a key to your account, so you can find it here again."}</span>}>{(id) =>
        <div className="flex gap-2"><input id={id} required value={value} onChange={(e) => setValue(e.target.value)} placeholder="NEXUS-24-…" autoComplete="off" spellCheck={false} className="field font-mono" /><Button type="submit" kind="ghost" small busy={busy}>Check</Button></div>}
      </Field>
    </form>
  );
}

const STORE = "nexus-key-session";
const remember = (token: string | null) => { try { token ? localStorage.setItem(STORE, token) : localStorage.removeItem(STORE); } catch { /* private mode */ } };
const recall = () => { try { return localStorage.getItem(STORE); } catch { return null; } };

type Progress = { roblox_id: string | null; roblox_name: string | null; service: Service | null; step: number; total: number; hours: number; device: boolean; key: string | null; expires_at: string | null };
type Plans = { services: Offer[] };

async function ask<T>(route: string, params: Record<string, string> = {}): Promise<T> {
  const r = await fetch(`${API}/key/${route}?${new URLSearchParams(params)}`).then((x) => x.json());
  if (!r.ok) throw new Error(r.error || "Something went wrong");
  return r as T;
}

export function KeyPage() {
  useTitle("Get key");
  const { profile } = useApp();
  return (
    <div className="mx-auto max-w-3xl">
      <h1 className="text-4xl font-semibold sm:text-5xl">Get your key</h1>
      <p className="mt-3 max-w-xl text-mute">One key unlocks every script in the library. No sign-up, just your Roblox username.</p>
      <div className="mt-9 space-y-5">
        {profile && profile.role !== "member" ? <VipKeys userId={profile.id} /> : <Checkpoints />}
      </div>
    </div>
  );
}

type Wall = { vpn: boolean; adblock: boolean };
/** What the visitor has to turn off before a checkpoint opens. The server checks the VPN again on its own. */
async function findWall(): Promise<Wall | undefined> {
  const [guard, adblock] = await Promise.all([ask<Wall>("guard"), hasAdBlocker()]);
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
  const [plans, setPlans] = useState<Plans>();
  const [token, setToken] = useState<string | null>(null);
  const [state, setState] = useState<Progress>();
  const [error, setError] = useState("");
  const [wall, setWall] = useState<Wall>();
  const [choice, setChoice] = useState<Service>();
  const [hours, setHours] = useState<24 | 48>(24);
  const [editing, setEditing] = useState(false);
  const ran = useRef(false);
  const attached = useRef(onAttached);
  attached.current = onAttached;

  useEffect(() => {
    if (ran.current) return; // a checkpoint return may only be reported once
    ran.current = true;
    findWall().then(setWall).catch(() => {});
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
      if (!s) return;
      try {
        if (pass || proof) await ask("finish", { s, pass, token: proof }).catch((e: Error) => toast(e.message, true));
        const now = await ask<Progress>("status", { s });
        if (now.expires_at && Date.parse(now.expires_at) <= Date.now()) { remember(null); return; }
        remember(s); setToken(s); setState(now);
      } catch {
        remember(null);
      }
    })();
  }, [params, setParams, toast]);

  // a signed-in visitor also finds the key in the dashboard
  const key = state?.key, userId = profile?.id;
  useEffect(() => { if (key && userId) rpc("check_key", { p_key: key }).then(() => attached.current?.()).catch(() => {}); }, [key, userId]);

  const service = plans?.services.find((x) => x.id === choice) ?? plans?.services[0];
  const open = (hours: number) => act(async () => {
    const now = await findWall();
    if (now) { setWall(now); return; }
    const s = token ?? (await ask<{ token: string }>("start")).token;
    remember(s); setToken(s);
    const r = await ask<{ url?: string } & Progress>("open", { s, hours: String(hours), provider: service?.id ?? "" });
    if (r.url) window.location.href = r.url;
    else setState(r);
  });
  const find = (name: string) => act(async () => {
    const s = token ?? (await ask<{ token: string }>("start")).token;
    remember(s); setToken(s);
    setState(await ask<Progress>("account", { s, name }));
    setEditing(false);
  });
  const reset = () => { remember(null); setToken(null); setState(undefined); };

  if (error) return <Empty title="Keys are not available">{error}</Empty>;
  if (!plans) return <Loading />;
  if (state?.key && state.expires_at) return (
    <Card>
      <ActiveKey k={{ key: state.key, hours: state.hours, expires_at: state.expires_at, roblox_id: state.roblox_id, roblox_name: state.roblox_name }} onExpire={reset} />
      <p className="mt-5 border-t border-line pt-4 text-sm text-mute">{state.device ? "Locked to the device you opened the loader on (HWID)." : "The key locks to the first device you use it on (HWID)."} Paste it into the loader window. This browser remembers it until it expires, other people do not see it.</p>
    </Card>
  );
  if (wall) return <TurnOff wall={wall} />;
  const known = state?.roblox_id && !editing;
  if (state && state.step > 0) return !known ? <Card><AccountForm busy={busy} onFind={find} /></Card> : (
    <Card>
      <div className="mb-6"><Account id={state.roblox_id!} name={state.roblox_name} /></div>
      <p className="font-display text-2xl font-bold">Checkpoint {state.step} of {state.total} done</p>
      <Steps done={state.step} total={state.total} />
      <Button busy={busy} className="w-full" onClick={() => open(state.hours)}>Open checkpoint {state.step + 1}</Button>
      <div className="mt-5 flex items-center justify-between gap-3 text-sm text-mute">{state.service && <span className="flex items-center gap-2"><ServiceIcon id={state.service} size={22} />{SERVICE[state.service].name}</span>}<button type="button" className="min-h-10 underline underline-offset-4 hover:text-ink" onClick={reset}>Start over</button></div>
    </Card>
  );
  if (!service) return <Empty title="Keys are not available yet">Checkpoints are being set up. Check back soon.</Empty>;
  const steps = hours === 48 ? service.steps_48 : service.steps_24;
  return (
    <section className="panel overflow-hidden">
      {state?.device && <p className="border-b border-line px-5 py-3 text-ok sm:px-7">Your device was recognised. The key will work on it right away.</p>}
      <div className="border-b border-line p-5 sm:p-7">{known
        ? <div className="flex flex-wrap items-center justify-between gap-3"><Account id={state!.roblox_id!} name={state!.roblox_name} /><Button kind="ghost" small onClick={() => setEditing(true)}>Not you?</Button></div>
        : <AccountForm busy={busy} onFind={find} />}</div>
      <div className="space-y-8 p-5 sm:p-7">
        <ServicePicker options={plans.services} value={service.id} hours={hours} onChange={setChoice} />
        <fieldset>
          <legend className="mb-3 text-lg font-bold">How long should the key work?</legend>
          <div className="grid grid-cols-2 gap-3">{([24, 48] as const).map((h) => (
            <label key={h} className={choiceClass(h === hours)}>
              <input type="radio" name="hours" className="sr-only" checked={h === hours} onChange={() => setHours(h)} />
              <span><span className="block whitespace-nowrap font-display text-xl font-bold sm:text-2xl">{h} hours</span><span className="text-mute">{checkpoints(h === 48 ? service.steps_48 : service.steps_24)}</span></span>
            </label>))}</div>
        </fieldset>
      </div>
      <div className="flex flex-wrap items-center justify-between gap-4 border-t border-line bg-bg/60 p-5 sm:px-7">
        <p className="flex items-center gap-3"><ServiceIcon id={service.id} size={32} /><span><span className="font-semibold">{checkpoints(steps)} on {SERVICE[service.id].name}</span><span className="block text-sm text-mute">{known ? `Then you get a ${hours}-hour key.` : "Add your Roblox username first."}</span></span></p>
        <Button className="max-sm:w-full" busy={busy} disabled={!known} onClick={() => open(hours)}>Open {steps > 1 ? "first " : ""}checkpoint</Button>
      </div>
    </section>
  );
}

const Steps = ({ done, total }: { done: number; total: number }) => (
  <ol aria-hidden="true" className="my-6 flex gap-2">{Array.from({ length: total }, (_, i) => <li key={i} className={`h-2 flex-1 rounded-sm ${i < done ? "bg-brand" : "bg-white/10"}`} />)}</ol>
);

/** VIP and staff: one key per account, so the account's key replaces the checkpoints instead of showing next to them. */
function VipKeys({ userId }: { userId: string }) {
  const { act, busy } = useAction();
  const load = useLoad(() => loadKeys(userId), [userId]);
  const claim = (hours: number) => act(async () => { await rpc("claim_key", { p_hours: hours }); await load.reload(); }, "Your key is ready");
  if (!load.data && !load.error) return <Loading />;
  const active = load.data?.find((k) => keyState(k) === "active");
  if (active) return <Card><ActiveKey k={active} onExpire={load.reload} /><p className="mt-5 border-t border-line pt-4 text-sm text-mute">This is your account's key. You can get a new one when it expires.</p></Card>;
  return (
    <>
      <Card>
        <div className="flex flex-wrap items-center justify-between gap-4">
          <div><h2 className="text-lg font-semibold">Skip the checkpoints</h2><p className="text-mute">Included with your rank.</p></div>
          <div className="flex gap-2"><Button small busy={busy} onClick={() => claim(24)}>24h key</Button><Button small busy={busy} onClick={() => claim(48)}>48h key</Button></div>
        </div>
      </Card>
      <Checkpoints onAttached={load.reload} />
    </>
  );
}
