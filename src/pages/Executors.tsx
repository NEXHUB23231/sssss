import { Link } from "react-router-dom";
import { rpc } from "../lib/supabase";
import { useLoad } from "../lib/state";
import { ago } from "../lib/types";
import { EXECUTORS, ExecutorIcon } from "../components/Executor";
import { Card, useTitle } from "../components/ui";

export function Executors() {
  useTitle("Supported executors");
  const used = useLoad(() => rpc<Record<string, string>>("public_executors"));
  const at = (id: string) => used.data?.[id];
  // confirmed ones first, the most recently used on top
  const list = [...EXECUTORS].sort((a, b) => (at(b.id) ?? "").localeCompare(at(a.id) ?? ""));
  return (
    <>
      <h1 className="text-4xl font-semibold sm:text-5xl">Supported executors</h1>
      <p className="mt-3 max-w-2xl text-mute">The loader picks the PC or mobile script by itself. An executor is confirmed once a player has started one of our scripts in it.</p>
      <ul className="mt-9 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">{list.map((e) => { const seen = at(e.id); return (
        <li key={e.id} className="panel flex items-center gap-4 p-5">
          <ExecutorIcon name={e.name} size={56} />
          <div className="min-w-0"><h2 className="text-lg font-semibold leading-tight">{e.name} <span className="ml-1 text-sm font-normal text-mute">{e.platform}</span></h2>
            <p className={`mt-1.5 flex items-center gap-2 text-sm ${seen ? "text-ok" : "text-mute"}`}><span className={`size-2 shrink-0 rounded-full ${seen ? "bg-ok" : "bg-white/35"}`} />{seen ? `Confirmed, last used ${ago(seen)}` : used.data ? "Should work, not confirmed yet" : "Checking"}</p>
            {e.partial && <p className="mt-1 text-sm text-mute">Some script features may be missing.</p>}</div>
        </li>); })}</ul>
      <div className="mt-6 grid gap-4 md:grid-cols-2">
        <Card><h2 className="text-lg font-semibold">Yours is not here?</h2><p className="mt-1.5 text-mute">Try it. The loader needs only <code className="font-mono text-ink">loadstring</code> and <code className="font-mono text-ink">game:HttpGet</code>. If it does not start, <Link className="text-link hover:underline" to="/account/support">open a support ticket</Link> with the error.</p></Card>
        <Card><h2 className="text-lg font-semibold">Be careful with downloads</h2><p className="mt-1.5 text-mute">Fake executor websites spread malware, so we do not link to any. After a Roblox update an executor can also stop working until its makers update it.</p></Card>
      </div>
    </>
  );
}
