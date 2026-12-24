import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { Check } from "lucide-react";
import { API, loaderCode, rpc, run, supabase } from "../lib/supabase";
import { useApp, useLoad } from "../lib/state";
import type { Script } from "../lib/types";
import { ScriptRows } from "../components/ScriptRow";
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
    ["Scripts", stats.data?.scripts], ["Games", stats.data?.games], ["Accounts", stats.data?.users], ["Key server", health, health && tone[health]],
  ];
  return (
    <dl className="mt-10 flex flex-wrap gap-x-12 gap-y-4">{items.map(([label, value, color]) => (
      <div key={label} className="flex items-baseline gap-2"><dt className="text-mute">{label}</dt>
        <dd className={`font-semibold tabular-nums ${color ?? ""}`}>{typeof value === "number" ? value.toLocaleString("en-US") : value ?? "–"}</dd></div>
    ))}</dl>
  );
}

/** Shows what the loader does in the game the visitor picks. Names and versions come from the library. */
function LoaderPreview({ scripts }: { scripts: Script[] }) {
  const [slug, setSlug] = useState("");
  const s = scripts.find((x) => x.slug === slug) ?? scripts[0];
  if (!s) return null;
  const lines = [["Finds your game", s.game_name || s.name], ["Checks your key", s.needs_key ? "Valid on this device" : "Not needed here"], ["Starts the script", `${s.name} ${s.version}, PC or mobile`]];
  return (
    <div className="min-w-0 rounded-lg bg-black p-5 text-white sm:p-6">
      <label htmlFor="preview" className="font-semibold">When you run it in</label>
      <select id="preview" value={s.slug} onChange={(e) => setSlug(e.target.value)} className="mt-2 w-full rounded-md border border-white/35 bg-black px-3 py-2.5 font-display text-lg font-bold hover:border-white">
        {scripts.map((x) => <option key={x.id} value={x.slug}>{x.game_name || x.name}</option>)}
      </select>
      <ul className="mt-5 space-y-4" aria-live="polite">{lines.map(([what, result]) => (
        <li key={what} className="flex gap-3"><Check size={20} strokeWidth={3} className="mt-0.5 shrink-0 text-ok" /><span><span className="block font-semibold">{what}</span><span className="text-white/70">{result}</span></span></li>
      ))}</ul>
    </div>
  );
}

export function Home() {
  useTitle("");
  const scripts = useLoad(loadScripts);
  return (
    <>
      <section className="bleed -mt-10 bg-brand py-12 text-onbrand sm:-mt-14 sm:py-20">
        <div className="grid items-center gap-10 lg:grid-cols-[minmax(0,1fr)_22rem] lg:gap-16">
          <div className="min-w-0">
            <h1 className="text-[clamp(2.5rem,7vw,4.9rem)] font-extrabold leading-[0.98]">One loader for every game</h1>
            <p className="mt-6 max-w-xl text-lg leading-relaxed sm:text-xl">Paste it into your executor, join a supported Roblox game and the right script starts by itself.</p>
            <div className="mt-8 flex flex-wrap gap-3">
              <CopyButton text={loaderCode()} label="Copy loader" kind="white" />
              <Link to="/key" className="inline-flex min-h-12 items-center rounded-md border-2 border-current px-5 font-semibold transition-colors hover:bg-white/15">Get a key</Link>
            </div>
            <code tabIndex={0} aria-label="Loader code" className="mt-6 block overflow-x-auto whitespace-nowrap rounded-md bg-black/25 px-4 py-3 font-mono text-sm">{loaderCode()}</code>
          </div>
          <LoaderPreview scripts={scripts.data ?? []} />
        </div>
      </section>
      <Stats />
      <section className="mt-14">
        <div className="mb-6 flex flex-wrap items-end justify-between gap-3">
          <h2 className="text-3xl font-extrabold sm:text-4xl">Supported games</h2>
          <Link to="/scripts" className="font-semibold text-link hover:underline">See all scripts</Link>
        </div>
        <Loaded load={scripts}>{(list) => list.length === 0 ? <Empty title="No scripts yet">The first ones will appear here.</Empty> : <ScriptRows scripts={list.slice(0, 6)} />}</Loaded>
      </section>
      <section className="mt-20 grid gap-8 lg:grid-cols-[1fr_1.4fr]">
        <div><h2 className="text-3xl font-extrabold sm:text-4xl">Getting a key</h2><p className="mt-4 max-w-md text-mute">Keys are free. You finish a few short checkpoints and the key opens every script here for 24 or 48 hours.</p>
          <LinkButton to="/key" className="mt-6">Get a key</LinkButton></div>
        <ol className="divide-y divide-line border-y border-line">
          {["Choose the checkpoint service you like best", "Finish its checkpoints, no account needed", "Paste the key into the loader window"].map((t, i) => (
            <li key={t} className="flex items-baseline gap-5 py-5 text-lg"><span className="font-display text-2xl font-extrabold text-link">{i + 1}</span>{t}</li>))}
        </ol>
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
    ["Get a key", <>Press “Get key” in the window and open the copied link, or go to the <Link className="text-link hover:underline" to="/key">key page</Link>. Finish the checkpoints. You do not need an account.</>],
    ["Paste the key", <>It is remembered until it expires and works on {devices === 1 ? "one device" : `up to ${devices} devices`}.</>],
  ] as const;
  return (
    <div className="mx-auto max-w-3xl">
      <h1 className="text-4xl font-extrabold sm:text-5xl">How it works</h1>
      <Card className="mt-8">
        <div className="mb-3 flex flex-wrap items-center justify-between gap-3"><h2 className="text-lg font-semibold">Loader for every game</h2><CopyButton text={loaderCode()} label="Copy loader" done="Copied" kind="main" small /></div>
        <code className="block overflow-x-auto rounded-md bg-black/40 p-4 font-mono text-sm">{loaderCode()}</code>
      </Card>
      <ol className="mt-10 divide-y divide-line border-y border-line">
        {steps.map(([title, text], i) => (
          <li key={title} className="grid grid-cols-[3rem_1fr] py-6">
            <span className="font-display text-3xl font-extrabold leading-none text-link">{i + 1}</span>
            <div><h2 className="text-xl font-bold">{title}</h2><p className="mt-1.5 text-mute">{text}</p></div>
          </li>
        ))}
      </ol>
      <p className="mt-10 text-mute">Something not loading? <Link className="text-link hover:underline" to="/account/support">Open a support ticket</Link>.</p>
    </div>
  );
}
