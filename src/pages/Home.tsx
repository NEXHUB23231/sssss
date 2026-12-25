import { useEffect, useState, type ReactNode } from "react";
import { Link } from "react-router-dom";
import { ChevronDown, KeyRound, Megaphone } from "lucide-react";
import { API, loaderCode, rpc, run, supabase } from "../lib/supabase";
import { useApp, useLoad } from "../lib/state";
import { useStoredKey } from "../lib/keytime";
import { ago, isPremiere, until, type Announcement, type Script } from "../lib/types";
import { EXECUTORS, ExecutorIcon } from "../components/Executor";
import { Cover, ScriptGrid } from "../components/ScriptCard";
import { Card, CopyButton, Empty, LinkButton, Loaded, PageHead, buttonClass, useTitle } from "../components/ui";

export const loadScripts = () =>
  run<Script[]>(supabase.from("scripts").select().eq("status", "published").order("updated_at", { ascending: false }).limit(1000));

/** The announcement for everyone, set in the admin panel. */
function News() {
  const { data } = useLoad(() => run<Announcement[]>(supabase.from("announcements").select().eq("global", true).or("ends_at.is.null,ends_at.gt.now").order("created_at", { ascending: false }).limit(1)));
  const n = data?.[0];
  if (!n) return null;
  return (
    <section aria-label="Announcement" className="mx-auto mb-10 flex max-w-3xl items-start gap-4 rounded-2xl border border-link/45 bg-panel/90 p-5 text-left">
      <span className="grid size-10 shrink-0 place-items-center rounded-full bg-brand text-onbrand"><Megaphone size={19} aria-hidden="true" /></span>
      <div className="min-w-0 flex-1"><h2 className="break-words text-lg font-semibold leading-snug">{n.title}</h2>
        {n.body && <p className="mt-1 whitespace-pre-line break-words text-white/80">{n.body}</p>}
        <time dateTime={n.created_at} className="mt-2 block text-sm text-mute">{ago(n.created_at)}</time></div>
    </section>
  );
}

export type PublicStats = { scripts: number; games: number; users: number; loads: number; players: number; countries: number };
/** The key this browser remembers: time left, or a way to renew it. */
function MyKey() {
  const { settings } = useApp();
  const grace = settings?.key_grace_hours ?? 24, k = useStoredKey(grace);
  if (!k) return null;
  return (
    <section aria-label="Your key" className="panel mx-auto mb-8 flex max-w-3xl flex-wrap items-center gap-x-5 gap-y-4 p-4 sm:p-5">
      <span className={`grid size-11 shrink-0 place-items-center rounded-full ${k.expired ? "bg-warn text-black" : "bg-brand text-onbrand"}`}><KeyRound size={20} aria-hidden="true" /></span>
      <span className="min-w-0 flex-1 basis-60"><span className="block font-semibold">{k.expired ? "Your key expired" : `Your key works for ${until(k.until)}`}</span>
        <code className="block font-mono text-sm text-mute [overflow-wrap:anywhere]">{k.key}</code>
        {k.expired && <span className="mt-0.5 block text-sm text-warn">Renew it within {until(new Date(Date.parse(k.until) + grace * 36e5).toISOString())} to keep it</span>}</span>
      {k.expired ? <LinkButton to="/key" small className="max-sm:w-full">Renew this key</LinkButton> : <CopyButton text={k.key} label="Copy key" small className="max-sm:w-full" />}
    </section>
  );
}

