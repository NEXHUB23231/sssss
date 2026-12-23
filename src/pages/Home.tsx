import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { ArrowRight, KeyRound, ShieldCheck, Smartphone, Zap } from "lucide-react";
import { API, loaderCode, rpc, run, supabase } from "../lib/supabase";
import { useApp, useLoad } from "../lib/state";
import type { Script } from "../lib/types";
import { NexusMap } from "../components/NexusMap";
import { ScriptCard } from "../components/ScriptCard";
import { Card, CopyButton, Empty, LinkButton, Loaded, useTitle } from "../components/ui";

export const loadScripts = () =>
  run<Script[]>(supabase.from("scripts").select().eq("status", "published").order("updated_at", { ascending: false }).limit(1000));

type Health = "Online" | "Maintenance" | "Offline";
function useHealth() {
  const [health, setHealth] = useState<Health>();
  useEffect(() => {
    fetch(`${API}/health`).then((r) => r.json())
      .then((d) => setHealth(d.maintenance ? "Maintenance" : d.ok ? "Online" : "Offline"))
      .catch(() => setHealth("Offline"));
  }, []);
  return health;
}

function Stats() {
  const stats = useLoad(() => rpc<{ scripts: number; games: number; users: number }>("public_stats"));
  const health = useHealth();
  const tone = { Online: "text-ok", Maintenance: "text-warn", Offline: "text-bad" };
  const items: [string, string | number | undefined, string?][] = [
    ["Scripts", stats.data?.scripts], ["Games", stats.data?.games], ["Users", stats.data?.users],
    ["Platform status", health, health && tone[health]],
  ];
  return (
    <dl className="card mt-5 grid grid-cols-2 overflow-hidden rounded-2xl lg:grid-cols-4">
      {items.map(([label, value, color], i) => (
        <div key={label} className={`relative flex flex-col gap-2 px-6 py-6 ${i % 2 ? "border-l border-line" : ""} ${i > 1 ? "max-lg:border-t border-line" : ""} ${i === 2 ? "lg:border-l" : ""}`}>
          <dt className="eyebrow text-faint">{label}</dt>
          <dd className={`font-display text-3xl font-bold tabular-nums sm:text-4xl ${color ?? ""}`}>
            {typeof value === "number" ? value.toLocaleString("en-US") : value ?? "–"}
          </dd>
        </div>
      ))}
    </dl>
  );
}

function LoaderBar() {
  return (
    <section aria-label="Loader" className="card mt-14 flex flex-col gap-4 rounded-2xl p-5 sm:mt-16 md:flex-row md:items-center">
      <div className="shrink-0"><p className="font-display text-lg font-semibold">One loader for all games</p><p className="text-sm text-mute">Paste it into your executor</p></div>
      <code className="min-w-0 flex-1 overflow-x-auto whitespace-nowrap rounded-xl bg-black/40 px-4 py-3 font-mono text-sm">{loaderCode()}</code>
      <CopyButton text={loaderCode()} label="COPY LOADER" done="COPIED" kind="main" />
    </section>
  );
}

