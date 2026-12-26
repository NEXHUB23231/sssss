import { useMemo, type ReactNode } from "react";
import { Link, useParams, useSearchParams } from "react-router-dom";
import { ArrowLeft, ExternalLink, Gem, KeyRound, Search } from "lucide-react";
import { useCovers } from "../lib/covers";
import { loaderCode, run, supabase } from "../lib/supabase";
import { useLoad } from "../lib/state";
import { CATEGORY_LABEL, STATE_LABEL, ago, date, dateTime, inTop, isPremiere, premiumFirst, until, type Category, type Script, type State } from "../lib/types";
import { Cover, PremiumTag, ScriptGrid, StateLabel, useCountdown } from "../components/ScriptCard";
import { Button, Card, Choices, CopyButton, Empty, LinkButton, Loaded, PageHead, buttonClass, useTitle } from "../components/ui";
import { loadScripts } from "./Home";

const SORTS: Record<string, [string, (a: Script, b: Script) => number]> = {
  updated: ["Recently updated", (a, b) => b.updated_at.localeCompare(a.updated_at)],
  added: ["Recently added", (a, b) => b.created_at.localeCompare(a.created_at)],
  popular: ["Most loaded", (a, b) => b.loads - a.loads],
  name: ["Name A–Z", (a, b) => a.name.localeCompare(b.name)],
};

export function Library() {
  useTitle("Scripts");
  const [params, setParams] = useSearchParams();
  const scripts = useLoad(loadScripts);
  const q = params.get("q") ?? "", cat = params.get("category") ?? "", sort = params.get("sort") ?? "updated", state = params.get("status") ?? "", access = params.get("access") ?? "";
  const set = (name: string, value: string) => setParams((p) => { value ? p.set(name, value) : p.delete(name); return p; }, { replace: true });

  const list = useMemo(() => {
    const words = q.toLowerCase().split(/\s+/).filter(Boolean);
    return (scripts.data ?? [])
      .filter((s) => (!access || s.premium === (access === "premium")) && (!cat || s.category === cat) && (!state || (state === "premiere" ? isPremiere(s) : !isPremiere(s) && s.state === state)) && words.every((w) => `${s.name} ${s.game_name} ${s.description}`.toLowerCase().includes(w)))
      // sorted by loads this is the top list, where a Premium script needs its place
      .sort((a, b) => (sort === "popular" ? Number(inTop(b)) - Number(inTop(a)) : premiumFirst(a, b)) || Number(isPremiere(b)) - Number(isPremiere(a)) || (SORTS[sort] ?? SORTS.updated)[1](a, b));
  }, [scripts.data, q, cat, sort, state, access]);
  const every = scripts.data ?? [], vip = every.filter((s) => s.premium), all = access ? every.filter((s) => s.premium === (access === "premium")) : every, cats = (Object.keys(CATEGORY_LABEL) as Category[]).filter((c) => all.some((s) => s.category === c));
  const states = [["", "All", all.length], ...(["working", "updating", "offline"] as State[]).map((x) => [x, STATE_LABEL[x], all.filter((s) => !isPremiere(s) && s.state === x).length]), ["premiere", "Premieres", all.filter(isPremiere).length]] as [string, string, number][];

  return (
    <>
      <PageHead title="Script library" action={<CopyButton text={loaderCode()} label="Copy loader" kind="main" />}>One loader starts every script here. Join the game first, it finds the right one.</PageHead>
      <nav aria-label="Kind of scripts" className="mb-5 flex gap-1 border-b border-line2">{([["", "All scripts", every.length], ["free", "Free", every.length - vip.length], ["premium", "Premium", vip.length]] as [string, string, number][]).map(([id, label, n]) => (
        <button key={id} type="button" aria-current={access === id ? "page" : undefined} onClick={() => set("access", id)} className={`-mb-px inline-flex min-h-12 items-center gap-2 border-b-2 px-3 font-medium sm:px-5 ${access === id ? id === "premium" ? "goldtab" : "border-brand text-ink" : "border-transparent text-mute hover:text-ink"}`}>{id === "premium" && <Gem size={16} className="goldtext" aria-hidden="true" />}{label}<span className="text-sm tabular-nums opacity-70">{n}</span></button>))}</nav>
      <div className="flex flex-col gap-3 sm:flex-row">
        <div className="relative flex-1">
          <Search size={18} className="pointer-events-none absolute left-4 top-1/2 -translate-y-1/2 text-mute" />
          <input type="search" value={q} onChange={(e) => set("q", e.target.value)} placeholder="Search scripts or games" aria-label="Search scripts or games" className="field pl-11!" />
        </div>
        <select value={sort} onChange={(e) => set("sort", e.target.value)} aria-label="Sort by" className="field sm:w-52!">
          {Object.entries(SORTS).map(([id, [label]]) => <option key={id} value={id}>{label}</option>)}
        </select>
      </div>
      <div className="mt-4 flex flex-wrap gap-x-8 gap-y-3">
        {(states.filter(([id, , n]) => id && n > 0).length > 1 || state) && <Choices label="Status" options={states.filter(([id, , n]) => !id || n > 0 || state === id)} value={state} onChange={(v) => set("status", v)} />}
        {(cats.length > 1 || cat) && <Choices label="Category" options={[["", "Any type"], ...cats.map((c) => [c, CATEGORY_LABEL[c]] as [string, string])]} value={cat} onChange={(v) => set("category", v)} />}
      </div>
      <div className="mt-8">
        <Loaded load={scripts}>{() => list.length === 0
          ? access === "premium" && !vip.length ? <Empty title="No Premium scripts yet">The first ones will appear here. A Premium key opens them and every free script.<span className="mt-4 block"><LinkButton to="/shop" kind="ghost" small>See Premium</LinkButton></span></Empty> : <Empty title="No scripts found">{(q || cat || state) && <Button kind="ghost" small className="mt-3" onClick={() => setParams({})}>Clear filters</Button>}</Empty>
          : <ScriptGrid scripts={list} />}
        </Loaded>
      </div>
    </>
  );
}