/** The five most started scripts. */
function Popular({ scripts }: { scripts: Script[] }) {
  const list = scripts.filter((s) => s.loads > 0).sort((a, b) => b.loads - a.loads).slice(0, 5);
  if (list.length < 5) return null;
  return (
    <section className="mt-14"><h2 className="mb-6 text-3xl font-semibold sm:text-4xl">Played the most</h2>
      <div className="grid gap-5 lg:grid-cols-[1.25fr_1fr]">
      <Link to={`/scripts/${list[0].slug}`} className="panel group relative block overflow-hidden">
        <Cover script={list[0]} eager className="h-full! min-h-72" />
        <span className="absolute inset-x-0 bottom-0 bg-gradient-to-t from-black/90 via-black/55 to-transparent p-5 pt-24 sm:p-7 sm:pt-28"><span className="text-white/85">Most started script</span><span className="mt-1 block text-3xl font-semibold tracking-tight">{list[0].name}</span><span className="mt-1 block text-white/85">{list[0].loads.toLocaleString("en-US")} starts</span></span>
      </Link>
      <ol start={2} className="panel divide-y divide-line">{list.slice(1).map((s, i) => (
        <li key={s.id}><Link to={`/scripts/${s.slug}`} className="group flex items-center gap-4 p-4 hover:bg-white/[0.04]"><span className="w-5 text-center font-semibold text-mute">{i + 2}</span><span className="w-28 shrink-0"><Cover script={s} className="rounded-lg" /></span>
          <span className="min-w-0"><span className="block font-semibold leading-snug">{s.name}</span><span className="text-sm text-mute">{s.loads.toLocaleString("en-US")} starts</span></span></Link></li>))}</ol></div>
    </section>
  );
}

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
  const stats = useLoad(() => rpc<PublicStats>("public_stats"));
  const health = useHealth();
  const dot = { Online: "bg-ok", Maintenance: "bg-warn", Offline: "bg-bad" };
  const n = (v?: number) => v === undefined ? "–" : v.toLocaleString("en-US");
  const items = [[n(stats.data?.scripts), "scripts"], [n(stats.data?.loads), "script starts"], [n(stats.data?.players), stats.data?.players === 1 ? "player" : "players"]];
  return (
    <ul className="mt-9 flex flex-wrap items-center justify-center gap-x-7 gap-y-2 text-white/80">
      <li className="flex items-center gap-2"><span className={`size-2 rounded-full ${health ? dot[health] : "bg-white/40"}`} />{health ? `Key server ${health.toLowerCase()}` : "Checking key server"}</li>
      {items.map(([value, label]) => <li key={label}><strong className="font-semibold text-white">{value}</strong> {label}</li>)}
    </ul>
  );
}

const STEPS = [["Copy the loader", "One line of code. It is the same for every game in the library."], ["Run it in your executor", "Join a supported game first. The loader picks the script and the PC or mobile version."], ["Paste your key", "Finish the checkpoints, copy the key and paste it into the window. It is remembered until it expires."]];

function Questions() {
  const { settings } = useApp();
  const n = settings?.max_devices ?? 1;
  const list = [
    ["Do I need an account?", "Not on this site. You only tell us your Roblox username, so the key can be made for you. An account keeps your keys in one place and lets you open support tickets."],
    ["How long does a key last?", "24 or 48 hours, you choose. One key opens every script in the library."],
    ["What happens when my key expires?", `You have ${settings?.key_grace_hours ?? 24} hours to renew it on the Get key page. You keep the same key, so you do not have to paste a new one. After that it is deleted and you get a new one.`],
    ["Can I share my key?", `A key locks to the first ${n === 1 ? "device" : `${n} devices`} it is used on, so it will not work for a friend.`],
    ["What does the loader send?", "Your Roblox name and id, the name of your executor, the scripts you start, a scrambled device id and your country. They are stored with your key so it can be locked to you and so support can help. The list of started scripts stays after the key is deleted."],
    ["Why are there checkpoints?", "They pay for the work on the scripts and keep the keys free."],
    ...(settings?.block_vpn || settings?.block_adblock ? [["Why can I not use a VPN or an ad blocker?", "The checkpoints do not count with them, so the key page asks you to turn them off first. Your address is checked with proxycheck.io. You can turn them back on once you have your key."]] : []),
    ...(settings?.captcha ? [["Why do I have to solve a puzzle?", "It stops programs that collect keys in bulk. You drag one piece into place, once per key."]] : []),
    ["What if my game is not listed?", "The loader will tell you that the game is not supported yet. New games are added to the library as they are finished."],
  ];
  return (
    <section className="mt-24 grid gap-8 lg:grid-cols-[1fr_1.6fr]">
      <div><h2 className="text-3xl font-semibold sm:text-4xl">Questions</h2><p className="mt-3 text-mute">Something else? <Link to="/account/support" className="text-link hover:underline">Open a support ticket</Link>.</p></div>
      <div className="space-y-3">{list.map(([q, a]) => (
        <details key={q} className="panel group"><summary className="flex items-center justify-between gap-4 px-5 py-4 font-medium">{q}<ChevronDown size={18} className="shrink-0 text-mute transition-transform group-open:rotate-180" /></summary><p className="px-5 pb-5 text-mute">{a}</p></details>
      ))}</div>
    </section>
  );
}

