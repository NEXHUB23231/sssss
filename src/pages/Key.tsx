import { useCallback, useEffect, useRef, useState, type FormEvent, type ReactNode } from "react";
import { useLocation, useSearchParams } from "react-router-dom";
import { Captcha } from "../components/Captcha";
import { hasAdBlocker } from "../lib/adblock";
import { Check, KeyRound, RotateCw, ShieldAlert } from "lucide-react";
import { API, loaderCode, rpc, run, supabase } from "../lib/supabase";
import { useAction, useApp, useLoad, useToast } from "../lib/state";
import { dateTime, keyState, until, type AccessKey } from "../lib/types";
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
  const parts = [[36e5, 1000, "hours"], [6e4, 60, "min"], [1e3, 60, "sec"]] as const;
  return (
    <div>
      <div className="flex flex-wrap items-center justify-between gap-3">
        {k.roblox_id ? <Account id={k.roblox_id} name={k.roblox_name} /> : <span className="text-mute">Works in every script</span>}
        <Badge tone="active">Active</Badge>
      </div>
      <div className="mt-5 flex items-center gap-3 rounded-2xl border border-line2 bg-[#060709]/70 p-3 pl-4 max-sm:flex-col max-sm:items-stretch sm:pl-5">
        <code className="min-w-0 flex-1 font-mono text-lg [overflow-wrap:anywhere] font-semibold sm:text-xl">{k.key}</code>
        <CopyButton text={k.key} label="Copy key" done="Copied" kind="main" small />
      </div>
      <div className="mt-5 flex flex-wrap items-end justify-between gap-x-6 gap-y-3">
        <div role="timer" aria-label="Time left" className="flex gap-4">{parts.map(([ms, mod, label]) => (
          <span key={label} className="min-w-12"><span className="block text-3xl font-semibold leading-none tabular-nums">{String(Math.floor(left / ms) % mod).padStart(2, "0")}</span><span className="mt-1 block text-sm text-mute">{label}</span></span>))}</div>
        <span className="text-sm text-mute">Works until {dateTime(k.expires_at)}</span>
      </div>
      <div className="mt-4 h-1.5 overflow-hidden rounded-full bg-white/10"><div className="h-full rounded-full bg-beam" style={{ width: `${Math.min(100, (left / total) * 100)}%` }} /></div>
    </div>
  );
}

/** The way to the key: every checkpoint in order and the key at the end. */
function Path({ done, total, hours, service, renew }: { done: number; total: number; hours: number; service: Service | null; renew?: boolean }) {
  const rows = [...Array.from({ length: total }, (_, i) => `Checkpoint ${i + 1}`), renew ? `${hours} more hours` : `${hours}-hour key`];
  return (
    <ol>{rows.map((name, i) => {
      const last = i === total, ready = i < done, next = i === done;
      return (
        <li key={name} aria-current={next ? "step" : undefined} className={`relative flex items-center gap-4 pb-6 last:pb-0 ${ready || next ? "" : "text-mute"}`}>
          {!last && <span aria-hidden="true" className={`absolute bottom-0 left-[1.1875rem] top-10 w-0.5 ${ready ? "bg-brand" : "bg-white/15"}`} />}
          <span className={`grid size-10 shrink-0 place-items-center rounded-full border-2 font-semibold tabular-nums ${ready || (last && next) ? "border-transparent bg-brand bg-origin-border text-onbrand" : next ? "border-brand shadow-[0_0_0_5px_color-mix(in_oklab,var(--brand)_16%,transparent)]" : "border-white/20"}`}>
            {last ? <KeyRound size={18} aria-hidden="true" /> : ready ? <Check size={20} strokeWidth={3} aria-label="Done" /> : i + 1}</span>
          <span className="min-w-0 flex-1"><span className="block font-semibold leading-tight">{name}</span>
            <span className="text-sm text-mute">{last ? (renew ? "On the same key" : "Opens every script") : ready ? "Done" : next ? "Next" : "Waiting"}</span></span>
          {!last && service && <span className={ready || next ? "" : "opacity-45"}><ServiceIcon id={service} size={26} /></span>}
        </li>);
    })}</ol>
  );
}
/** Choices on the left, the path to the key on the right. */
const TwoColumns = ({ children, side }: { children: ReactNode; side: ReactNode }) => (
  <div className="grid grid-cols-[minmax(0,1fr)] items-start gap-5 lg:grid-cols-[minmax(0,1fr)_24rem]">{children}<div className="lg:sticky lg:top-24">{side}</div></div>
);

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
    : result.state === "expired" ? `Expired ${dateTime(result.expires_at!)}. You can renew it on the Get key page.` : "This key was revoked.";
  return (
    <form onSubmit={submit}>
      <Field label="Check or add a key" hint={<span role="status">{text || "Adds a key to your account, so you can find it here again."}</span>}>{(id) =>
        <div className="flex gap-2"><input id={id} required value={value} onChange={(e) => setValue(e.target.value)} placeholder="NEXUS-24-…" autoComplete="off" spellCheck={false} className="field font-mono" /><Button type="submit" kind="ghost" small busy={busy}>Check</Button></div>}
      </Field>
    </form>
  );
}