export function ScriptPage() {
  const { slug = "" } = useParams();
  const load = useLoad(() => run<Script | null>(supabase.from("scripts").select().eq("slug", slug).maybeSingle()), [slug]);
  useTitle(load.data?.name ?? "Script");
  return (
    <Loaded load={load}>{(s) => !s
      ? <Empty title="This script does not exist"><LinkButton to="/scripts" kind="ghost" small className="mt-3">Browse scripts</LinkButton></Empty>
      : <ScriptDetails s={s} />}
    </Loaded>
  );
}

function ScriptDetails({ s }: { s: Script }) {
  const premiere = useCountdown(s);
  const info: [string, ReactNode][] = [
    ["Status", premiere ? "Premiere soon" : <StateLabel script={s} />],
    ["Game", s.game_name || "Any game"], ["Category", CATEGORY_LABEL[s.category]], ["Version", s.version],
    ["Updated", date(s.updated_at)], ["Added", date(s.created_at)], ["Author", s.author_name],
    ["Loads", s.loads.toLocaleString("en-US")], ["Last used", s.last_used_at ? ago(s.last_used_at) : "Not yet"], ["Key", s.premium ? "Premium" : s.needs_key ? "Required" : "Not needed"],
  ];
  const cover = useCovers()[s.slug], more = useLoad(loadScripts);
  const others = (more.data ?? []).filter((x) => x.id !== s.id).sort((a, b) => Number(b.category === s.category) - Number(a.category === s.category) || b.loads - a.loads).slice(0, 3);
  const usable = !premiere && s.state !== "offline";
  return (
    <>
      <Link to="/scripts" className="inline-flex min-h-10 items-center gap-2 text-mute hover:text-ink"><ArrowLeft size={16} />All scripts</Link>
      <section className={`panel relative mt-4 overflow-hidden ${s.premium ? "gold" : ""}`}>
        {cover && <img src={cover} alt="" referrerPolicy="no-referrer" className="absolute inset-0 size-full scale-125 object-cover opacity-30 blur-3xl" />}
        <div className="relative grid items-center gap-7 p-5 sm:p-8 lg:grid-cols-[1.15fr_1fr] lg:gap-10">
          <Cover script={s} eager className="rounded-2xl ring-1 ring-white/20" />
          <div>
            <p className="font-medium">{premiere ? <>Premiere in <span className="tabular-nums">{until(s.release_at!)}</span></> : <StateLabel script={s} />}</p>
            {s.premium && <PremiumTag className="mt-3" />}
            <h1 className="mt-3 text-4xl font-semibold sm:text-5xl">{s.name}</h1>
            <p className="mt-4 text-white/80">{s.loads > 0 ? `Started ${s.loads.toLocaleString("en-US")} ${s.loads === 1 ? "time" : "times"}` : "Not started yet"}{s.last_used_at && `, last ${ago(s.last_used_at)}`}. Updated {ago(s.updated_at)}.</p>
            <div className="mt-7 flex flex-wrap gap-3 max-sm:flex-col">
              {usable && <CopyButton text={loaderCode(s)} label="Copy loader" kind="main" />}
              {s.place_ids.length > 0 && <a className={buttonClass("ghost")} href={`https://www.roblox.com/games/${s.place_ids[0]}`} target="_blank" rel="noreferrer"><ExternalLink size={16} aria-hidden="true" />Open the game</a>}
              {s.premium ? <LinkButton to="/shop" kind="ghost"><Gem size={16} aria-hidden="true" />Get Premium</LinkButton> : s.needs_key && <LinkButton to="/key" kind="ghost"><KeyRound size={16} aria-hidden="true" />Get key</LinkButton>}
            </div>
          </div>
        </div>
      </section>
      <div className="mt-5 grid grid-cols-[minmax(0,1fr)] items-start gap-5 lg:grid-cols-[minmax(0,1fr)_20rem]">
        <div className="min-w-0 space-y-5">
          {premiere && <Card className="border-link/60!"><h2 className="text-lg font-semibold">Premiere in <span className="tabular-nums">{until(s.release_at!)}</span></h2><p className="mt-1 text-mute">The script unlocks on {dateTime(s.release_at!)}, your time. Get your key close to that time so it does not run out.</p></Card>}
          {!premiere && s.state === "updating" && <Card className="border-warn/50!"><h2 className="text-lg font-semibold">This script is being updated</h2><p className="mt-1 text-mute">It still starts, but some features may not work until the update is out.</p></Card>}
          {!premiere && s.state === "offline" && <Card className="border-bad/50!"><h2 className="text-lg font-semibold">This script is offline</h2><p className="mt-1 text-mute">The loader will not start it until it is fixed.</p></Card>}
          <Card>
            <div className="mb-3 flex flex-wrap items-center justify-between gap-3">
              <h2 className="text-lg font-semibold">Loader</h2>
              <CopyButton text={loaderCode(s)} label="Copy" small />
            </div>
            <code className="block break-all rounded-xl bg-black/40 p-4 font-mono text-sm">{loaderCode(s)}</code>
            {s.premium ? <p className="mt-3 text-sm text-mute">Only a Premium key opens this script. <Link to="/shop" className="text-link hover:underline">See Premium</Link>.</p> : s.needs_key && <p className="mt-3 text-sm text-mute">{s.place_ids.length > 0 && "The same loader works in every game here. "}It asks for a key. <Link to="/key" className="text-link hover:underline">Get one here</Link>, no account needed.</p>}
          </Card>
          {!premiere && s.changes && <Card><h2 className="mb-3 text-lg font-semibold">What's new in v{s.version}</h2><p className="whitespace-pre-wrap break-words text-mute">{s.changes}</p></Card>}
          <Card><h2 className="mb-3 text-lg font-semibold">About</h2><p className="whitespace-pre-wrap break-words text-mute">{s.description || "No description yet."}</p></Card>
        </div>
        <Card>
          <dl className="space-y-3">{info.map(([k, v]) => <div key={k} className="flex justify-between gap-4"><dt className="text-mute">{k}</dt><dd className="text-right font-medium">{v}</dd></div>)}</dl>
        </Card>
      </div>
      {others.length > 0 && <section className="mt-14"><div className="mb-5 flex items-center justify-between gap-4"><h2 className="text-2xl font-semibold">More scripts</h2><Link to="/scripts" className="text-link">See all</Link></div><ScriptGrid scripts={others} /></section>}
    </>
  );
}
