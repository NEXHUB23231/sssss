import { useEffect, useState, type FormEvent } from "react";
import { API, rpc, run, supabase } from "../lib/supabase";
import { useAction, useApp, useLoad } from "../lib/state";
import { dateTime, keyState, type AccessKey } from "../lib/types";
import { Badge, Button, Card, CopyButton, Empty, Field, LinkButton, Loaded, Loading, useTitle } from "../components/ui";

export const loadKeys = (userId: string) =>
  run<AccessKey[]>(supabase.from("access_keys").select().eq("user_id", userId).order("created_at", { ascending: false }).limit(10));

function useNow() {
  const [now, setNow] = useState(Date.now());
  useEffect(() => { const t = setInterval(() => setNow(Date.now()), 1000); return () => clearInterval(t); }, []);
  return now;
}

/** The active key with a live countdown. */
export function ActiveKey({ k, onExpire }: { k: AccessKey; onExpire: () => void }) {
  const left = Math.max(0, Date.parse(k.expires_at) - useNow());
  const done = left === 0;
  useEffect(() => { if (done) onExpire(); }, [done, onExpire]);
  const total = k.hours * 36e5;
  const part = (ms: number, mod: number) => String(Math.floor(left / ms) % mod).padStart(2, "0");
  return (
    <div>
      <div className="flex flex-wrap items-center justify-between gap-3">
        <Badge tone="active">Active</Badge>
        <span className="font-mono text-sm text-mute">Expires {dateTime(k.expires_at)}</span>
      </div>
      <code className="mt-4 block break-all font-mono text-lg font-semibold sm:text-xl">{k.key}</code>
      <div className="mt-4 h-1.5 overflow-hidden rounded-full bg-white/10"><div className="neon h-full rounded-full" style={{ width: `${(left / total) * 100}%` }} /></div>
      <div className="mt-4 flex flex-wrap items-center justify-between gap-3">
        <span className="font-mono text-2xl font-semibold tabular-nums">{part(36e5, 1000)}:{part(6e4, 60)}:{part(1e3, 60)}</span>
        <CopyButton text={k.key} label="COPY KEY" done="COPIED" kind="main" small />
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
      <Field label="Check or add a key" hint={<span role="status">{text || "A key you received from staff is added to your account here."}</span>}>{(id) =>
        <div className="flex gap-2"><input id={id} required value={value} onChange={(e) => setValue(e.target.value)} placeholder="NEXUS-24-…" autoComplete="off" spellCheck={false} className="field font-mono" /><Button type="submit" kind="ghost" small busy={busy}>Check</Button></div>}
      </Field>
    </form>
  );
}

export function KeyPage() {
  useTitle("Get key");
  const { ready, session } = useApp();
  return (
    <div className="mx-auto max-w-3xl">
      <h1 className="text-4xl font-bold sm:text-5xl">Get your key</h1>
      <p className="mt-3 max-w-xl text-mute">One key unlocks every script in the library. It is created on the server and tied to your account.</p>
      <div className="mt-8">{!ready ? <Loading /> : session ? <Keys userId={session.user.id} /> :
        <Empty title="Sign in to get a key">
          Keys belong to an account, so you can always find yours again.
          <div className="mt-5 flex flex-wrap justify-center gap-3"><LinkButton to="/register?next=%2Fkey">Create account</LinkButton><LinkButton to="/login?next=%2Fkey" kind="ghost">Sign in</LinkButton></div>
        </Empty>}
      </div>
    </div>
  );
}

function Keys({ userId }: { userId: string }) {
  const { refresh, settings } = useApp();
  const { act, busy } = useAction();
  const provider = settings?.key_provider ?? "free";
  const load = useLoad(async () => ({ keys: await loadKeys(userId), can: await rpc<{ can_48h: boolean; streak: number; needed: number }>("key_eligibility") }), [userId]);
  // free: issue straight away; work.ink / lootlabs: start a link step and redirect to it
  const claim = (hours: number) => act(async () => {
    if (provider === "free") { await rpc("claim_key", { p_hours: hours }); await load.reload(); return; }
    const { token } = await rpc<{ token: string }>("start_key_gate", { p_hours: hours });
    const r = await fetch(`${API}/gate/start?gate=${token}`).then((x) => x.json());
    if (!r.ok || !r.url) throw new Error(r.error || "Could not start the link step");
    window.location.href = r.url;
  }, provider === "free" ? "Your key is ready" : undefined);
  const daily = () => act(async () => { await rpc("claim_daily"); await Promise.all([load.reload(), refresh()]); }, "Daily reward claimed");
  const label = (h: number) => (provider === "free" ? `GENERATE ${h}H KEY` : `UNLOCK ${h}H KEY`);
  return (
    <Loaded load={load}>{({ keys, can }) => {
      const active = keys.find((k) => keyState(k) === "active");
      const old = keys.filter((k) => k !== active);
      return (
        <div className="space-y-5">
          {active ? <Card><ActiveKey k={active} onExpire={load.reload} /></Card> : (
            <div className="grid gap-4 sm:grid-cols-2">
              <Card className="flex flex-col"><h2 className="text-4xl font-bold">24h</h2><p className="mb-6 mt-2 text-mute">{provider === "free" ? "Free for everyone. Get a new one when it runs out." : "Complete a short link to unlock your key."}</p><Button className="mt-auto" busy={busy} onClick={() => claim(24)}>{label(24)}</Button></Card>
              <Card className="flex flex-col"><h2 className="neon-text text-4xl font-bold">48h</h2>
                {can.can_48h ? <><p className="mb-6 mt-2 text-mute">Unlocked for you.</p><Button className="mt-auto" busy={busy} onClick={() => claim(48)}>{label(48)}</Button></>
                  : <><p className="mb-6 mt-2 text-mute">Claim the daily reward {can.needed} days in a row, or have VIP rank. Your last streak: {can.streak}.</p><Button kind="ghost" className="mt-auto" busy={busy} onClick={daily}>CLAIM DAILY REWARD</Button></>}
              </Card>
            </div>
          )}
          {provider !== "free" && settings?.key_note && <p className="text-center text-sm text-mute">{settings.key_note}</p>}
          <Card><KeyChecker onAttached={load.reload} /></Card>
          {old.length > 0 && <Card><h2 className="mb-3 text-lg font-semibold">Previous keys</h2>
            <ul className="divide-y divide-line">{old.map((k) => <li key={k.id} className="flex flex-wrap items-center justify-between gap-2 py-2.5"><code className="break-all font-mono text-sm text-mute">{k.key}</code><Badge tone={keyState(k)}>{keyState(k)}</Badge></li>)}</ul>
          </Card>}
        </div>
      );
    }}</Loaded>
  );
}
