import { useMemo, type ReactNode } from "react";
import { Link, useParams, useSearchParams } from "react-router-dom";
import { ArrowLeft, Plus, Search } from "lucide-react";
import { loaderCode, run, supabase } from "../lib/supabase";
import { useLoad } from "../lib/state";
import { CATEGORY_LABEL, ago, date, dateTime, isPremiere, until, type Script } from "../lib/types";
import { Cover, ScriptGrid, StateLabel, useCountdown } from "../components/ScriptCard";
import { Button, Card, CopyButton, Empty, LinkButton, Loaded, useTitle } from "../components/ui";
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
  const q = params.get("q") ?? "", cat = params.get("category") ?? "", sort = params.get("sort") ?? "updated";
  const set = (name: string, value: string) => setParams((p) => { value ? p.set(name, value) : p.delete(name); return p; }, { replace: true });

  const list = useMemo(() => {
    const words = q.toLowerCase().split(/\s+/).filter(Boolean);
    return (scripts.data ?? [])
      .filter((s) => (!cat || s.category === cat) && words.every((w) => `${s.name} ${s.game_name} ${s.description}`.toLowerCase().includes(w)))
      .sort((a, b) => Number(isPremiere(b)) - Number(isPremiere(a)) || (SORTS[sort] ?? SORTS.updated)[1](a, b));
  }, [scripts.data, q, cat, sort]);

  return (
    <>
      <div className="flex flex-wrap items-center justify-between gap-4">
        <h1 className="text-4xl font-semibold sm:text-5xl">Script library</h1>
        <LinkButton to="/submit" kind="ghost" small><Plus size={16} />Submit script</LinkButton>
      </div>
      <div className="mt-8 flex flex-col gap-3 sm:flex-row">
        <div className="relative flex-1">
          <Search size={18} className="pointer-events-none absolute left-4 top-1/2 -translate-y-1/2 text-mute" />
          <input type="search" value={q} onChange={(e) => set("q", e.target.value)} placeholder="Search scripts or games" aria-label="Search scripts or games" className="field pl-11!" />
        </div>
        <select value={sort} onChange={(e) => set("sort", e.target.value)} aria-label="Sort by" className="field sm:w-52!">
          {Object.entries(SORTS).map(([id, [label]]) => <option key={id} value={id}>{label}</option>)}
        </select>
      </div>
      <div className="mt-4 flex flex-wrap gap-2" role="group" aria-label="Category">
        {[["", "All"], ...Object.entries(CATEGORY_LABEL)].map(([id, label]) => (
          <button key={id} aria-pressed={cat === id} onClick={() => set("category", id)}
            className={`min-h-10 rounded-full border px-3.5 text-sm font-semibold transition-colors ${cat === id ? "border-white bg-white text-black" : "border-line2 text-mute hover:border-white hover:text-ink"}`}>{label}</button>
        ))}
      </div>
      <div className="mt-8">
        <Loaded load={scripts}>{() => list.length === 0
          ? <Empty title="No scripts found">{(q || cat) && <Button kind="ghost" small className="mt-3" onClick={() => setParams({})}>Clear filters</Button>}</Empty>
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
    ["Loads", s.loads.toLocaleString("en-US")], ["Last used", s.last_used_at ? ago(s.last_used_at) : "Not yet"], ["Key", s.needs_key ? "Required" : "Not needed"],
  ];
  return (
    <>
      <Link to="/scripts" className="inline-flex items-center gap-2 text-mute hover:text-ink"><ArrowLeft size={16} />All scripts</Link>
      <h1 className="mt-5 text-4xl font-semibold sm:text-5xl">{s.name}</h1>
      <div className="mt-8 grid items-start gap-5 lg:grid-cols-[1fr_20rem]">
        <div className="min-w-0 space-y-5">
          <Cover script={s} eager className="rounded-[1.25rem] ring-1 ring-white/15" />
          {premiere && <Card className="border-link/60!"><h2 className="text-lg font-semibold">Premiere in <span className="tabular-nums">{until(s.release_at!)}</span></h2><p className="mt-1 text-mute">The script unlocks on {dateTime(s.release_at!)}, your time. Get your key close to that time so it does not run out.</p></Card>}
          {!premiere && s.state === "updating" && <Card className="border-warn/50!"><h2 className="text-lg font-semibold">This script is being updated</h2><p className="mt-1 text-mute">It still starts, but some features may not work until the update is out.</p></Card>}
          {!premiere && s.state === "offline" && <Card className="border-bad/50!"><h2 className="text-lg font-semibold">This script is offline</h2><p className="mt-1 text-mute">The loader will not start it until it is fixed.</p></Card>}
          <Card>
            <div className="mb-3 flex flex-wrap items-center justify-between gap-3">
              <h2 className="text-lg font-semibold">Loader</h2>
              <CopyButton text={loaderCode(s)} label="Copy loader" done="Copied" kind="main" small />
            </div>
            <code className="block break-all rounded-xl bg-black/40 p-4 font-mono text-sm">{loaderCode(s)}</code>
            {s.needs_key && <p className="mt-3 text-sm text-mute">{s.place_ids.length > 0 && "The same loader works in every game here. "}It asks for a key. <Link to="/key" className="text-link hover:underline">Get one here</Link>, no account needed.</p>}
          </Card>
          <Card><h2 className="mb-3 text-lg font-semibold">About</h2><p className="whitespace-pre-wrap break-words text-mute">{s.description || "No description yet."}</p></Card>
        </div>
        <Card>
          <dl className="space-y-3">{info.map(([k, v]) => <div key={k} className="flex justify-between gap-4"><dt className="text-mute">{k}</dt><dd className="text-right font-medium">{v}</dd></div>)}</dl>
          {s.place_ids.length > 0 && <a className="mt-5 block text-link hover:underline" href={`https://www.roblox.com/games/${s.place_ids[0]}`} target="_blank" rel="noreferrer">Open the game on Roblox</a>}
        </Card>
      </div>
    </>
  );
}
