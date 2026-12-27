import { SERVICE, ServiceIcon, type Offer, type Service } from "../../components/Service";
import { useEffect, useRef, useState, type FormEvent, type ReactNode } from "react";
import { Link, NavLink, Navigate, useParams, useSearchParams } from "react-router-dom";
import { ChevronRight, CircleCheck, ExternalLink, Globe2, KeyRound, LifeBuoy, Megaphone, Play, Plus, type LucideIcon } from "lucide-react";
import { adminPath, adminTabs } from "../../lib/adminTabs";
import { GamePicture, type GameRequest } from "../Requests";
import { loaderCode, rpc, run, supabase } from "../../lib/supabase";
import { useAction, useApp, useLoad } from "../../lib/state";
import { ExecutorIcon, ExecutorName, EXECUTORS } from "../../components/Executor";
import { WorldMap } from "../../components/WorldMap";
import { ROLE_LABEL, TICKET_LABEL, ago, date, dateTime, keyState, slugify, until, CATEGORY_LABEL, STATE_LABEL, isPremiere, type State, type AccessKey, type Announcement, type Look, type Plan, type Role, type Script, type Settings, type Ticket } from "../../lib/types";
import { Avatar, Badge, Button, Card, Choices, CopyButton, Count, Empty, Field, Loaded, Modal, Toggle, buttonClass, useTitle } from "../../components/ui";
import { useCovers } from "../../lib/covers";
import { PremiumTag } from "../../components/ScriptCard";
import { RobloxAvatar, isPremiumKey, useAvatars } from "../../components/Roblox";
import { Thread } from "../../components/Thread";

const VIEWS: Record<string, () => ReactNode> = { stats: Overview, activity: Activity, tickets: Tickets, keys: Keys, shop: ShopTab, users: Users, requests: Requests, scripts: Scripts, game: GamePanel, announcements: Announcements, checkpoints: Checkpoints, settings: SiteSettings };
const must = (error: { message: string } | null) => { if (error) throw new Error(error.message); };

export default function Admin() {
  const { tab = "stats" } = useParams();
  const { profile } = useApp();
  const groups = adminTabs(profile!.role === "admin");
  const current = groups.flatMap((g) => g.tabs).find((t) => t.id === tab);
  useTitle(current ? `${current.label}, admin` : "Admin");
  if (!current) return <Navigate to="/admin" replace />;
  const View = VIEWS[current.id];
  return (
    <div className="grid grid-cols-[minmax(0,1fr)] items-start gap-6 lg:grid-cols-[14rem_minmax(0,1fr)] lg:gap-8">
      <nav aria-label="Admin" className="panel p-3 max-lg:grid max-lg:grid-cols-3 max-lg:gap-1 sm:max-lg:grid-cols-5 lg:sticky lg:top-24">
        {groups.map((g) => (
          <div key={g.name} className="max-lg:contents lg:not-first:mt-5">
            <p className="mb-1.5 px-3 text-sm text-faint max-lg:hidden">{g.name}</p>
            {g.tabs.map(({ id, label, icon: Icon }) => (
              <NavLink key={id} to={adminPath(id)} end className={({ isActive }) => `flex items-center gap-2.5 rounded-xl px-3 py-2.5 font-medium transition-colors max-lg:flex-col max-lg:gap-1 max-lg:px-1 max-lg:text-center max-lg:text-xs ${isActive ? "bg-brand text-onbrand" : "text-mute hover:bg-white/[0.06] hover:text-ink"}`}>
                <Icon size={18} aria-hidden="true" className="shrink-0" />{label}</NavLink>))}
          </div>))}
      </nav>
      <div key={current.id} className="page-in min-w-0">
        <header className="mb-6"><h1 className="text-3xl font-semibold sm:text-4xl">{current.label}</h1><p className="mt-1.5 text-mute">{current.about}</p></header>
        <View />
      </div>
    </div>
  );
}

/** Fresh numbers every 20 seconds while the tab is open. */
function useEvery20s(...reload: (() => Promise<void>)[]) {
  const latest = useRef(reload);
  useEffect(() => { latest.current = reload; });
  useEffect(() => { const t = setInterval(() => { if (!document.hidden) latest.current.forEach((f) => void f()); }, 20_000); return () => clearInterval(t); }, []);
}

// ------------------------------------------------------------------ overview
type Stats = { users: number; users_week: number; active_keys: number; expired_keys: number; loads: number; pending: number; tickets: number; keys_by_day: { day: string; n: number; renewed: number }[] };
function Tile({ icon: Icon, value, label, more }: { icon: LucideIcon; value: number; label: string; more: string }) {
  return (
    <div className="panel p-5">
      <span className="grid size-10 place-items-center rounded-xl bg-brand text-onbrand"><Icon size={20} aria-hidden="true" /></span>
      <p className="mt-4 text-3xl font-semibold leading-none tabular-nums"><Count n={value} /></p>
      <p className="mt-2 font-medium">{label}</p><p className="text-sm text-mute">{more}</p>
    </div>
  );
}
/** Things only the owner can fix, each with the place to fix it. */
function Attention({ stats, scripts }: { stats: Stats; scripts: Script[] }) {
  const { settings } = useApp();
  const links = useLoad(() => run<{ enabled: boolean }[]>(supabase.from("checkpoints").select("enabled")));
  const wanted = useLoad(() => rpc<GameRequest[]>("admin_requests")).data?.filter((r) => r.status === "waiting").length ?? 0;
  const names = (s: State) => scripts.filter((x) => x.state === s && !isPremiere(x)).map((x) => x.name).join(", ");
  const list = ([
    [settings?.maintenance, "Maintenance mode is on, so no loader works", "/admin/settings"],
    [links.data && !links.data.some((c) => c.enabled), "No checkpoint is on, so nobody can get a key", "/admin/checkpoints"],
    [stats.tickets > 0, `${stats.tickets} open ${stats.tickets === 1 ? "ticket" : "tickets"} to answer`, "/admin/tickets"],
    [wanted > 0, `${wanted} suggested ${wanted === 1 ? "game" : "games"} to check`, "/admin/requests"],
    [names("offline"), `Offline: ${names("offline")}`, "/admin/scripts"],
    [names("updating"), `Marked as updating: ${names("updating")}`, "/admin/scripts"],
    [settings && !settings.discord_url, "Add your Discord link, players do not see it yet", "/admin/settings"],
  ] as [unknown, string, string][]).filter(([on]) => on);
  return (
    <Card><h2 className="text-lg font-semibold">Needs your attention</h2>
      {list.length === 0 ? <p className="mt-3 flex items-center gap-2 text-ok"><CircleCheck size={18} aria-hidden="true" />Everything is fine</p>
        : <ul className="mt-2 divide-y divide-line">{list.map(([, text, to]) => <li key={text}><Link to={to} className="flex min-h-12 items-center justify-between gap-4 py-2.5 hover:text-link"><span className="flex min-w-0 items-center gap-3"><span aria-hidden="true" className="size-2 shrink-0 rounded-full bg-warn" />{text}</span><ChevronRight size={18} aria-hidden="true" className="shrink-0 text-mute" /></Link></li>)}</ul>}
    </Card>
  );
}
function ExecutorShare() {
  const { data } = useLoad(() => rpc<Record<string, number>>("public_executor_counts"));
  const list = Object.entries(data ?? {}).sort((a, b) => b[1] - a[1]), max = list[0]?.[1] ?? 1;
  return (
    <Card><h2 className="mb-5 text-lg font-semibold">Executors players use</h2>
      {list.length === 0 ? <p className="text-mute">Nobody has started a script yet.</p> : <ol className="space-y-3.5">{list.slice(0, 6).map(([id, n]) => { const name = EXECUTORS.find((e) => e.id === id)?.name ?? id; return (
        <li key={id} className="flex items-center gap-3"><ExecutorIcon name={name} size={32} /><span className="min-w-0 flex-1"><span className="flex justify-between gap-3 text-sm"><span className="font-medium capitalize">{name}</span><span className="tabular-nums text-mute">{n} {n === 1 ? "device" : "devices"}</span></span><span className="mt-1.5 block h-1.5 rounded bg-white/[0.07]"><span className="block h-full rounded bg-beam" style={{ width: `${(n / max) * 100}%` }} /></span></span></li>); })}</ol>}
    </Card>
  );
}
function Overview() {
  const { profile } = useApp();
  const load = useLoad(() => rpc<Stats>("admin_stats"));
  const scripts = useLoad(() => run<Script[]>(supabase.from("scripts").select().eq("status", "published").order("loads", { ascending: false }).order("name").limit(1000)));
  const covers = useCovers();
  const countries = useLoad(() => rpc<{ country: string; n: number }[]>("admin_countries"));
  const uses = useLoad(() => loadUses(6));
  useEvery20s(load.reload, scripts.reload, countries.reload, uses.reload);
  const list = scripts.data, top = Math.max(1, ...(list ?? []).map((t) => t.loads));
  const places = countries.data ?? [], players = places.reduce((n, c) => n + c.n, 0);
  return <Loaded load={load}>{(s) => {
    const max = Math.max(1, ...s.keys_by_day.map((d) => d.n)), today = s.keys_by_day.at(-1)?.n ?? 0;
    return (
      <div className="space-y-5">
        {profile!.role === "admin" && <div className="flex flex-wrap gap-2"><Link to="/admin/scripts?new=1" className={buttonClass("ghost", true)}><Plus size={16} aria-hidden="true" />Add script</Link><Link to="/admin/announcements" className={buttonClass("ghost", true)}><Megaphone size={16} aria-hidden="true" />Announce something</Link><Link to="/admin/keys" className={buttonClass("ghost", true)}><KeyRound size={16} aria-hidden="true" />Generate a key</Link></div>}
        <div className="grid grid-cols-2 gap-4 xl:grid-cols-4">
          <Tile icon={KeyRound} value={today} label="Keys today" more={`${s.active_keys} active, ${s.expired_keys} waiting for renewal`} />
          <Tile icon={Globe2} value={players} label="Players" more={`From ${places.length} ${places.length === 1 ? "country" : "countries"}`} />
          <Tile icon={Play} value={s.loads} label="Script loads" more={`${list?.length ?? 0} scripts online`} />
          <Tile icon={LifeBuoy} value={s.tickets} label="Open tickets" more={`${s.users} ${s.users === 1 ? "member" : "members"}, ${s.users_week} new this week`} />
        </div>
        {profile!.role === "admin" && <Attention stats={s} scripts={list ?? []} />}
        <Card><h2 className="mb-1 text-lg font-semibold">Players by country</h2>{countries.data ? <WorldMap rows={countries.data} /> : <p className="text-mute">{countries.error || "Loading"}</p>}</Card>
        <div className="grid grid-cols-[minmax(0,1fr)] items-start gap-5 xl:grid-cols-[repeat(2,minmax(0,1fr))]">
          <div className="space-y-5">
            <Card><h2 className="mb-5 text-lg font-semibold">New and renewed keys, last 14 days</h2>
              <ol className="flex h-44 items-end gap-1.5">{s.keys_by_day.map((d) => (
                <li key={d.day} title={`${date(d.day)}: ${d.n - d.renewed} new, ${d.renewed} renewed`} className="flex h-full flex-1 flex-col items-center justify-end gap-1"><span className="text-xs text-mute">{d.n || ""}</span><span className={`w-full rounded-md ${d.n ? "bg-brand" : "bg-white/10"}`} style={{ height: `${(d.n / max) * 78}%`, minHeight: 4, transformOrigin: "bottom", animation: "stand 0.7s cubic-bezier(0.2, 0.8, 0.2, 1) backwards" }} /><span className="text-xs text-mute">{Number(d.day.slice(8))}</span></li>))}</ol></Card>
            {profile!.role === "admin" && <Card><div className="mb-4 flex items-center justify-between gap-3"><h2 className="text-lg font-semibold">Latest activity</h2><NavLink to="/admin/activity" className="text-link">See all</NavLink></div>
              {!uses.data ? <p className="text-mute">{uses.error || "Loading"}</p> : uses.data.length === 0 ? <p className="text-mute">Nobody has started a script yet.</p> : <UseRows rows={uses.data} small />}</Card>}
          </div>
          <div className="space-y-5"><Card><h2 className="mb-5 text-lg font-semibold">Most loaded scripts</h2>
            {!list ? <p className="text-mute">{scripts.error || "Loading"}</p> : <ol className="space-y-4">{list.map((t, i) => (
              <li key={t.id} className="flex items-center gap-3">
                <span className="w-6 shrink-0 text-center font-semibold tabular-nums text-mute">{i + 1}</span><Picture src={covers[t.slug]} />
                <span className="min-w-0 flex-1"><span className="flex justify-between gap-3"><span className="font-medium leading-snug">{t.name}</span><span className="shrink-0 tabular-nums">{t.loads.toLocaleString("en-US")} <span className="text-mute max-sm:hidden">{t.loads === 1 ? "load" : "loads"}</span></span></span>
                  <span className="mt-1.5 block h-1.5 rounded bg-white/[0.07]"><span className="block h-full rounded bg-beam" style={{ width: `${(t.loads / top) * 100}%` }} /></span>
                  <span className="mt-1 block text-xs text-mute">{t.last_used_at ? `Last used ${ago(t.last_used_at)}` : "Not used since tracking started"}</span></span>
              </li>))}</ol>}</Card>
          <ExecutorShare /></div>
        </div>
      </div>);
  }}</Loaded>;
}

