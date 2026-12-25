import { useState } from "react";
import { Link } from "react-router-dom";
import { Search } from "lucide-react";
import { rpc } from "../lib/supabase";
import { useLoad } from "../lib/state";
import { ago } from "../lib/types";
import { EXECUTORS, ExecutorIcon, type System } from "../components/Executor";
import { Card, Choices, Empty, PageHead, useTitle } from "../components/ui";

export function Executors() {
  useTitle("Supported executors");
  const used = useLoad(() => rpc<Record<string, string>>("public_executors"));
  const counts = useLoad(() => rpc<Record<string, number>>("public_executor_counts"));
  const total = Object.values(counts.data ?? {}).reduce((a, b) => a + b, 0);
  const top = Object.entries(counts.data ?? {}).sort((a, b) => b[1] - a[1]).slice(0, 4);
  const [find, setFind] = useState(""), [on, setOn] = useState<System | "all">("all");
  const text = find.trim().toLowerCase();
  const count = (s: System) => EXECUTORS.filter((e) => e.system === s).length;
  const at = (id: string) => used.data?.[id];
  // confirmed ones first, the most recently used on top
  const list = (system: System) => EXECUTORS.filter((e) => e.system === system && (on === "all" || on === system) && e.name.toLowerCase().includes(text)).sort((a, b) => (at(b.id) ?? "").localeCompare(at(a.id) ?? ""));
  return (
    <>
      <PageHead title="Supported executors">The loader picks the PC or mobile script by itself. An executor is confirmed once a player has started one of our scripts in it.</PageHead>
      {top.length > 0 && <section className="panel mb-10 p-5 sm:p-7"><h2 className="text-xl font-semibold">What our players use</h2>
        <ol className="mt-5 grid gap-x-10 gap-y-5 md:grid-cols-2">{top.map(([id, n]) => { const share = Math.round((n / total) * 100), name = EXECUTORS.find((e) => e.id === id)?.name ?? id; return (
          <li key={id} className="flex items-center gap-4"><ExecutorIcon name={name} size={44} /><span className="min-w-0 flex-1"><span className="flex justify-between gap-3 font-semibold"><span className="capitalize">{name}</span><span className="tabular-nums">{share}%</span></span>
            <span className="mt-2 block h-2 rounded-full bg-white/10"><span className="block h-full rounded-full bg-beam" style={{ width: `${Math.max(share, 2)}%` }} /></span></span></li>); })}</ol></section>}
      <div className="flex flex-wrap items-center justify-between gap-4">
        <Choices label="System" options={[["all", "All", EXECUTORS.length], ["Windows", "Windows", count("Windows")], ["Phone", "Phone", count("Phone")], ["Mac", "Mac", count("Mac")]]} value={on} onChange={setOn} />
        <div className="relative w-full sm:w-72"><Search size={18} className="pointer-events-none absolute left-4 top-1/2 -translate-y-1/2 text-mute" /><input type="search" aria-label="Search executors" placeholder="Search executors" className="field pl-11!" value={find} onChange={(e) => setFind(e.target.value)} /></div>
      </div>
      {!(["Windows", "Phone", "Mac"] as const).some((s) => list(s).length) && <div className="mt-8"><Empty title="Not on the list">It may still work. The loader needs only loadstring and game:HttpGet.</Empty></div>}
      {(["Windows", "Phone", "Mac"] as const).filter((s) => list(s).length).map((system) => (
        <section key={system} className="mt-10"><h2 className="mb-4 text-2xl font-semibold">{system}</h2>
          <ul className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">{list(system).map((e) => { const seen = at(e.id); return (
            <li key={e.id} className="panel flex items-center gap-4 p-5">
              <ExecutorIcon name={e.name} size={52} />
              <div className="min-w-0"><h3 className="text-lg font-semibold leading-tight">{e.name} {e.on && <span className="ml-1 whitespace-nowrap text-sm font-normal text-mute">{e.on}</span>}</h3>
                <p className={`mt-1.5 flex items-baseline gap-2 text-sm ${seen ? "text-ok" : "text-mute"}`}><span className={`size-2 shrink-0 rounded-full ${seen ? "bg-ok" : "bg-white/35"}`} /><span>{seen ? `Confirmed, used ${ago(seen)}` : used.data ? "Should work, not confirmed yet" : "Checking"}</span></p>
                {e.partial && <p className="mt-1 text-sm text-mute">Some script features may be missing.</p>}</div>
            </li>); })}</ul>
        </section>))}
      {on === "all" && !text && <section className="mt-10"><h2 className="mb-4 text-2xl font-semibold">Linux</h2>
        <Card><p className="font-semibold">Not supported</p><p className="mt-1.5 max-w-3xl text-mute">Roblox has no Linux version. Players use Sober, which runs the Android version of the game, and we do not know of any executor that works in it. Use a Windows PC, a Mac or an Android phone for scripts.</p></Card></section>}
      <div className="mt-10 grid gap-4 md:grid-cols-2">
        <Card><h2 className="text-lg font-semibold">Yours is not here?</h2><p className="mt-1.5 text-mute">Try it. The loader needs only <code className="font-mono text-ink">loadstring</code> and <code className="font-mono text-ink">game:HttpGet</code>. If it does not start, <Link className="text-link hover:underline" to="/account/support">open a support ticket</Link> with the error.</p></Card>
        <Card><h2 className="text-lg font-semibold">Be careful with downloads</h2><p className="mt-1.5 text-mute">Fake executor websites spread malware, so we do not link to any. After a Roblox update an executor can also stop working until its makers update it.</p></Card>
      </div>
    </>
  );
}