export function Home() {
  useTitle("");
  const scripts = useLoad(loadScripts);
  const { settings } = useApp();
  const all = scripts.data ?? [], list = all.filter((s) => !isPremiere(s));
  const soon = all.filter(isPremiere).sort((a, b) => a.release_at!.localeCompare(b.release_at!));
  return (
    <>
      <MyKey />
      <News />
      <section className="pt-6 text-center sm:pt-12">
        <h1 className="mx-auto max-w-3xl text-[clamp(2.5rem,6.4vw,4.4rem)] font-semibold leading-[1.04]">One loader for all your games</h1>
        <p className="mx-auto mt-5 max-w-xl text-lg leading-relaxed text-white/80">Paste it once. It finds the Roblox game you are in, checks your key and starts the right script on PC or mobile.</p>
        <div className="mt-8 flex flex-wrap justify-center gap-3"><CopyButton text={loaderCode()} label="Copy loader" kind="main" /><LinkButton to="/key" kind="ghost">Get a key</LinkButton></div>
        <Stats />
        {list.length >= 5 && <div className="fan mt-14 pb-16 sm:mt-16">{list.slice(0, 5).map((s) => (
          <Link key={s.id} to={`/scripts/${s.slug}`} aria-label={s.name}><Cover script={s} eager className="aspect-[16/10]! rounded-[1.15rem] shadow-[0_30px_70px_#000a] ring-1 ring-white/20" /></Link>))}</div>}
      </section>
      {soon.length > 0 && <section className="mt-14"><h2 className="mb-6 text-3xl font-semibold sm:text-4xl">Upcoming premieres</h2><ScriptGrid scripts={soon} /></section>}
      <Popular scripts={list} />
      <section className="mt-20">
        <div className="mb-6 flex flex-wrap items-end justify-between gap-3">
          <h2 className="text-3xl font-semibold sm:text-4xl">All scripts</h2>
          <LinkButton to="/scripts" kind="ghost" small>Search scripts</LinkButton>
        </div>
        <Loaded load={scripts}>{() => list.length === 0 ? <Empty title="No scripts yet">The first ones will appear here.</Empty> : <ScriptGrid scripts={list} />}</Loaded>
      </section>
      <section className="mt-24">
        <h2 className="text-3xl font-semibold sm:text-4xl">Running in three steps</h2>
        <ol className="panel mt-7 grid divide-line max-md:divide-y md:grid-cols-3 md:divide-x">{STEPS.map(([title, text], i) => (
          <li key={title} className="p-6 sm:p-7"><span className="grid size-9 place-items-center rounded-full bg-brand text-onbrand font-semibold">{i + 1}</span><h3 className="mt-4 text-xl font-semibold">{title}</h3><p className="mt-2 text-mute">{text}</p></li>))}
        </ol>
      </section>
      <section className="panel mt-24 grid items-center gap-8 overflow-hidden p-7 sm:p-10 lg:grid-cols-[1fr_1.35fr]">
        <div><h2 className="text-3xl font-semibold sm:text-4xl">Runs in your executor</h2>
          <p className="mt-3 text-mute">Windows, Mac, Android and iPhone. The loader gives phones their own version of each script.</p>
          <LinkButton to="/executors" kind="ghost" className="mt-6">See all {EXECUTORS.length} executors</LinkButton></div>
        <ul className="flex flex-wrap gap-3 lg:justify-end">{EXECUTORS.filter((e) => e.icon !== false).slice(0, 16).map((e) => <li key={e.id} title={e.name} className="transition-transform hover:-translate-y-1"><ExecutorIcon name={e.name} size={56} /><span className="sr-only">{e.name}</span></li>)}</ul>
      </section>
      <Questions />
      {settings?.discord_url && <section className="mt-24 flex flex-wrap items-center justify-between gap-6 rounded-[1.75rem] border border-line2 bg-white/[0.06] p-8 sm:p-10">
        <div><h2 className="text-3xl font-semibold">Join us on Discord</h2><p className="mt-2 text-white/85">New scripts, updates and help from the team.</p></div>
        <a href={settings.discord_url} target="_blank" rel="noreferrer" className={buttonClass()}>Open Discord</a></section>}
    </>
  );
}