// ------------------------------------------------------------------ tickets
function Tickets() {
  const [show, setShow] = useState<"todo" | "answered" | "closed">("todo");
  const [open, setOpen] = useState<Ticket>();
  const load = useLoad(() => run<Ticket[]>(supabase.from("tickets").select().order("updated_at", { ascending: false }).limit(200)));
  useEvery20s(load.reload);
  const group = (t: Ticket) => (t.status === "open" ? "todo" : t.status), n = (g: string) => (load.data ?? []).filter((t) => group(t) === g).length;
  return <div className="space-y-4">
    <Choices label="Show" options={[["todo", "To answer", n("todo")], ["answered", "Answered", n("answered")], ["closed", "Closed", n("closed")]]} value={show} onChange={setShow} />
    <Loaded load={load}>{(all) => { const list = all.filter((t) => group(t) === show); return list.length === 0 ? <Empty title={show === "todo" ? "Nothing to answer" : "No tickets here"}>{show === "todo" && "New questions from members show up here."}</Empty> : <ul className="panel divide-y divide-line rounded-2xl">{list.map((t) => <li key={t.id}><button onClick={() => setOpen(t)} className="flex w-full items-center justify-between gap-4 p-5 text-left hover:bg-white/[0.03]"><span className="min-w-0"><span className="block break-words font-medium">{t.subject}</span><span className="text-sm text-mute">{TICKET_LABEL[t.category]}, {ago(t.updated_at)}</span></span><Badge tone={t.status}>{t.status}</Badge></button></li>)}</ul>; }}</Loaded>
    {open && <Thread ticket={open} onClose={() => { setOpen(undefined); void load.reload(); }} />}
  </div>;
}

// ------------------------------------------------------------------ scripts
type Source = { pc_code: string | null; pc_url: string | null; mobile_code: string | null; mobile_url: string | null };
type Draft = { id: string; name: string; slug: string; description: string; category: string; game_name: string; place_ids: string; universe_id: string; version: string; needs_key: boolean; premium: boolean; status: string; state: State; release_at: string; changes: string; pc_code: string; pc_url: string; mobile_code: string; mobile_url: string };
const NEW: Draft = { id: "", name: "", slug: "", description: "", category: "game", game_name: "", place_ids: "", universe_id: "", version: "1.0", needs_key: true, premium: false, status: "published", state: "working", release_at: "", changes: "", pc_code: "", pc_url: "", mobile_code: "", mobile_url: "" };