const STORE = "nexus-key-session", LAST_KEY = "nexus-last-key"; // the last key, so it can be renewed after it expires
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
function RenewForm({ busy, onRenew }: { busy: boolean; onRenew: (key: string) => void }) {
  const [value, setValue] = useState("");
  return (
    <details className="group p-5 sm:p-7">
      <summary className="flex cursor-pointer list-none items-center gap-3 font-semibold [&::-webkit-details-marker]:hidden"><RotateCw size={18} aria-hidden="true" className="text-brand" />Your key expired? Renew the same one</summary>
      <form className="mt-4 flex gap-2 max-sm:flex-col" onSubmit={(e) => { e.preventDefault(); onRenew(value.trim()); }}>
        <input aria-label="Expired key" required value={value} onChange={(e) => setValue(e.target.value)} placeholder="NEXUS-24-…" autoComplete="off" autoCapitalize="characters" spellCheck={false} className="field font-mono" />
        <Button type="submit" kind="ghost" busy={busy}>Renew key</Button>
      </form>
    </details>
  );
}

export function KeyPage() {
  useTitle("Get key");
  const { profile } = useApp();
  return (
    <div>
      <h1 className="text-4xl font-semibold sm:text-5xl">Get your key</h1>
      <p className="mt-3 max-w-xl text-mute">One key opens every script in the library. You need no account here, just your Roblox username.</p>
      <div className="mt-9 space-y-5">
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
  const ran = useRef(false);
  const attached = useRef(onAttached);
  attached.current = onAttached;

  const renew = useCallback(async (key: string) => {
    const r = await startRenewal(key);
    remember(r.token); remember(key, LAST_KEY); setHuman(false); setToken(r.token); setState(r.state);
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
      const again = () => { remember(null); return last ? renew(last).catch((e: Error) => { remember(null, LAST_KEY); if (wanted) toast(e.message, true); }) : undefined; };
      if (!s || (wanted && !pass && !proof)) { await again(); return; }
      try {
        if (pass || proof) await ask("finish", { s, pass, token: proof }).catch((e: Error) => toast(e.message, true));
        const now = await ask<Progress>("status", { s });
        if (now.key && Date.parse(now.expires_at!) <= Date.now()) { await renew(now.key).catch(() => { remember(null); remember(null, LAST_KEY); }); return; }
        remember(s); setToken(s); setState(now);
        if (now.renew && now.hours === 48) setHours(48);
      } catch {
        await again();
      }
    })();
  }, [params, setParams, toast, renew, wanted]);

  // a signed-in visitor also finds the key in the dashboard
  const key = state?.key, userId = profile?.id;
  useEffect(() => { if (key) remember(key, LAST_KEY); }, [key]);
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
    setState(await ask<Progress>("account", { s, name }));
    setEditing(false);
  });
  const reset = () => { setHuman(false); remember(null); remember(null, LAST_KEY); setToken(null); setState(undefined); };
  const old = state?.renew ?? null;
  const startOver = () => (old ? act(() => renew(old)) : reset());
  const expired = useCallback(() => { if (key) renew(key).catch(reset); }, [key, renew]); // eslint-disable-line react-hooks/exhaustive-deps

  if (error) return <Empty title="Keys are not available">{error}</Empty>;
  if (!plans) return <Loading />;
  if (state?.key && state.expires_at) return (
    <TwoColumns side={<Card>
      <h2 className="text-lg font-semibold">Use it in the game</h2>
      <ol className="mt-4 space-y-4">{["Join a supported game and open your executor.", "Paste the loader and run it.", "Paste the key into the window that opens."].map((text, i) => <li key={text} className="flex gap-3"><span className="grid size-7 shrink-0 place-items-center rounded-full border border-line2 text-sm font-semibold">{i + 1}</span><span className="pt-0.5 text-mute">{text}</span></li>)}</ol>
      <CopyButton text={loaderCode()} label="Copy loader" className="mt-5 w-full" />
    </Card>}>
      <Card>
        <ActiveKey k={{ key: state.key, hours: state.hours, expires_at: state.expires_at, roblox_id: state.roblox_id, roblox_name: state.roblox_name }} onExpire={expired} />
        <p className="mt-5 border-t border-line pt-4 text-sm text-mute">{state.device ? "Locked to the device you opened the loader on (HWID)." : "The key locks to the first device you use it on (HWID)."} This browser remembers it, other people do not see it. When it expires you can renew it here and keep the same key.</p>
      </Card>
    </TwoColumns>
  );
  if (wall) return <TurnOff wall={wall} />;
  const known = state?.roblox_id && !editing;
  if (state && state.step > 0) { const left = state.total - state.step; return (
    <TwoColumns side={<Card><h2 className="mb-5 text-lg font-semibold">{state.step} of {state.total} done</h2><Path done={state.step} total={state.total} hours={state.hours} service={state.service} renew={!!old} /></Card>}>
      <Card>{!known ? <AccountForm busy={busy} onFind={find} /> : <>
        <Account id={state.roblox_id!} name={state.roblox_name} />
        <h2 className="mt-7 text-3xl font-semibold">{left === 1 ? "One more checkpoint" : `${left} more checkpoints`}</h2>
        <p className="mt-2 text-mute">Checkpoint {state.step} is done and saved. {state.service && SERVICE[state.service].name} brings you back here by itself after each one.</p>
        <Button busy={busy} className="mt-6 w-full" onClick={() => open(state.hours)}>{state.service && <ServiceIcon id={state.service} size={22} />}Open checkpoint {state.step + 1}</Button>
        <button type="button" className="mt-4 min-h-10 text-sm text-mute underline underline-offset-4 hover:text-ink" onClick={startOver}>Start over with another service or length</button>
      </>}</Card>
    </TwoColumns>); }
  if (!service) return <Empty title="Keys are not available yet">Checkpoints are being set up. Check back soon.</Empty>;
  const steps = hours === 48 ? service.steps_48 : service.steps_24;
  return (
    <TwoColumns side={<Card>
      <h2 className="mb-5 text-lg font-semibold">{old ? "Your way to more time" : "Your way to the key"}</h2>
      <Path done={0} total={steps} hours={hours} service={service.id} renew={!!old} />
      {captcha && <div className="mt-6"><Captcha passed={human} onPass={() => setHuman(true)} start={session} ask={ask} /></div>}
      <Button className="mt-4 w-full" busy={busy} disabled={!known || (captcha && !human)} onClick={() => open(hours)}>Open {steps > 1 ? "checkpoint 1" : "the checkpoint"}</Button>
      <p className="mt-3 text-center text-sm text-mute">{!known ? "Add your Roblox username first." : captcha && !human ? "Tick the box to open it." : `${SERVICE[service.id].name} brings you back here by itself.`}</p>
    </Card>}>
      <section className="panel divide-y divide-line">
        {old && <div className="p-5 sm:p-7"><Expired k={old} id={state!.roblox_id} name={state!.roblox_name} deleteAt={state!.delete_at!} />
          <button type="button" className="mt-2 min-h-10 text-sm text-mute underline underline-offset-4 hover:text-ink" onClick={reset}>Get a new key instead</button></div>}
        {!(old && known) && <div className="p-5 sm:p-7">{known
          ? <div className="flex flex-wrap items-center justify-between gap-3"><Account id={state!.roblox_id!} name={state!.roblox_name} /><Button kind="ghost" small onClick={() => setEditing(true)}>Not you?</Button></div>
          : <AccountForm busy={busy} onFind={find} />}
          {state?.device && <p className="mt-4 flex items-center gap-2 text-sm text-ok"><Check size={16} aria-hidden="true" />Your device was recognised. The key will work on it right away.</p>}</div>}
        <fieldset className="p-5 sm:p-7">
          <legend className="float-left mb-3 text-lg font-semibold">{old ? "How much time do you want to add?" : "How long should the key work?"}</legend>
          <div className="clear-both grid grid-cols-2 gap-3">{([24, 48] as const).map((h) => (
            <label key={h} className={choiceClass(h === hours)}>
              <input type="radio" name="hours" className="sr-only" checked={h === hours} onChange={() => setHours(h)} />
              <span><span className="block whitespace-nowrap text-xl font-semibold sm:text-2xl">{h} hours</span><span className="text-sm text-mute">{checkpoints(h === 48 ? service.steps_48 : service.steps_24)}</span></span>
            </label>))}</div>
        </fieldset>
        {plans.services.length > 1 && <div className="p-5 sm:p-7"><ServicePicker options={plans.services} value={service.id} hours={hours} onChange={setChoice} /></div>}
        {!old && <RenewForm busy={busy} onRenew={(key) => void act(() => renew(key))} />}
      </section>
    </TwoColumns>
  );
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