export function HowItWorks() {
  useTitle("How it works");
  const { settings } = useApp();
  const devices = settings?.max_devices ?? 1;
  const steps: [string, ReactNode, ReactNode?][] = [
    ["Copy the loader", <>There is one loader for every supported game. You never need a second one.</>],
    ["Run it in your executor", <>Join a game from the library, paste the loader and execute it. It finds the right script and the PC or mobile version.</>, <><LinkButton to="/scripts" kind="ghost" small>See the games</LinkButton><LinkButton to="/executors" kind="ghost" small>Supported executors</LinkButton></>],
    ["Get a key", <>Press “Get key” in the window and open the copied link, or go to the key page. Finish the checkpoints. You do not need an account.</>, <LinkButton to="/key" kind="ghost" small>Get key</LinkButton>],
    ["Paste the key", <>It is remembered until it expires and works on {devices === 1 ? "one device" : `up to ${devices} devices`}. An expired key can be renewed, so you keep the same one.</>],
  ];
  const problems = [
    ["This game is not supported yet", "We have no script for this game. Join one from the library and run the loader there."],
    ["This key is locked to another device (HWID)", "A key belongs to the first device it was used on. Get a separate key for the second one, or ask support to reset it."],
    ["This key expired", "Press Get key in the loader and finish the checkpoints. The same key works again, you do not have to paste a new one."],
    ["That was too fast", "The checkpoint ended before its steps could be done. Open it again and finish every step."],
    ["Turn off your VPN or ad blocker", "Checkpoints do not count with them. Turn them off, get your key and turn them back on."],
    ["Nothing happens after I run it", "Wait until the game has fully loaded and run it again. If it stays quiet, update your executor."],
  ];
  return (
    <>
      <PageHead title="How it works">From the loader to a running script in four steps.</PageHead>
      <div className="grid grid-cols-[minmax(0,1fr)] items-start gap-5 lg:grid-cols-[minmax(0,1fr)_24rem]">
        <ol className="panel px-5 sm:px-8">{steps.map(([title, text, links], i) => (
          <li key={title} className="relative grid grid-cols-[3.5rem_1fr] py-7">
            {i < steps.length - 1 && <span aria-hidden="true" className="absolute -bottom-7 left-[1.1875rem] top-[4.25rem] w-0.5 bg-white/12" />}
            <span className="relative grid size-10 place-items-center rounded-full bg-brand font-semibold text-onbrand">{i + 1}</span>
            <div><h2 className="pt-1 text-xl font-semibold">{title}</h2><p className="mt-1.5 text-mute">{text}</p>{links && <div className="mt-4 flex flex-wrap gap-2">{links}</div>}</div>
          </li>))}
        </ol>
        <Card className="lg:sticky lg:top-24"><h2 className="text-lg font-semibold">Loader for every game</h2>
          <code className="mt-4 block break-all rounded-xl bg-black/40 p-4 font-mono text-sm">{loaderCode()}</code>
          <CopyButton text={loaderCode()} label="Copy loader" kind="main" className="mt-4 w-full" /></Card>
      </div>
      <section className="mt-14"><h2 className="text-2xl font-semibold sm:text-3xl">When something goes wrong</h2>
        <ul className="mt-6 grid gap-4 md:grid-cols-2">{problems.map(([title, text]) => <li key={title} className="panel p-5"><h3 className="text-lg font-semibold leading-snug">{title}</h3><p className="mt-1.5 text-mute">{text}</p></li>)}</ul>
        <p className="mt-6 text-mute">Something else? <Link className="text-link" to="/account/support">Open a support ticket</Link>.</p></section>
    </>
  );
}