/** A moment as the browser's date field wants it, in the admin's own time. */
const local = (iso: string | null) => iso ? new Date(Date.parse(iso) - new Date(iso).getTimezoneOffset() * 6e4).toISOString().slice(0, 16) : "";
const Picture = ({ src }: { src?: string }) => <span className="h-12 w-[5.4rem] shrink-0 overflow-hidden rounded-lg bg-white/[0.07]">{src && <img src={src} alt="" referrerPolicy="no-referrer" className="size-full object-cover" />}</span>;
function Scripts() {
  const covers = useCovers();
  const setState = (s: Script, state: State) => act(async () => { await rpc("admin_script_state", { p_id: s.id, p_state: state, p_release_at: s.release_at }); await load.reload(); }, `${s.name}: ${STATE_LABEL[state]}`);
  const setPremium = (s: Script) => act(async () => { await rpc("admin_script_premium", { p_id: s.id, p_on: !s.premium }); await load.reload(); }, `${s.name}: ${s.premium ? "Free" : "Premium"}`);
  const load = useLoad(() => run<Script[]>(supabase.from("scripts").select().order("updated_at", { ascending: false }).limit(1000)));
  const [params, setParams] = useSearchParams();
  const [draft, setDraft] = useState<Draft | undefined>(() => (params.has("new") ? NEW : undefined));
  useEffect(() => { if (params.has("new")) setParams({}, { replace: true }); }, [params, setParams]);
  const [find, setFind] = useState(""), [show, setShow] = useState<State | "all" | "premiere" | "draft">("all");
  const kind = (s: Script) => (s.status === "draft" ? "draft" : isPremiere(s) ? "premiere" : s.state), count = (k: string) => (load.data ?? []).filter((s) => kind(s) === k).length;
  const { act, busy } = useAction();
  const edit = (s: Script) => act(async () => {
    const src = await run<Source | null>(supabase.from("script_sources").select().eq("script_id", s.id).maybeSingle());
    setDraft({ ...NEW, ...s, place_ids: s.place_ids.join(", "), universe_id: s.universe_id ?? "", release_at: local(s.release_at), pc_code: src?.pc_code ?? "", pc_url: src?.pc_url ?? "", mobile_code: src?.mobile_code ?? "", mobile_url: src?.mobile_url ?? "" });
  });
  const remove = (s: Script) => confirm(`Delete "${s.name}"? This cannot be undone.`) && act(async () => { must((await supabase.from("scripts").delete().eq("id", s.id)).error); await load.reload(); }, "Script deleted");
  return <>
    <div className="mb-4 flex gap-3 max-sm:flex-col"><input type="search" aria-label="Search scripts" placeholder="Search by name or game" className="field" value={find} onChange={(e) => setFind(e.target.value)} /><Button onClick={() => setDraft(NEW)}><Plus size={16} />Add script</Button></div>
    <div className="mb-4"><Choices label="Show" options={([["all", "All", load.data?.length ?? 0], ["working", "Working", count("working")], ["updating", "Updating", count("updating")], ["offline", "Offline", count("offline")], ["premiere", "Premieres", count("premiere")], ["draft", "Drafts", count("draft")]] as [typeof show, string, number][]).filter(([k, , n]) => k === "all" || n > 0 || k === show)} value={show} onChange={setShow} /></div>
    <Loaded load={load}>{(every) => { const list = every.filter((s) => (show === "all" || kind(s) === show) && `${s.name} ${s.game_name}`.toLowerCase().includes(find.trim().toLowerCase())); return list.length === 0 ? <Empty title={every.length ? "Nothing found" : "No scripts yet"} /> : <ul className="panel divide-y divide-line rounded-2xl">{list.map((s) => (
      <li key={s.id} className="flex flex-wrap items-center justify-between gap-3 p-4 sm:p-5"><span className="flex min-w-0 items-center gap-4"><Picture src={covers[s.slug]} /><span className="min-w-0"><span className="font-medium">{s.name}</span> <span className="text-mute">v{s.version}</span> {s.premium && <PremiumTag />} {s.status === "draft" && <Badge tone="draft">Draft</Badge>}{isPremiere(s) && <Badge tone="premiere">Premiere {dateTime(s.release_at!)}</Badge>}<span className="block text-sm text-mute">{s.game_name || CATEGORY_LABEL[s.category]}, {s.loads} {s.loads === 1 ? "load" : "loads"}, {s.last_used_at ? `last used ${ago(s.last_used_at)}` : "not used yet"}</span></span></span>
        <span className="flex flex-wrap items-center gap-2"><select aria-label={`Status of ${s.name}`} className="field w-36! py-2!" disabled={busy} value={s.state} onChange={(e) => setState(s, e.target.value as State)}>{Object.entries(STATE_LABEL).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select><Button kind="ghost" small busy={busy} onClick={() => setPremium(s)}>{s.premium ? "Make free" : "Make Premium"}</Button><Button kind="ghost" small busy={busy} onClick={() => edit(s)}>Edit</Button><Button kind="danger" small busy={busy} onClick={() => remove(s)}>Delete</Button></span></li>))}</ul>; }}</Loaded>
    {draft && <Modal wide title={draft.id ? "Edit script" : "Add script"} onClose={() => setDraft(undefined)}><ScriptForm start={draft} onSaved={() => { setDraft(undefined); void load.reload(); }} /></Modal>}
  </>;
}

function ScriptForm({ start, onSaved }: { start: Draft; onSaved: () => void }) {
  const { act, busy } = useAction();
  const [f, setF] = useState(start);
  const set = (k: keyof Draft) => (e: { target: { value: string } }) => setF((x) => ({ ...x, [k]: e.target.value }));
  const save = async (e: FormEvent) => {
    e.preventDefault();
    if (await act(async () => {
      const id = await rpc<string>("admin_save_script", { p: { ...f, place_ids: f.place_ids.split(/[\s,]+/).filter(Boolean) } });
      await rpc("admin_script_state", { p_id: id, p_state: f.state, p_release_at: f.release_at ? new Date(f.release_at).toISOString() : null });
      await rpc("admin_script_changes", { p_id: id, p_changes: f.changes });
      await rpc("admin_script_premium", { p_id: id, p_on: f.premium });
    }, "Script saved")) onSaved();
  };
  const text = (label: string, k: keyof Draft, extra: object = {}, hint?: string) => <Field label={label} hint={hint}>{(id) => <input id={id} className="field" value={f[k] as string} onChange={set(k)} {...extra} />}</Field>;
  const code = (label: string, k: "pc_code" | "mobile_code") => <div className="sm:col-span-2"><Field label={label}>{(id) => <textarea id={id} rows={5} spellCheck={false} className="field font-mono text-sm" value={f[k]} onChange={set(k)} />}</Field></div>;
  return (
    <form onSubmit={save} className="grid gap-4 sm:grid-cols-2">
      <Field label="Name">{(id) => <input id={id} required minLength={2} maxLength={60} className="field" value={f.name} onChange={(e) => setF((x) => ({ ...x, name: e.target.value, slug: x.id ? x.slug : slugify(e.target.value) }))} />}</Field>
      {text("Script ID", "slug", { required: true, pattern: "[a-z0-9][a-z0-9\\-]{1,48}" })}
      {text("Version", "version", { required: true, maxLength: 20 })}
      <Field label="Category">{(id) => <select id={id} className="field" value={f.category} onChange={set("category")}>{Object.entries(CATEGORY_LABEL).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select>}</Field>
      {text("Game name", "game_name", { maxLength: 80 })}
      {text("Place IDs", "place_ids", {}, "Separate several with commas")}
      {text("GameId (universe)", "universe_id", { pattern: "[0-9]*" }, "Optional backup when a game has many places")}
      <Field label="Script status" hint="Offline stops the loader from starting it">{(id) => <select id={id} className="field" value={f.state} onChange={set("state")}>{Object.entries(STATE_LABEL).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select>}</Field>
      {text("Premiere", "release_at", { type: "datetime-local" }, "Your time. Until then people see a countdown. Leave empty to release now")}
      <Field label="Visibility">{(id) => <select id={id} className="field" value={f.status} onChange={set("status")}><option value="published">Published</option><option value="draft">Draft, hidden</option></select>}</Field>
      <div className="sm:col-span-2"><Field label="Description">{(id) => <textarea id={id} rows={3} maxLength={4000} className="field" value={f.description} onChange={set("description")} />}</Field></div>
      <div className="sm:col-span-2"><Field label="What's new" hint="One change per line, for example: Fixed: auto roll. Raise the version above and players get an update window in the game">{(id) => <textarea id={id} rows={3} maxLength={2000} className="field" value={f.changes} onChange={set("changes")} />}</Field></div>
      <div className="space-y-5 sm:col-span-2"><Toggle label="Premium script" hint="Only a Premium key starts it. It stands first on the Scripts page, and joins the most played list from 100 loads" on={f.premium} onChange={(premium) => setF({ ...f, premium })} /><Toggle label="Requires a key" on={f.needs_key} onChange={(needs_key) => setF({ ...f, needs_key })} /></div>
      <p className="rounded-xl bg-brand/10 p-4 text-sm sm:col-span-2">Pasted code is handed out only with a valid key. A link to a public repo can be opened by anyone who finds it. If both are filled in, the code is used.</p>
      {code("PC code", "pc_code")}
      <div className="sm:col-span-2">{text("PC link", "pc_url", { type: "url" })}</div>
      {code("Mobile code (optional)", "mobile_code")}
      <div className="sm:col-span-2">{text("Mobile link (optional)", "mobile_url", { type: "url" }, "Without a mobile version, phones get the PC one")}</div>
      <Button type="submit" busy={busy} className="sm:col-span-2">Save script</Button>
    </form>
  );
}

// ------------------------------------------------------------------ users
type UserRow = { id: string; username: string; email: string; role: Role; points: number; banned: boolean; created_at: string; last_sign_in: string | null };
function Users() {
  const { profile } = useApp();
  const [search, setSearch] = useState("");
  const load = useLoad(() => rpc<UserRow[]>("admin_users", { p_search: search }), [search]);
  const { act, busy } = useAction();
  const [rank, setRank] = useState<Role | "all" | "banned">("all");
  const inRank = (u: UserRow, r: typeof rank) => r === "all" || (r === "banned" ? u.banned : u.role === r);
  const update = (u: UserRow, role: Role, banned: boolean) => act(async () => { await rpc("admin_update_user", { p_id: u.id, p_role: role, p_banned: banned }); await load.reload(); }, `${u.username} updated`);
  return <>
    <input type="search" aria-label="Search users" placeholder="Search by username or email" className="field mb-4" value={search} onChange={(e) => setSearch(e.target.value)} />
    <div className="mb-4"><Choices label="Rank" options={([["all", "Everyone"], ...Object.entries(ROLE_LABEL), ["banned", "Suspended"]] as [typeof rank, string][]).map(([k, v]) => [k, v, (load.data ?? []).filter((u) => inRank(u, k)).length] as [typeof rank, string, number]).filter(([k, , n]) => k === "all" || n > 0 || k === rank)} value={rank} onChange={setRank} /></div>
    <Loaded load={load}>{(all) => { const list = all.filter((u) => inRank(u, rank)); return list.length === 0 ? <Empty title="No users found" /> : <ul className="panel divide-y divide-line rounded-2xl">{list.map((u) => {
      const self = u.id === profile!.id;
      return <li key={u.id} className="flex flex-wrap items-center gap-3 p-4 sm:p-5">
        <Avatar name={u.username} size={44} /><span className="mr-auto min-w-0"><span className="font-medium">{u.username}</span> {u.banned && <Badge tone="suspended">Suspended</Badge>}<span className="block break-all text-sm text-mute">{u.email}</span><span className="block text-sm text-faint">Joined {date(u.created_at)}, {u.last_sign_in ? `last here ${ago(u.last_sign_in)}` : "never signed in"}, {u.points} points</span></span>
        {self ? <Badge tone={u.role}>{ROLE_LABEL[u.role]} (you)</Badge> : <>
          <select aria-label={`Rank of ${u.username}`} className="field w-36! py-2!" disabled={busy} value={u.role} onChange={(e) => update(u, e.target.value as Role, u.banned)}>{Object.entries(ROLE_LABEL).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select>
          <Button kind={u.banned ? "ghost" : "danger"} small busy={busy} onClick={() => update(u, u.role, !u.banned)}>{u.banned ? "Restore" : "Suspend"}</Button></>}
      </li>;
    })}</ul>; }}</Loaded>
  </>;
}

// ------------------------------------------------------------------ game votes
const REQUEST: Record<GameRequest["status"], string> = { waiting: "To check", open: "Voting now", planned: "In the works", done: "Added", rejected: "Rejected" };
function Requests() {
  const load = useLoad(() => rpc<GameRequest[]>("admin_requests"));
  const { act, busy } = useAction();
  const [show, setShow] = useState<GameRequest["status"]>("waiting");
  const set = (r: GameRequest, status: GameRequest["status"], name = r.name) => act(async () => { await rpc("admin_request_set", { p_id: r.id, p_name: name, p_status: status }); await load.reload(); }, `${name}: ${REQUEST[status]}`);
  return <div className="space-y-4">
    <Choices label="Show" options={(Object.keys(REQUEST) as GameRequest["status"][]).map((k) => [k, REQUEST[k], (load.data ?? []).filter((r) => r.status === k).length] as [GameRequest["status"], string, number])} value={show} onChange={setShow} />
    <Loaded load={load}>{(all) => { const list = all.filter((r) => r.status === show); return list.length === 0 ? <Empty title="Nothing here">{show === "waiting" && "New suggestions from players show up here."}</Empty> : <ul className="panel divide-y divide-line">{list.map((r) => (
      <li key={r.id} className="flex flex-wrap items-center gap-4 p-4 sm:p-5"><GamePicture r={r} className="w-28 shrink-0 rounded-lg" />
        <span className="mr-auto min-w-0"><span className="block break-words font-medium">{r.name}</span><span className="text-sm text-mute">{r.votes} {r.votes === 1 ? "vote" : "votes"}, sent {ago(r.created_at)}</span>
          <a href={`https://www.roblox.com/games/${r.place_id}`} target="_blank" rel="noreferrer" className="flex items-center gap-1.5 text-sm text-link"><ExternalLink size={13} aria-hidden="true" />Open the game</a></span>
        <span className="flex flex-wrap gap-2">
          <Button kind="ghost" small busy={busy} onClick={() => { const name = prompt("Name of the game", r.name)?.trim(); if (name) void set(r, r.status, name); }}>Rename</Button>
          {r.status === "waiting" ? <><Button small busy={busy} onClick={() => set(r, "open")}>Accept</Button><Button kind="danger" small busy={busy} onClick={() => set(r, "rejected")}>Reject</Button></>
            : <select aria-label={`Status of ${r.name}`} className="field w-40! py-2!" disabled={busy} value={r.status} onChange={(e) => set(r, e.target.value as GameRequest["status"])}>{(Object.keys(REQUEST) as GameRequest["status"][]).filter((k) => k !== "waiting").map((k) => <option key={k} value={k}>{REQUEST[k]}</option>)}</select>}</span>
      </li>))}</ul>; }}</Loaded>
  </div>;
}

// ------------------------------------------------------------------ keys
type Device = { device: string; roblox_id: string | null; roblox_name: string | null; executor: string | null; last_seen: string | null };
type KeyRow = AccessKey & { owner: { username: string } | null; key_devices: Device[]; key_scripts: { device: string; loads: number; last_used: string; script: { name: string; slug: string; game_name: string } }[] };
const METHOD = { rank: "Rank, no checkpoints", admin: "Made by admin", free: "Free, before checkpoints", robux: "Bought with Robux", trial: "Premium trial" };

function Player({ k, d, avatars }: { k: KeyRow; d?: Device; avatars: Record<string, string> }) {
  const id = d?.roblox_id ?? k.roblox_id, name = d?.roblox_id ? d.roblox_name : k.roblox_name;
  return (
    <div className="flex items-center gap-3">
      <RobloxAvatar src={avatars[id ?? ""]} name={name} premium={k.premium} />
      <span className="min-w-0">
        {id ? <a href={`https://www.roblox.com/users/${id}/profile`} target="_blank" rel="noreferrer" className="block truncate font-medium hover:underline">{name ?? id}</a> : <span className="block font-medium text-mute">Player not known yet</span>}
        <ExecutorName name={d?.executor} empty={d?.last_seen ? "Unknown executor" : "Not used in a game yet"} />
        {d && <span className="block text-xs text-faint">HWID {d.device.slice(0, 8)}{d.last_seen && `, last used ${ago(d.last_seen)}`}</span>}
        {d?.roblox_id && k.roblox_id && d.roblox_id !== k.roblox_id && <span className="block text-xs text-warn">Key was made for {k.roblox_name}</span>}
      </span>
    </div>
  );
}

/** The scripts a key was used for, newest first. */
function Used({ list, covers }: { list: KeyRow["key_scripts"]; covers: Record<string, string> }) {
  const rows = [...list].sort((a, b) => b.last_used.localeCompare(a.last_used));
  return (
    <ul aria-label="Scripts used" className="flex flex-wrap gap-x-6 gap-y-3 border-t border-line pt-4 lg:order-last lg:col-span-3">{rows.map((x) => (
      <li key={x.device + x.script.slug} className="flex items-center gap-3">
        <span className="h-10 w-[4.5rem] shrink-0 overflow-hidden rounded-lg bg-white/[0.07]">{covers[x.script.slug] && <img src={covers[x.script.slug]} alt="" referrerPolicy="no-referrer" className="size-full object-cover" />}</span>
        <span><span className="block text-sm font-medium">{x.script.name}</span><span className="block text-xs text-mute">Started {x.loads === 1 ? "once" : `${x.loads} times`}, {x.loads === 1 ? "" : "last "}{ago(x.last_used)}</span></span>
      </li>))}
    </ul>
  );
}

function Keys() {
  const load = useLoad(() => run<KeyRow[]>(supabase.from("access_keys").select("*, owner:profiles!access_keys_user_id_fkey(username), key_devices(device, roblox_id, roblox_name, executor, last_seen), key_scripts(device, loads, last_used, script:scripts(name, slug, game_name))").order("created_at", { ascending: false }).limit(500) as never));
  const { settings } = useApp();
  const [show, setShow] = useState<"all" | "active" | "expired" | "revoked">("all");
  const avatars = useAvatars((load.data ?? []).flatMap((k) => [k.roblox_id ?? [], ...k.key_devices.map((d) => d.roblox_id ?? [])].flat()));
  const covers = useCovers();
  const [find, setFind] = useState("");
  const { act, busy } = useAction();
  const [f, setF] = useState({ hours: 24, plan: "", count: 1, username: "" });
  const [made, setMade] = useState<AccessKey[]>([]);
  const plans = usePlans();
  const create = (e: FormEvent) => { e.preventDefault(); void act(async () => { setMade(f.plan ? await rpc<AccessKey[]>("admin_create_premium", { p_plan: f.plan, p_count: f.count }) : await rpc<AccessKey[]>("admin_create_keys", { p_hours: f.hours, p_count: f.count, p_username: f.username })); await load.reload(); }, "Keys created"); };
  const extend = (k: AccessKey) => act(async () => { await rpc("admin_renew_key", { p_id: k.id, p_hours: 24 }); await load.reload(); }, "24 hours added");
  const revoke = (k: AccessKey) => act(async () => { await rpc("admin_revoke_key", { p_id: k.id }); await load.reload(); }, "Key revoked");
  const resetHwid = (k: AccessKey) => act(async () => { await rpc("admin_reset_hwid", { p_id: k.id }); await load.reload(); }, "HWID reset");
  const banHwid = (k: AccessKey) => confirm("Ban every device this key was used on? The key is revoked too.") && act(async () => { await rpc("admin_ban_hwid", { p_id: k.id }); await Promise.all([load.reload(), bans.reload()]); }, "Device banned");
  const bans = useLoad(() => run<{ device: string; created_at: string }[]>(supabase.from("banned_devices").select().order("created_at", { ascending: false }).limit(100)));
  const unban = (device: string) => act(async () => { must((await supabase.from("banned_devices").delete().eq("device", device)).error); await bans.reload(); }, "Device unbanned");
  return <div className="space-y-5">
    <Card><form onSubmit={create} className="grid items-end gap-4 sm:grid-cols-[13rem_7rem_1fr_auto]">
      <Field label="Key">{(id) => <select id={id} className="field" value={f.plan || f.hours} onChange={(e) => { const n = Number(e.target.value); setF({ ...f, plan: n ? "" : e.target.value, hours: n || 24 }); }}><option value={24}>Free, 24h</option><option value={48}>Free, 48h</option>{(plans.data ?? []).map((p) => <option key={p.id} value={p.id}>Premium, {p.name}</option>)}</select>}</Field>
      <Field label="How many">{(id) => <input id={id} type="number" required min={1} max={50} className="field" value={f.count} onChange={(e) => setF({ ...f, count: Number(e.target.value) })} />}</Field>
      <Field label="Username (optional)">{(id) => <input id={id} className="field" disabled={!!f.plan} placeholder={f.plan ? "Premium belongs to the first device" : "Leave empty for free keys"} value={f.plan ? "" : f.username} onChange={(e) => setF({ ...f, username: e.target.value })} />}</Field>
      <Button type="submit" busy={busy}>Generate</Button></form>
      {made.length > 0 && <div className="mt-5 border-t border-line pt-5"><pre className="mb-3 max-h-48 overflow-auto font-mono text-sm">{made.map((k) => k.key).join("\n")}</pre><CopyButton small text={made.map((k) => k.key).join("\n")} label="Copy all" /></div>}</Card>
    <Loaded load={load}>{(list) => {
      if (list.length === 0) return <Empty title="No keys yet" />;
      const text = find.trim().toLowerCase();
      const shown = list.filter((k) => (show === "all" || keyState(k) === show) && (!text || [k.key, k.roblox_name, k.owner?.username, k.method, ...k.key_devices.flatMap((d) => [d.roblox_name, d.executor]), ...k.key_scripts.flatMap((x) => [x.script.name, x.script.game_name])].some((v) => v?.toLowerCase().includes(text))));
      return <div className="space-y-4">
        <div role="group" aria-label="Show" className="flex flex-wrap gap-2">{(["all", "active", "expired", "revoked"] as const).map((s) => { const n = s === "all" ? list.length : list.filter((k) => keyState(k) === s).length; return (
          <button key={s} type="button" aria-pressed={show === s} onClick={() => setShow(s)} className={`${buttonClass(show === s ? "main" : "ghost", true)} capitalize`}>{s}<span className="tabular-nums opacity-70">{n}</span></button>); })}</div>
        <input type="search" aria-label="Search keys" placeholder="Search by player, game, key or executor" className="field" value={find} onChange={(e) => setFind(e.target.value)} />
        {shown.length === 0 ? <Empty title="Nothing found">Only the 500 newest keys are searched.</Empty> : <ul className="space-y-3">{shown.map((k) => {
          const state = keyState(k);
          return <li key={k.id} className={`panel grid items-center gap-x-6 gap-y-4 p-4 sm:p-5 lg:grid-cols-[15rem_minmax(0,1fr)_auto] ${k.premium ? "gold" : ""}`}>
            <div className="space-y-3">{k.key_devices.length ? k.key_devices.map((d) => <Player key={d.device} k={k} d={d} avatars={avatars} />) : <Player k={k} avatars={avatars} />}</div>
            <div className="min-w-0 space-y-1.5">
              <div className="flex flex-wrap items-center gap-2"><code className="break-all font-mono text-sm">{k.key}</code><Badge tone={state}>{state}</Badge>{k.premium && <Badge tone="vip">Premium, {k.plan}</Badge>}{k.renewals > 0 && <span className="text-sm text-mute">Renewed {k.renewals === 1 ? "once" : `${k.renewals} times`}</span>}</div>
              <p className="flex items-center gap-2 text-sm">{k.method in SERVICE ? <><ServiceIcon id={k.method as Service} size={20} />{SERVICE[k.method as Service].name}</> : METHOD[k.method as keyof typeof METHOD]}{k.owner && <span className="text-mute">Account: {k.owner.username}</span>}</p>
              <p className="text-sm text-mute">Created {dateTime(k.created_at)}, {k.hours === 0 ? "Lifetime" : `${state === "active" ? "expires" : "valid until"} ${dateTime(k.expires_at)}`}</p>
              {state !== "active" && Date.parse(k.expires_at) <= Date.now() && <p className="text-sm text-warn">{state === "expired" ? "Can be renewed, deleted" : "Deleted"} in {until(new Date(Date.parse(k.expires_at) + (settings?.key_grace_hours ?? 24) * 36e5).toISOString())}</p>}
            </div>
            {k.key_scripts.length > 0 && <Used list={k.key_scripts} covers={covers} />}
            <div className="flex flex-wrap gap-2 lg:justify-end">{state !== "revoked" && k.hours > 0 && <Button kind="ghost" small busy={busy} onClick={() => extend(k)}>{state === "active" ? "Add 24h" : "Renew 24h"}</Button>}{state === "active" && k.key_devices.length > 0 && <Button kind="ghost" small busy={busy} onClick={() => resetHwid(k)}>Reset HWID</Button>}{state === "active" && <Button kind="danger" small busy={busy} onClick={() => revoke(k)}>Revoke</Button>}{k.key_devices.length > 0 && <Button kind="danger" small busy={busy} onClick={() => banHwid(k)}>Ban HWID</Button>}</div>
          </li>;
        })}</ul>}
      </div>;
    }}</Loaded>
    {bans.data && bans.data.length > 0 && <Card><h2 className="mb-2 text-lg font-semibold">Banned devices</h2><ul className="divide-y divide-line">{bans.data.map((b) => <li key={b.device} className="flex items-center justify-between gap-3 py-2.5"><span><code className="font-mono text-sm">{b.device.slice(0, 16)}</code> <span className="text-sm text-mute">{date(b.created_at)}</span></span><Button kind="ghost" small busy={busy} onClick={() => unban(b.device)}>Unban</Button></li>)}</ul></Card>}
  </div>;
}

// ------------------------------------------------------------------ shop
const usePlans = () => useLoad(() => run<Plan[]>(supabase.from("premium_plans").select().order("position")));
type OrderRow = { id: string; roblox_id: string; roblox_name: string; email: string; plan: string; price: number; pass: string; had_pass: boolean | null; status: "waiting" | "done" | "rejected"; created_at: string; key: string | null };
/** Opens a ready email in Gmail; the admin presses Send there. */
const gmail = (o: OrderRow) => `https://mail.google.com/mail/?${new URLSearchParams({ view: "cm", fs: "1", to: o.email, su: "Your NEXUS SCRIPTS Premium key", body: `Hi ${o.roblox_name},\n\nthank you for your purchase. This is your Premium key (${o.plan}):\n\n${o.key}\n\nJoin a supported game, run the loader and paste the key:\n\n${loaderCode()}\n\n It locks to the first device you use it on, so do not share it.\n\nNEXUS SCRIPTS` })}`;
function ShopTab() {
  const { settings, reloadSettings } = useApp();
  const { act, busy } = useAction();
  const load = useLoad(() => rpc<OrderRow[]>("admin_orders"));
  const avatars = useAvatars((load.data ?? []).map((o) => o.roblox_id));
  const plans = usePlans();
  const [edits, setEdits] = useState<Record<string, { price: string; pass: string }>>({});
  const flip = (patch: Partial<Settings>, done: string) => act(async () => {
    if (patch.shop_open && !plans.data?.some((p) => p.pass && p.price)) throw new Error("Give at least one plan a price and a game pass first");
    must((await supabase.from("site_settings").update(patch).eq("id", true)).error); await reloadSettings();
  }, done);
  const save = (e: FormEvent) => { e.preventDefault(); void act(async () => {
    // the number from a link such as roblox.com/game-pass/123456/Name
    for (const [id, v] of Object.entries(edits)) await rpc("admin_plan_set", { p_id: id, p_price: Number(v.price) || 0, p_pass: v.pass.match(/\d{3,20}/)?.[0] ?? "" });
    await plans.reload(); setEdits({});
  }, "Plans saved"); };
  const set = (o: OrderRow, paid: boolean) => act(async () => { await rpc("admin_order_set", { p_id: o.id, p_paid: paid }); await load.reload(); }, paid ? "Key made" : "Order declined");
  return <div className="space-y-5">
    <Card className="space-y-5">
      <Toggle label="Shop is open" hint="Closed: people see the prices, but cannot buy" on={settings?.shop_open ?? false} onChange={(shop_open) => flip({ shop_open }, shop_open ? "The shop is open" : "The shop is closed")} />
      <Toggle label="24 hour trial" hint="On the Shop page and in the loader. Once for each Roblox account, device (HWID) and network, never with a VPN" on={settings?.trial_on ?? false} onChange={(trial_on) => flip({ trial_on }, trial_on ? "Trial on" : "Trial off")} /></Card>
    <Loaded load={plans}>{(list) => <Card><form onSubmit={save} className="space-y-4">
      <h2 className="text-lg font-semibold">Plans</h2>
      {list.map((p) => { const v = edits[p.id] ?? { price: String(p.price || ""), pass: p.pass }; const put = (x: Partial<typeof v>) => setEdits({ ...edits, [p.id]: { ...v, ...x } }); return (
        <div key={p.id} className="grid items-end gap-4 border-b border-line pb-4 sm:grid-cols-[8rem_9rem_1fr]"><span className="font-medium sm:pb-2.5">{p.name}</span>
          <Field label="Price in Robux">{(id) => <input id={id} aria-label={`${p.name}, price in Robux`} type="number" min={1} max={1000000} className="field" value={v.price} onChange={(e) => put({ price: e.target.value })} />}</Field>
          <Field label="Game pass, link or number">{(id) => <input id={id} aria-label={`${p.name}, game pass`} maxLength={200} className="field" value={v.pass} onChange={(e) => put({ pass: e.target.value })} />}</Field></div>); })}
      <p className="text-sm text-mute">Every plan needs its own pass from create.roblox.com with the same price. A plan without a pass is shown as coming soon.</p>
      <Button type="submit" busy={busy} disabled={!Object.keys(edits).length}>Save plans</Button></form></Card>}</Loaded>
    <Loaded load={load}>{(list) => list.length === 0 ? <Empty title="No orders yet">Orders show up here after someone presses “I bought it”.</Empty> : <ul className="space-y-3">{list.map((o) => (
      <li key={o.id} className="panel flex flex-wrap items-center gap-x-5 gap-y-4 p-4 sm:p-5"><RobloxAvatar src={avatars[o.roblox_id]} name={o.roblox_name} premium={!!o.key} />
        <div className="mr-auto min-w-0"><p className="flex flex-wrap items-center gap-2"><a href={`https://www.roblox.com/users/${o.roblox_id}/profile`} target="_blank" rel="noreferrer" className="font-medium hover:underline">{o.roblox_name}</a><Badge tone={o.status === "done" ? "active" : o.status === "waiting" ? "updating" : "revoked"}>{o.status === "done" ? "Paid" : o.status === "waiting" ? "Check it" : "Declined"}</Badge></p>
          <p className="text-sm text-mute">{o.plan}, {o.price} Robux, {dateTime(o.created_at)}{o.email && `, ${o.email}`}</p>{o.key && <code className="block break-all font-mono text-sm">{o.key}</code>}
          {o.status === "waiting" && <p className="text-sm text-warn">Look for {o.roblox_name} in your sales on create.roblox.com before you press Paid{o.had_pass && ". This account already had the pass before the order"}</p>}</div>
        <div className="flex flex-wrap gap-2">{o.status === "waiting" && <><Button small busy={busy} onClick={() => set(o, true)}>Paid, make the key</Button><Button kind="danger" small busy={busy} onClick={() => set(o, false)}>Decline</Button></>}
          {o.key && <CopyButton small text={o.key} label="Copy key" />}{o.key && o.email && <a className={buttonClass("ghost", true)} href={gmail(o)} target="_blank" rel="noreferrer">Send in Gmail</a>}</div></li>))}</ul>}</Loaded>
  </div>;
}

// ------------------------------------------------------------------ activity
type Use = { device: string; loads: number; last_used: string; script: { name: string; slug: string; game_name: string }; key: { key: string; roblox_id: string | null; roblox_name: string | null; key_devices: Device[] } };
const loadUses = async (limit: number) => {
  const list = await run<Use[]>(supabase.from("key_scripts").select("device, loads, last_used, script:scripts(name, slug, game_name), key:access_keys(key, roblox_id, roblox_name, key_devices(device, roblox_id, roblox_name, executor, last_seen))").order("last_used", { ascending: false }).limit(limit) as never);
  // the same for keys that are already deleted
  const past = await run<{ key: string; device: string; roblox_id: string | null; roblox_name: string | null; executor: string | null; loads: number; last_used: string; script: Use["script"] }[]>(
    supabase.from("use_history").select("key, device, roblox_id, roblox_name, executor, loads, last_used, script:scripts(name, slug, game_name)").order("last_used", { ascending: false }).limit(limit) as never);
  return [
    ...list.map((u) => { const d = u.key.key_devices.find((x) => x.device === u.device); return { device: u.device, loads: u.loads, last_used: u.last_used, script: u.script, key: u.key.key, id: d?.roblox_id ?? u.key.roblox_id, name: d?.roblox_name ?? u.key.roblox_name, executor: d?.executor }; }),
    ...past.map(({ roblox_id: id, roblox_name: name, ...u }) => ({ ...u, id, name })),
  ].sort((a, b) => b.last_used.localeCompare(a.last_used)).slice(0, limit);
};
type UseRow = Awaited<ReturnType<typeof loadUses>>[number];
function UseRows({ rows, small }: { rows: UseRow[]; small?: boolean }) {
  const covers = useCovers();
  const avatars = useAvatars(rows.flatMap((r) => r.id ?? []));
  const key = (r: UseRow) => r.key + r.device + r.script.slug;
  if (small) return (
    <ul className="space-y-4">{rows.map((r) => (
      <li key={key(r)} className="flex items-center gap-3"><RobloxAvatar src={avatars[r.id ?? ""]} name={r.name} premium={isPremiumKey(r.key)} />
        <span className="min-w-0 flex-1"><span className="block truncate font-medium">{r.name ?? "Player not known"}</span><ExecutorName name={r.executor} /></span>
        <span className="min-w-0 text-right text-sm"><span className="block truncate">{r.script.name}</span><time dateTime={r.last_used} className="text-mute">{ago(r.last_used)}</time></span></li>))}</ul>);
  return (
    <ul className="panel divide-y divide-line">{rows.map((r) => (
      <li key={key(r)} className="grid items-center gap-x-6 gap-y-3 p-4 sm:grid-cols-2 sm:p-5 xl:grid-cols-[1fr_1fr_9rem]">
        <span className="flex min-w-0 items-center gap-3"><RobloxAvatar src={avatars[r.id ?? ""]} name={r.name} premium={isPremiumKey(r.key)} /><span className="min-w-0">
          {r.id ? <a href={`https://www.roblox.com/users/${r.id}/profile`} target="_blank" rel="noreferrer" className="block truncate font-medium hover:underline">{r.name ?? r.id}</a> : <span className="block font-medium text-mute">Player not known</span>}
          <ExecutorName name={r.executor} /></span></span>
        <span className="flex min-w-0 items-center gap-3"><Picture src={covers[r.script.slug]} /><span className="min-w-0"><span className="block truncate font-medium">{r.script.name}</span><span className="block text-sm text-mute">Started {r.loads === 1 ? "once" : `${r.loads} times`}</span></span></span>
        <time dateTime={r.last_used} title={dateTime(r.last_used)} className="text-sm text-mute xl:text-right">{ago(r.last_used)}<span className="block text-xs text-faint">{dateTime(r.last_used)}</span></time>
      </li>))}</ul>);
}
function Activity() {
  const load = useLoad(() => loadUses(300));
  useEvery20s(load.reload);
  const [find, setFind] = useState(""), [game, setGame] = useState("");
  const text = find.trim().toLowerCase();
  return <Loaded load={load}>{(rows) => {
    const today = rows.filter((r) => new Date(r.last_used).toDateString() === new Date().toDateString()), games = [...new Set(rows.map((r) => r.script.name))].sort();
    const facts = [["players today", new Set(today.map((r) => r.id ?? r.device)).size], ["scripts used today", new Set(today.map((r) => r.script.slug)).size], ["in the last hour", new Set(rows.filter((r) => Date.now() - Date.parse(r.last_used) < 36e5).map((r) => r.id ?? r.device)).size]] as const;
    const shown = rows.filter((r) => (!game || r.script.name === game) && (!text || [r.name, r.executor, r.key, r.script.name, r.script.game_name].some((v) => v?.toLowerCase().includes(text))));
    return rows.length === 0 ? <Empty title="No activity yet">Players appear here after they start a script.</Empty> : <div className="space-y-4">
      <dl className="panel grid grid-cols-3">{facts.map(([label, n], i) => <div key={label} className={`flex flex-col-reverse justify-end p-4 sm:p-5 ${i ? "border-l border-line" : ""}`}><dt className="text-sm text-mute">{label}</dt><dd className="text-2xl font-semibold tabular-nums sm:text-3xl">{n}</dd></div>)}</dl>
      <div className="flex gap-3 max-sm:flex-col"><input type="search" aria-label="Search activity" placeholder="Search by player, script or executor" className="field" value={find} onChange={(e) => setFind(e.target.value)} />
        <select aria-label="Script" className="field sm:w-64!" value={game} onChange={(e) => setGame(e.target.value)}><option value="">Every script</option>{games.map((g) => <option key={g}>{g}</option>)}</select></div>
      {shown.length === 0 ? <Empty title="Nothing found" /> : <UseRows rows={shown} />}
    </div>;
  }}</Loaded>;
}

// ------------------------------------------------------------------ the admin panel inside the game
type GameKey = { id: string; name: string; locked: boolean; created_at: string; last_used_at: string | null };
function GamePanel() {
  const load = useLoad(() => rpc<GameKey[]>("admin_game_keys"));
  const { act, busy } = useAction();
  const [name, setName] = useState(""), [made, setMade] = useState("");
  const script = `loadstring(game:HttpGet("${location.origin}/ui/admin.lua?t="..os.time()))()`;
  const create = (e: FormEvent) => { e.preventDefault(); void act(async () => { setMade(await rpc<string>("admin_game_key_add", { p_name: name.trim() })); setName(""); await load.reload(); }, "Admin key created"); };
  const change = (k: GameKey, action: "reset" | "delete", done: string) => act(async () => { await rpc("admin_game_key_set", { p_id: k.id, p_action: action }); await load.reload(); }, done);
  return <div className="space-y-5">
    <Card><h2 className="text-lg font-semibold">Open the panel</h2>
      <p className="mt-1 text-mute">Run this in your executor in any game and paste your admin key. Players use the normal loader.</p>
      <code className="mt-4 block overflow-x-auto rounded-xl bg-black/30 p-4 font-mono text-sm">{script}</code>
      <CopyButton small className="mt-3" text={script} label="Copy admin script" /></Card>
    <Card><form onSubmit={create} className="grid items-end gap-4 sm:grid-cols-[1fr_auto]">
      <Field label="Who is this admin key for?" hint="The name is shown in the log next to everything this admin does">{(id) => <input id={id} required maxLength={40} className="field" placeholder="For example Pixel" value={name} onChange={(e) => setName(e.target.value)} />}</Field>
      <Button type="submit" busy={busy}>Create admin key</Button></form>
      {made && <div className="mt-5 border-t border-line pt-5"><p className="font-medium">Copy this key now. It is shown only once.</p><code className="my-3 block break-all rounded-xl bg-black/30 p-4 font-mono text-sm">{made}</code><CopyButton small text={made} label="Copy admin key" /></div>}</Card>
    <Loaded load={load}>{(list) => list.length === 0 ? <Empty title="No admin keys yet">Create one for yourself above.</Empty> : <ul className="panel divide-y divide-line rounded-2xl">{list.map((k) => <li key={k.id} className="flex flex-wrap items-center justify-between gap-4 p-5">
      <span className="min-w-0"><span className="block break-words font-medium">{k.name}</span><span className="text-sm text-mute">{k.last_used_at ? `Last used ${ago(k.last_used_at)}` : "Not used yet"}{k.locked ? ", locked to one device" : ""}</span></span>
      <span className="flex gap-2">{k.locked && <Button kind="ghost" small busy={busy} onClick={() => change(k, "reset", "The key works on a new device")}>Reset device</Button>}<Button kind="danger" small busy={busy} onClick={() => confirm(`Delete the admin key of ${k.name}? It stops working at once.`) && change(k, "delete", "Admin key deleted")}>Delete</Button></span></li>)}</ul>}</Loaded>
  </div>;
}

// ------------------------------------------------------------------ announcements
function Announcements() {
  const load = useLoad(() => run<Announcement[]>(supabase.from("announcements").select().order("created_at", { ascending: false }).limit(50)));
  const { act, busy } = useAction();
  const blank = { kind: "news", title: "", body: "", global: true, hours: "24" };
  const live = (load.data ?? []).find((a) => a.global && (!a.ends_at || Date.parse(a.ends_at) > Date.now()));
  // one global announcement at a time: a new one replaces the last
  const clear = async () => must((await supabase.from("announcements").update({ global: false }).eq("global", true)).error);
  const show = (a: Announcement, on: boolean) => act(async () => { await clear(); if (on) must((await supabase.from("announcements").update({ global: true, ends_at: null }).eq("id", a.id)).error); await load.reload(); }, on ? "Now shown to everyone" : "No longer shown to everyone");
  const [f, setF] = useState(blank);
  const publish = async (e: FormEvent) => { e.preventDefault(); if (await act(async () => {
    const { hours, ...rest } = f;
    if (f.global) await clear();
    must((await supabase.from("announcements").insert({ ...rest, ends_at: f.global && hours ? new Date(Date.now() + Number(hours) * 36e5).toISOString() : null })).error);
  }, "Announcement published")) { setF(blank); void load.reload(); } };
  const remove = (a: Announcement) => confirm(`Delete "${a.title}"?`) && act(async () => { must((await supabase.from("announcements").delete().eq("id", a.id)).error); await load.reload(); }, "Announcement deleted");
  return <div className="space-y-5">
    <Card><form onSubmit={publish} className="space-y-4">
      <div className="grid gap-4 sm:grid-cols-[12rem_1fr]"><Field label="Type">{(id) => <select id={id} className="field" value={f.kind} onChange={(e) => setF({ ...f, kind: e.target.value })}><option value="news">News</option><option value="update">Platform update</option></select>}</Field>
        <Field label="Title">{(id) => <input id={id} required minLength={2} maxLength={120} className="field" value={f.title} onChange={(e) => setF({ ...f, title: e.target.value })} />}</Field></div>
      <Field label="Text">{(id) => <textarea id={id} rows={3} maxLength={4000} className="field" value={f.body} onChange={(e) => setF({ ...f, body: e.target.value })} />}</Field>
      <Toggle label="Show to everyone" hint="On the home page and inside the loader. The loader shows the first 300 characters" on={f.global} onChange={(global) => setF({ ...f, global })} />
      {f.global && <Field label="Show for">{(id) => <select id={id} className="field sm:w-60!" value={f.hours} onChange={(e) => setF({ ...f, hours: e.target.value })}><option value="1">1 hour</option><option value="24">24 hours</option><option value="72">3 days</option><option value="168">7 days</option><option value="">Until I stop it</option></select>}</Field>}
      {(f.title || f.body) && <div><p className="mb-1.5 text-sm font-medium">Players will see</p><div className="flex items-start gap-4 rounded-2xl border border-link/45 bg-black/25 p-5"><span className="grid size-10 shrink-0 place-items-center rounded-full bg-brand text-onbrand"><Megaphone size={19} aria-hidden="true" /></span><div className="min-w-0"><p className="break-words text-lg font-semibold leading-snug">{f.title || "Title"}</p>{f.body && <p className="mt-1 whitespace-pre-line break-words text-white/80">{f.body}</p>}</div></div></div>}
      <Button type="submit" small busy={busy}>Publish announcement</Button></form></Card>
    <Loaded load={load}>{(list) => list.length === 0 ? <Empty title="No announcements yet" /> : <ul className="panel divide-y divide-line rounded-2xl">{list.map((a) => <li key={a.id} className="flex flex-wrap items-center justify-between gap-4 p-5"><span className="min-w-0"><span className="block break-words font-medium">{a.title}</span><span className="text-sm text-mute">{date(a.created_at)}</span>{a === live && <span className="block text-sm text-ok">Shown to everyone {a.ends_at ? `until ${dateTime(a.ends_at)}` : "until you stop it"}</span>}</span><span className="flex gap-2"><Button kind="ghost" small busy={busy} onClick={() => show(a, a !== live)}>{a === live ? "Stop showing" : "Show to everyone"}</Button><Button kind="danger" small busy={busy} onClick={() => remove(a)}>Delete</Button></span></li>)}</ul>}</Loaded>
  </div>;
}

// ------------------------------------------------------------------ settings
function SiteSettings() { const { settings } = useApp(); return settings ? <SettingsForm start={settings} /> : <Empty title="Settings did not load" />; }
function SettingsForm({ start }: { start: Settings }) {
  const { reloadSettings } = useApp();
  const { act, busy } = useAction();
  const vpnKey = useLoad(() => rpc<boolean>("admin_vpn_key", { p_key: "" }));
  const [newKey, setNewKey] = useState("");
  const [f, setF] = useState({ ...start, site_url: start.site_url || location.origin });
  const changed = !!newKey.trim() || (Object.keys(f) as (keyof typeof f)[]).some((k) => f[k] !== { ...start, site_url: start.site_url || location.origin }[k]);
  const save = (e: FormEvent) => {
    e.preventDefault();
    void act(async () => {
      const { site_url, discord_url, youtube_url, max_devices, streak_for_48h, daily_points, maintenance, block_vpn, block_adblock, captcha, look, key_grace_hours } = f;
      must((await supabase.from("site_settings").update({ site_url: site_url.replace(/\/+$/, ""), discord_url, youtube_url, max_devices, streak_for_48h, daily_points, maintenance, block_vpn, block_adblock, captcha, look, key_grace_hours }).eq("id", true)).error);
      if (newKey.trim()) { await rpc("admin_vpn_key", { p_key: newKey }); setNewKey(""); await vpnKey.reload(); }
      await reloadSettings();
    }, "Settings saved");
  };
  const url = (label: string, k: "site_url" | "discord_url" | "youtube_url", hint?: string) => <Field label={label} hint={hint}>{(id) => <input id={id} type="url" className="field" value={f[k]} onChange={(e) => setF({ ...f, [k]: e.target.value })} />}</Field>;
  const num = (label: string, k: "max_devices" | "daily_points" | "key_grace_hours", min: number, max: number, hint?: string) => <Field label={label} hint={hint}>{(id) => <input id={id} type="number" required min={min} max={max} className="field" value={f[k]} onChange={(e) => setF({ ...f, [k]: Number(e.target.value) })} />}</Field>;
  const title = (text: string) => <h2 className="text-lg font-semibold">{text}</h2>;
  return <form onSubmit={save} className="space-y-5">
    <Card><fieldset><legend className="mb-4 text-lg font-semibold">Colours of the website</legend>
      <div className="grid gap-3 sm:grid-cols-3">{LOOKS.map(([id, name, page, button]) => (
        <label key={id} className={`cursor-pointer rounded-xl border-2 p-2.5 transition-colors has-focus-visible:outline-2 has-focus-visible:outline-offset-2 has-focus-visible:outline-white ${f.look === id ? "border-brand" : "border-line hover:border-line2"}`}>
          <input type="radio" name="look" className="sr-only" checked={f.look === id} onChange={() => { setF({ ...f, look: id }); document.documentElement.dataset.look = id; }} />
          <span className="grid h-20 place-items-center rounded-lg" style={{ background: page }}><span className="h-7 w-24 rounded-full" style={{ background: button }} /></span>
          <span className="mt-2 block px-1 font-medium">{name}</span></label>))}</div>
      <p className="mt-3 text-sm text-mute">You see the change right away. Visitors see it after you save.</p></fieldset></Card>
    <Card className="space-y-5">{title("Protection of Get key")}
      <Toggle label="“I am not a robot” check" hint="A short puzzle before the first checkpoint" on={f.captcha} onChange={(captcha) => setF({ ...f, captcha })} />
      <Toggle label="Block VPN and proxy" hint="Visitors have to turn it off before a checkpoint opens" on={f.block_vpn} onChange={(block_vpn) => setF({ ...f, block_vpn })} />
      <Toggle label="Block ad blockers" hint="uBlock, AdBlock, Brave Shields and DNS blockers" on={f.block_adblock} onChange={(block_adblock) => setF({ ...f, block_adblock })} />
      {f.block_vpn && <Field label="proxycheck.io key (optional)" hint="Free account on proxycheck.io: 1,000 VPN checks a day instead of 100. Over the limit nobody is blocked">{(id) => <input id={id} type="password" autoComplete="off" className="field font-mono" placeholder={vpnKey.data ? "Saved. Type a new one to replace it" : "Not set"} value={newKey} onChange={(e) => setNewKey(e.target.value)} />}</Field>}
    </Card>
    <Card className="space-y-5">{title("Links")}
      {url("Website address", "site_url", "“Get key” in the loader copies this address with /key added")}
      <div className="grid gap-4 sm:grid-cols-2">{url("Discord invite", "discord_url")}{url("YouTube channel", "youtube_url")}</div></Card>
    <Card className="space-y-5">{title("Keys and loader")}
      <div className="grid gap-4 sm:grid-cols-2">{num("Devices per key (HWID)", "max_devices", 1, 10)}{num("Daily points", "daily_points", 0, 1000)}{num("Hours to renew an expired key", "key_grace_hours", 1, 720, "After this time the key is deleted by itself")}</div>
      <Toggle label="Maintenance mode" hint="Pauses every loader until you turn it off" on={f.maintenance} onChange={(maintenance) => setF({ ...f, maintenance })} /></Card>
    <div className={`z-10 flex flex-wrap items-center justify-between gap-3 rounded-2xl border p-3 pl-5 ${changed ? "sticky bottom-4 border-brand/60 bg-panel shadow-[0_12px_40px_#000a]" : "border-line"}`}><span role="status" className={changed ? "" : "text-mute"}>{changed ? "You have unsaved changes" : "Everything is saved"}</span><Button type="submit" busy={busy} disabled={!changed}>Save settings</Button></div></form>;
}
const LOOKS: [Look, string, string, string][] = [
  ["navy", "Navy and light blue", "linear-gradient(180deg, #0a1a33, #040a15)", "linear-gradient(120deg, #a6d6fb, #6daeea)"],
  ["steel", "Black, white, grey, blue", "linear-gradient(180deg, #303d4e, #060709)", "linear-gradient(110deg, #ffffff, #d3dbe5 38%, #7fb0ea)"],
  ["blue", "Strong blue", "linear-gradient(180deg, #0f37a0, #050d21)", "linear-gradient(120deg, #8fd0ff, #4a97ff)"]];

// ------------------------------------------------------------------ checkpoints (work.ink / lootlabs)
type Checkpoint = { id: string; position: number; provider: Service; url: string; link_id: string | null; enabled: boolean };
const EXAMPLE = { workink: "https://work.ink/…", lootlabs: "https://loot-link.com/s?…", linkvertise: "https://link-target.net/…" };
function Checkpoints() {
  const load = useLoad(async () => ({
    list: await run<Checkpoint[]>(supabase.from("checkpoints").select().order("position").order("created_at")),
    steps: await run<(Omit<Offer, "id"> & { provider: Service })[]>(supabase.from("checkpoint_services").select().order("provider", { ascending: false })),
    stats: await rpc<{ provider: Service; opened: number; finished: number }[]>("admin_checkpoint_stats"),
    config: await rpc<{ lootlabs_set: boolean; linkvertise_set: boolean }>("admin_key_config"),
  }));
  const { settings, reloadSettings } = useApp();
  const { act, busy } = useAction();
  const blank = { provider: "workink" as Checkpoint["provider"], url: "", position: 1 };
  const [f, setF] = useState(blank);
  const [secret, setSecret] = useState({ lootlabs: "", linkvertise: "" });
  const back = `${settings?.site_url || location.origin}/key${f.provider === "workink" ? "?token={TOKEN}" : ""}`;
  const [n, setN] = useState({ min_seconds: settings?.min_seconds ?? 10 });
  const add = async (e: FormEvent) => { e.preventDefault(); if (await act(async () => { must((await supabase.from("checkpoints").insert({ ...f, url: f.url.trim() })).error); await load.reload(); }, "Checkpoint added")) setF(blank); };
  const edit = (c: Checkpoint, patch: Partial<Checkpoint>) => act(async () => { must((await supabase.from("checkpoints").update(patch).eq("id", c.id)).error); await load.reload(); }, "Checkpoint saved");
  const remove = (c: Checkpoint) => confirm("Delete this checkpoint?") && act(async () => { must((await supabase.from("checkpoints").delete().eq("id", c.id)).error); await load.reload(); }, "Checkpoint deleted");
  const saveSecret = (e: FormEvent) => { e.preventDefault(); void act(async () => { await rpc("admin_key_config", { p_lootlabs: secret.lootlabs, p_linkvertise: secret.linkvertise }); setSecret({ lootlabs: "", linkvertise: "" }); await load.reload(); }, "Tokens saved"); };
  const [steps, setSteps] = useState<Partial<Record<Service, Partial<Omit<Offer, "id">>>>>({});
  const saveNumbers = (e: FormEvent) => { e.preventDefault(); void act(async () => { must((await supabase.from("site_settings").update(n).eq("id", true)).error);
    for (const [provider, patch] of Object.entries(steps)) must((await supabase.from("checkpoint_services").update(patch).eq("provider", provider)).error);
    setSteps({}); await Promise.all([reloadSettings(), load.reload()]); }, "Saved"); };
  const num = (label: string, k: keyof typeof n, min: number, max: number) => <Field label={label}>{(id) => <input id={id} type="number" required min={min} max={max} className="field" value={n[k]} onChange={(e) => setN({ ...n, [k]: Number(e.target.value) })} />}</Field>;
  return (
    <Loaded load={load}>{({ list, config, steps: saved, stats }) => { const noToken = (c: Checkpoint) => c.provider !== "workink" && !config[`${c.provider}_set`]; return (
      <div className="space-y-5">
        {!list.some((c) => c.enabled && !noToken(c)) && <p className="rounded-xl bg-warn/10 p-4 text-warn">No active checkpoints, so nobody can get a key. Add your first link below.</p>}
        {stats.length > 0 && <Card><h2 className="text-lg font-semibold">Who finishes, last 3 days</h2><ul className="mt-5 space-y-5">{stats.map((x) => { const share = Math.round((x.finished / x.opened) * 100); return (
          <li key={x.provider} className="flex items-center gap-4"><ServiceIcon id={x.provider} size={40} /><span className="min-w-0 flex-1"><span className="flex flex-wrap justify-between gap-x-3"><span className="font-medium">{SERVICE[x.provider].name}</span><span className="text-mute">{x.opened} opened, {x.finished} got a key <strong className="ml-1 font-semibold text-ink tabular-nums">{share}%</strong></span></span><span className="mt-2 block h-2 rounded-full bg-white/10"><span className="block h-full rounded-full bg-beam" style={{ width: `${share}%` }} /></span></span></li>); })}</ul></Card>}
        <Card><form onSubmit={add} className="grid items-end gap-4 sm:grid-cols-[9rem_1fr_6rem_auto]">
          <Field label="Service">{(id) => <select id={id} className="field" value={f.provider} onChange={(e) => setF({ ...f, provider: e.target.value as Checkpoint["provider"] })}><option value="workink">work.ink</option><option value="lootlabs">lootlabs</option><option value="linkvertise">Linkvertise</option></select>}</Field>
          <Field label="Your link">{(id) => <input id={id} type="url" required pattern="https://.*" placeholder={EXAMPLE[f.provider]} className="field" value={f.url} onChange={(e) => setF({ ...f, url: e.target.value })} />}</Field>
          <Field label="Order">{(id) => <input id={id} type="number" required min={1} max={99} className="field" value={f.position} onChange={(e) => setF({ ...f, position: Number(e.target.value) })} />}</Field>
          <Button type="submit" busy={busy}>Add</Button></form>
          <ol className="mt-5 list-decimal space-y-3 border-t border-line pt-5 pl-5 text-sm text-mute">
            {f.provider !== "workink" && <li>Save your {SERVICE[f.provider].name} token at the bottom of this page. {f.provider === "lootlabs" ? "It is in lootlabs under Advanced." : "In Linkvertise turn on Settings > Anti-Bypassing and copy the token shown there."}</li>}
            <li>In {SERVICE[f.provider].name} create a link and paste this as its destination.{f.provider === "workink" && <> Leave <code className="text-ink">{"{TOKEN}"}</code> exactly as it is.</>}
              <span className="mt-2 flex flex-wrap items-center gap-2"><code className="min-w-0 break-all rounded-2xl bg-black/40 px-3 py-2 font-mono text-ink">{back}</code><CopyButton small text={back} label="Copy" /></span></li>
            <li>Paste the link {SERVICE[f.provider].name} gives you in “Your link” above and press Add.</li>
            <li>Open the key page and finish the checkpoint once yourself.{f.provider === "workink" && " The site then remembers that link's number and refuses tokens from other links."}</li>
          </ol>
        </Card>
        {list.length > 0 && <ul className="panel divide-y divide-line rounded-2xl">{list.map((c) => (
          <li key={c.id} className="flex flex-wrap items-center gap-3 p-4 sm:p-5">
            <ServiceIcon id={c.provider} size={32} /><span className="mr-auto min-w-0"><span className="font-medium">{c.position}. {SERVICE[c.provider].name}</span> <Badge tone={!c.enabled || noToken(c) ? "draft" : "active"}>{!c.enabled ? "Off" : noToken(c) ? "Needs token" : "On"}</Badge><span className="block break-all text-sm text-mute">{c.url}{c.provider === "workink" && (c.link_id ? ` · link no. ${c.link_id}` : " · not tested yet")}</span></span>
            {c.link_id && <Button kind="ghost" small busy={busy} onClick={() => edit(c, { link_id: null })}>Forget link no.</Button>}
            <Button kind="ghost" small busy={busy} onClick={() => edit(c, { enabled: !c.enabled })}>{c.enabled ? "Turn off" : "Turn on"}</Button>
            <Button kind="danger" small busy={busy} onClick={() => remove(c)}>Delete</Button>
          </li>))}</ul>}
        <Card><form onSubmit={saveNumbers} className="space-y-4">
          <h2 className="text-lg font-semibold">Checkpoints per key</h2>
          {saved.map((v) => {
            const links = list.filter((c) => c.provider === v.provider && c.enabled).length;
            const field = (k: "steps_24" | "steps_48", label: string) => <Field label={label}>{(id) => <input id={id} aria-label={`${SERVICE[v.provider].name}, ${label}`} type="number" required min={1} max={10} className="field" value={steps[v.provider]?.[k] ?? v[k]} onChange={(e) => setSteps({ ...steps, [v.provider]: { ...steps[v.provider], [k]: Number(e.target.value) } })} />}</Field>;
            return <div key={v.provider} className="grid grid-cols-2 items-end gap-4 border-b border-line pb-4 sm:grid-cols-[1fr_8rem_8rem]">
              <span className="col-span-2 flex items-center gap-3 sm:col-span-1 sm:pb-2"><ServiceIcon id={v.provider} size={32} /><span><span className="block font-medium">{SERVICE[v.provider].name}</span><span className="block text-sm text-mute">{links} link{links === 1 ? "" : "s"} on</span></span></span>
              {field("steps_24", "24h key")}{field("steps_48", "48h key")}
            </div>;
          })}
          <div className="max-w-60">{num("Fastest finish (seconds)", "min_seconds", 0, 120)}</div>
          <p className="text-sm text-mute">Visitors choose one service and do its number of checkpoints. If a service has fewer links than checkpoints, its links repeat.</p>
          <Button type="submit" small busy={busy}>Save</Button></form></Card>
        <Card><form onSubmit={saveSecret} className="grid items-end gap-4 sm:grid-cols-[1fr_1fr_auto]">
          {(["lootlabs", "linkvertise"] as const).map((k) => <Field key={k} label={k === "lootlabs" ? "lootlabs API token" : "Linkvertise anti-bypass token"}>{(id) => <input id={id} type="password" autoComplete="off" className="field font-mono" placeholder={config[`${k}_set`] ? "Saved. Type a new one to replace it" : "Not set"} value={secret[k]} onChange={(e) => setSecret({ ...secret, [k]: e.target.value })} />}</Field>)}
          <Button type="submit" busy={busy} disabled={!secret.lootlabs && !secret.linkvertise}>Save tokens</Button></form></Card>
      </div>); }}
    </Loaded>
  );
}
