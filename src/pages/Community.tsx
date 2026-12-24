import { Link } from "react-router-dom";
import { ArrowUpRight, Megaphone, Rocket, Wrench } from "lucide-react";
import { run, supabase } from "../lib/supabase";
import { useApp, useLoad } from "../lib/state";
import { date, type Announcement, type Script } from "../lib/types";
import { Empty, Loaded, useTitle } from "../components/ui";

export function Community() {
  useTitle("Community");
  const { settings } = useApp();
  const feed = useLoad(async () => {
    const [posts, scripts] = await Promise.all([
      run<Announcement[]>(supabase.from("announcements").select().order("created_at", { ascending: false }).limit(20)),
      run<Script[]>(supabase.from("scripts").select().eq("status", "published").order("created_at", { ascending: false }).limit(10)),
    ]);
    return [
      ...posts.map((p) => ({ id: p.id, at: p.created_at, kind: p.kind as string, title: p.title, body: p.body, to: "" })),
      ...scripts.map((s) => ({ id: s.id, at: s.created_at, kind: "script", title: `New script: ${s.name}`, body: s.game_name, to: `/scripts/${s.slug}` })),
    ].sort((a, b) => b.at.localeCompare(a.at));
  });
  const links = [["Discord", "Get help, news and giveaways", settings?.discord_url], ["YouTube", "Showcases and guides", settings?.youtube_url]].filter(([, , url]) => url);
  const icon = { news: Megaphone, update: Wrench, script: Rocket } as Record<string, typeof Rocket>;
  return (
    <>
      <h1 className="text-4xl font-semibold sm:text-5xl">Community</h1>
      {links.length > 0 && <div className="mt-8 grid gap-4 sm:grid-cols-2">{links.map(([name, text, url]) => (
        <a key={name} href={url} target="_blank" rel="noreferrer" className="panel group flex items-center justify-between rounded-2xl p-6 transition hover:border-brand/50">
          <span><span className="block font-display text-2xl font-bold">{name}</span><span className="text-mute">{text}</span></span>
          <ArrowUpRight className="text-link transition-transform group-hover:-translate-y-1 group-hover:translate-x-1" />
        </a>))}</div>}
      <h2 className="mb-5 mt-12 text-2xl font-bold">Latest</h2>
      <Loaded load={feed}>{(items) => items.length === 0 ? <Empty title="Nothing posted yet" /> : (
        <ul className="panel divide-y divide-line rounded-2xl">{items.map((i) => {
          const Icon = icon[i.kind];
          return (
            <li key={i.id} className="flex gap-4 p-5">
              <Icon size={20} className="mt-1 shrink-0 text-link" />
              <div className="min-w-0 flex-1"><p className="font-semibold">{i.to ? <Link className="hover:underline" to={i.to}>{i.title}</Link> : i.title}</p>{i.body && <p className="mt-1 whitespace-pre-wrap break-words text-mute">{i.body}</p>}</div>
              <time className="shrink-0 text-sm text-mute">{date(i.at)}</time>
            </li>);
        })}</ul>)}
      </Loaded>
    </>
  );
}