export function Home() {
  useTitle("");
  const scripts = useLoad(loadScripts);
  return (
    <>
      <section className="grid items-center gap-10 lg:grid-cols-[1.05fr_0.95fr]">
        <div>
          <p className="eyebrow mb-5"><span className="eyebrow-tick" />Premium Roblox script hub</p>
          <h1 className="text-[clamp(2.6rem,6.4vw,4.6rem)] font-extrabold uppercase leading-[0.95]">
            Your ultimate <span className="neon-text">Roblox</span> script hub
          </h1>
          <p className="mt-6 max-w-lg text-lg leading-relaxed text-mute">One loader for every game in the library. It knows where you are playing, checks your key and starts the PC or mobile build for you.</p>
          <div className="mt-8 flex flex-wrap gap-3">
            <LinkButton to="/scripts">BROWSE SCRIPTS<ArrowRight size={18} /></LinkButton>
            <LinkButton to="/key" kind="ghost"><KeyRound size={18} />GET KEY</LinkButton>
          </div>
          <ul className="mt-8 flex flex-wrap items-center gap-x-6 gap-y-2 text-sm text-faint">
            <li className="inline-flex items-center gap-2"><ShieldCheck size={15} className="text-blue" />Server-side keys</li>
            <li className="inline-flex items-center gap-2"><Smartphone size={15} className="text-blue" />PC &amp; mobile</li>
            <li className="inline-flex items-center gap-2"><Zap size={15} className="text-blue" />One loader, every game</li>
          </ul>
        </div>
        <div className="card relative rounded-3xl p-3 sm:p-5">
          <span className="eyebrow absolute left-5 top-5 z-10 text-faint"><span className="size-1.5 animate-pulse rounded-full bg-ok" />Live network</span>
          <NexusMap scripts={scripts.data ?? []} />
        </div>
      </section>
      <LoaderBar />
      <Stats />
      <section className="mt-24">
        <div className="mb-7 flex flex-wrap items-end justify-between gap-3">
          <div>
            <p className="eyebrow mb-2"><span className="eyebrow-tick" />The library</p>
            <h2 className="text-3xl font-bold sm:text-4xl">Recently updated</h2>
          </div>
          <Link to="/scripts" className="group flex items-center gap-1.5 font-medium text-blue">All scripts<ArrowRight size={16} className="transition-transform group-hover:translate-x-1" /></Link>
        </div>
        <Loaded load={scripts}>{(list) => list.length === 0
          ? <Empty title="No scripts yet">Published scripts will show up here.</Empty>
          : <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">{list.slice(0, 6).map((s) => <ScriptCard key={s.id} script={s} />)}</div>}
        </Loaded>
      </section>
    </>
  );
}

export function HowItWorks() {
  useTitle("How it works");
  const { settings } = useApp();
  const devices = settings?.max_devices ?? 1;
  const steps = [
    ["Copy the loader", <>There is one loader for every supported game.</>],
    ["Run it in your executor", <>Join a game from the library, paste the loader and execute it. It finds the right script and the PC or mobile version.</>],
    ["Get a key", <>Press “Get key” in the window and open the copied link, or go to the <Link className="text-blue hover:underline" to="/key">key page</Link>. Finish the checkpoints. You do not need an account.</>],
    ["Paste the key", <>It is remembered until it expires and works on {devices === 1 ? "one device" : `up to ${devices} devices`}.</>],
  ] as const;
  return (
    <div className="mx-auto max-w-3xl">
      <p className="eyebrow mb-3"><span className="eyebrow-tick" />Getting started</p>
      <h1 className="text-4xl font-bold sm:text-5xl">How it works</h1>
      <Card className="mt-8">
        <div className="mb-3 flex flex-wrap items-center justify-between gap-3"><h2 className="text-lg font-semibold">Loader for every game</h2><CopyButton text={loaderCode()} label="COPY LOADER" done="COPIED" kind="main" small /></div>
        <code className="block overflow-x-auto rounded-xl bg-black/40 p-4 font-mono text-sm">{loaderCode()}</code>
      </Card>
      <ol className="mt-10 space-y-8 border-l border-line pl-8">
        {steps.map(([title, text], i) => (
          <li key={title} className="relative">
            <span className="neon absolute -left-12 grid size-8 place-items-center rounded-lg font-display font-bold text-[#080914]">{i + 1}</span>
            <h2 className="text-xl font-semibold">{title}</h2>
            <p className="mt-1.5 text-mute">{text}</p>
          </li>
        ))}
      </ol>
      <p className="mt-10 text-mute">Something not loading? <Link className="text-blue hover:underline" to="/account/support">Open a support ticket</Link>.</p>
    </div>
  );
}
