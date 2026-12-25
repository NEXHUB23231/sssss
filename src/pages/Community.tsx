import { Link } from "react-router-dom";
import { ArrowUpRight, Megaphone, Wrench } from "lucide-react";
import { rpc, run, supabase } from "../lib/supabase";
import { useApp, useLoad } from "../lib/state";
import { ago, date, type Announcement, type Script } from "../lib/types";
import { Cover } from "../components/ScriptCard";
import type { PublicStats } from "./Home";
import { Empty, LinkButton, Loaded, PageHead, useTitle } from "../components/ui";

export function Community() {
  useTitle("Community");
  const { settings } = useApp();
  const stats = useLoad(() => rpc<PublicStats>("public_stats")).data;
  const facts: [string, number | undefined][] = [["players", stats?.players], ["countries", stats?.countries], ["script starts", stats?.loads], ["scripts", stats?.scripts]];
  const feed = useLoad(async () => {
    const [posts, scripts] = await Promise.all([
      run<Announcement[]>(supabase.from("announcements").select().order("created_at", { ascending: false }).limit(20)),
      run<Script[]>(supabase.from("scripts").select().eq("status", "published").order("created_at", { ascending: false }).limit(10)),
    ]);
    return [
      ...posts.map((p) => ({ id: p.id, at: p.created_at, kind: p.kind as string, title: p.title, body: p.body, script: undefined as Script | undefined })),
      ...scripts.map((s) => ({ id: s.id, at: s.created_at, kind: "script", title: s.name, body: "New script", script: s as Script | undefined })),
    ].sort((a, b) => b.at.localeCompare(a.at));
  });
  const links = [["Discord", "Get help, news and giveaways", settings?.discord_url], ["YouTube", "Showcases and guides", settings?.youtube_url]].filter(([, , url]) => url);
  const icon = { news: Megaphone, update: Wrench, } as Record<string, typeof Wrench>;
  return (
    <>
      <PageHead title="Community" action={<LinkButton to="/account/support" kind="ghost">Ask for help</LinkButton>}>News, updates and every new script in one place.</PageHead>
      <dl className="panel mb-5 grid grid-cols-2 gap-px overflow-hidden sm:grid-cols-4">{facts.map(([label, n]) => <div key={label} className="flex flex-col-reverse p-5 sm:p-6"><dt className="text-mute">{label}</dt><dd className="text-3xl font-semibold tabular-nums sm:text-4xl">{n === undefined ? "–" : n.toLocaleString("en-US")}</dd></div>)}</dl>
      {links.length > 0 && <div className="grid gap-4 sm:grid-cols-2">{links.map(([name, text, url]) => (
        <a key={name} href={url} target="_blank" rel="noreferrer" className="panel group flex items-center justify-between rounded-2xl p-6 transition hover:border-brand/50">
          <span><span className="block font-display text-2xl font-bold">{name}</span><span className="text-mute">{text}</span></span>
          <ArrowUpRight className="text-link transition-transform group-hover:-translate-y-1 group-hover:translate-x-1" />
        </a>))}</div>}
      <h2 className="mb-5 mt-12 text-2xl font-bold">Latest</h2>
      <Loaded load={feed}>{(items) => items.length === 0 ? <Empty title="Nothing posted yet" /> : (
        <ul className="grid gap-4 md:grid-cols-2">{items.map((i) => {
          const Icon = icon[i.kind];
          return (
            <li key={i.id} className={`panel group relative flex gap-4 p-4 ${i.script ? "items-center transition hover:border-brand/70" : "p-5! md:col-span-2"}`}>
              {i.script ? <span className="w-32 shrink-0 sm:w-40"><Cover script={i.script} className="rounded-xl" /></span> : <span className="grid size-11 shrink-0 place-items-center rounded-full bg-brand text-onbrand"><Icon size={20} aria-hidden="true" /></span>}
              <div className="min-w-0 flex-1">
                {i.script && <p className="text-sm text-link">{i.body}</p>}
                <h3 className="break-words text-lg font-semibold leading-snug">{i.script ? <Link className="after:absolute after:inset-0" to={`/scripts/${i.script.slug}`}>{i.title}</Link> : i.title}</h3>
                {!i.script && i.body && <p className="mt-1 whitespace-pre-wrap break-words text-mute">{i.body}</p>}
                <time dateTime={i.at} title={date(i.at)} className="mt-1 block text-sm text-mute">{ago(i.at)}</time></div>
            </li>);
        })}</ul>)}
      </Loaded>
    </>
  );
}
