import { SERVICE, ServiceIcon, type Offer, type Service } from "../../components/Service";
import { useEffect, useRef, useState, type FormEvent } from "react";
import { NavLink, Navigate, useParams } from "react-router-dom";
import { Plus } from "lucide-react";
import { rpc, run, supabase } from "../../lib/supabase";
import { useAction, useApp, useLoad } from "../../lib/state";
import { WorldMap } from "../../components/WorldMap";
import { ROLE_LABEL, TICKET_LABEL, ago, date, dateTime, keyState, slugify, CATEGORY_LABEL, STATE_LABEL, isPremiere, type State, type AccessKey, type Announcement, type Role, type Script, type Settings, type Ticket } from "../../lib/types";
import { Badge, Button, Card, CopyButton, Empty, Field, Loaded, Modal, Toggle, useTitle } from "../../components/ui";
import { useCovers } from "../../lib/covers";
import { RobloxAvatar, useAvatars } from "../../components/Roblox";
import { Thread } from "../../components/Thread";

// The server checks every action again; hiding tabs here is only for convenience.
const TABS = [
  ["stats", "Statistics", Statistics, false], ["tickets", "Tickets", Tickets, false],
  ["scripts", "Scripts", Scripts, true], ["users", "Users", Users, true], ["keys", "Keys", Keys, true], ["activity", "Activity", Activity, true],
  ["checkpoints", "Checkpoints", Checkpoints, true],
  ["announcements", "Announcements", Announcements, true], ["settings", "Settings", SiteSettings, true],
] as const;
const must = (error: { message: string } | null) => { if (error) throw new Error(error.message); };

export default function Admin() {
  const { tab = "stats" } = useParams();
  const { profile } = useApp();
  const tabs = TABS.filter((t) => !t[3] || profile!.role === "admin");
  const current = tabs.find((t) => t[0] === tab);
  useTitle("Admin");
  if (!current) return <Navigate to="/admin" replace />;
  const Tab = current[2];
  return (
    <>
      <h1 className="text-3xl font-bold">Admin panel</h1>
      <nav aria-label="Admin" className="panel my-6 flex flex-wrap gap-1 rounded-2xl p-2">
        {tabs.map(([id, label]) => <NavLink key={id} to={id === "stats" ? "/admin" : `/admin/${id}`} end className={({ isActive }) => `shrink-0 rounded-xl px-3.5 py-2 font-medium ${isActive ? "bg-brand/20" : "text-mute hover:text-ink"}`}>{label}</NavLink>)}
      </nav>
      <Tab />
    </>
  );
}

/** Fresh numbers every 20 seconds while the tab is open. */
function useEvery20s(...reload: (() => Promise<void>)[]) {
  const latest = useRef(reload);
  useEffect(() => { latest.current = reload; });
  useEffect(() => { const t = setInterval(() => { if (!document.hidden) latest.current.forEach((f) => void f()); }, 20_000); return () => clearInterval(t); }, []);
}

// ------------------------------------------------------------------ statistics
type Stats = { users: number; users_week: number; active_keys: number; loads: number; pending: number; tickets: number; keys_by_day: { day: string; n: number }[] };
function Statistics() {
  const load = useLoad(() => rpc<Stats>("admin_stats"));
  const scripts = useLoad(() => run<Script[]>(supabase.from("scripts").select().eq("status", "published").order("loads", { ascending: false }).order("name").limit(1000)));
  const covers = useCovers();
  const countries = useLoad(() => rpc<{ country: string; n: number }[]>("admin_countries"));
  useEvery20s(load.reload, scripts.reload, countries.reload);
  const list = scripts.data, top = Math.max(1, ...(list ?? []).map((t) => t.loads));
  return <Loaded load={load}>{(s) => {
    const facts: [string, number][] = [["Users", s.users], ["New this week", s.users_week], ["Active keys", s.active_keys], ["Script loads", s.loads], ["Open tickets", s.tickets]];
    const max = Math.max(1, ...s.keys_by_day.map((d) => d.n));
    return (
      <div className="space-y-5">
        <dl className="grid grid-cols-2 gap-3 sm:grid-cols-3">{facts.map(([k, v]) => <div key={k} className="panel flex flex-col-reverse rounded-2xl p-5"><dt className="text-sm text-mute">{k}</dt><dd className="font-display text-3xl font-bold">{v.toLocaleString("en-US")}</dd></div>)}</dl>
        <Card><h2 className="mb-1 text-lg font-semibold">Players by country</h2>{countries.data ? <WorldMap rows={countries.data} /> : <p className="text-mute">{countries.error || "Loading"}</p>}</Card>
        <div className="grid grid-cols-[minmax(0,1fr)] items-start gap-5 lg:grid-cols-[repeat(2,minmax(0,1fr))]">
          <Card><h2 className="mb-5 text-lg font-semibold">Keys generated, last 14 days</h2>
            <ol className="flex h-40 items-end gap-1.5">{s.keys_by_day.map((d) => (
              <li key={d.day} title={`${date(d.day)}: ${d.n}`} className="flex h-full flex-1 flex-col items-center justify-end gap-1"><span className="text-xs text-mute">{d.n || ""}</span><span className="w-full rounded-t bg-brand" style={{ height: `${(d.n / max) * 78}%`, minHeight: 2 }} /><span className="text-xs text-mute">{Number(d.day.slice(8))}</span></li>))}</ol></Card>
          <Card><h2 className="mb-5 text-lg font-semibold">Most loaded scripts</h2>
            {!list ? <p className="text-mute">{scripts.error || "Loading"}</p> : <ol className="space-y-4">{list.map((t, i) => (
              <li key={t.id} className="flex items-center gap-3">
                <span className="w-6 shrink-0 text-center font-semibold tabular-nums text-mute">{i + 1}</span><Picture src={covers[t.slug]} />
                <span className="min-w-0 flex-1"><span className="flex justify-between gap-3"><span className="font-medium leading-snug">{t.name}</span><span className="shrink-0 tabular-nums">{t.loads.toLocaleString("en-US")} <span className="text-mute max-sm:hidden">{t.loads === 1 ? "load" : "loads"}</span></span></span>
                  <span className="mt-1.5 block h-1.5 rounded bg-white/[0.07]"><span className="block h-full rounded bg-brand" style={{ width: `${(t.loads / top) * 100}%` }} /></span>
                  <span className="mt-1 block text-xs text-mute">{t.last_used_at ? `Last used ${ago(t.last_used_at)}` : "Not used since tracking started"}</span></span>
              </li>))}</ol>}</Card>
        </div>
      </div>);
  }}</Loaded>;
}

// ------------------------------------------------------------------ tickets
function Tickets() {
  const [all, setAll] = useState(false);
  const [open, setOpen] = useState<Ticket>();
  const load = useLoad(() => { const q = supabase.from("tickets").select().order("updated_at", { ascending: false }).limit(100); return run<Ticket[]>(all ? q : q.neq("status", "closed")); }, [all]);
  return <div className="space-y-4">
    <Card className="py-3!"><Toggle label="Show closed tickets" on={all} onChange={setAll} /></Card>
    <Loaded load={load}>{(list) => list.length === 0 ? <Empty title="No tickets" /> : <ul className="panel divide-y divide-line rounded-2xl">{list.map((t) => <li key={t.id}><button onClick={() => setOpen(t)} className="flex w-full items-center justify-between gap-4 p-5 text-left hover:bg-white/[0.03]"><span className="min-w-0"><span className="block break-words font-medium">{t.subject}</span><span className="text-sm text-mute">{TICKET_LABEL[t.category]}, {dateTime(t.updated_at)}</span></span><Badge tone={t.status}>{t.status}</Badge></button></li>)}</ul>}</Loaded>
    {open && <Thread ticket={open} onClose={() => { setOpen(undefined); void load.reload(); }} />}
  </div>;
}

// ------------------------------------------------------------------ scripts
type Source = { pc_code: string | null; pc_url: string | null; mobile_code: string | null; mobile_url: string | null };
type Draft = { id: string; name: string; slug: string; description: string; category: string; game_name: string; place_ids: string; universe_id: string; version: string; needs_key: boolean; status: string; state: State; release_at: string; pc_code: string; pc_url: string; mobile_code: string; mobile_url: string };
const NEW: Draft = { id: "", name: "", slug: "", description: "", category: "game", game_name: "", place_ids: "", universe_id: "", version: "1.0", needs_key: true, status: "published", state: "working", release_at: "", pc_code: "", pc_url: "", mobile_code: "", mobile_url: "" };

/** A moment as the browser's date field wants it, in the admin's own time. */
const local = (iso: string | null) => iso ? new Date(Date.parse(iso) - new Date(iso).getTimezoneOffset() * 6e4).toISOString().slice(0, 16) : "";
const Picture = ({ src }: { src?: string }) => <span className="h-12 w-[5.4rem] shrink-0 overflow-hidden rounded-lg bg-[#16203a]">{src && <img src={src} alt="" referrerPolicy="no-referrer" className="size-full object-cover" />}</span>;
function Scripts() {
  const covers = useCovers();
  const setState = (s: Script, state: State) => act(async () => { await rpc("admin_script_state", { p_id: s.id, p_state: state, p_release_at: s.release_at }); await load.reload(); }, `${s.name}: ${STATE_LABEL[state]}`);
  const load = useLoad(() => run<Script[]>(supabase.from("scripts").select().order("updated_at", { ascending: false }).limit(1000)));
  const [draft, setDraft] = useState<Draft>();
  const { act, busy } = useAction();
  const edit = (s: Script) => act(async () => {
    const src = await run<Source | null>(supabase.from("script_sources").select().eq("script_id", s.id).maybeSingle());
    setDraft({ ...NEW, ...s, place_ids: s.place_ids.join(", "), universe_id: s.universe_id ?? "", release_at: local(s.release_at), pc_code: src?.pc_code ?? "", pc_url: src?.pc_url ?? "", mobile_code: src?.mobile_code ?? "", mobile_url: src?.mobile_url ?? "" });
  });
  const remove = (s: Script) => confirm(`Delete "${s.name}"? This cannot be undone.`) && act(async () => { must((await supabase.from("scripts").delete().eq("id", s.id)).error); await load.reload(); }, "Script deleted");
  return <>
    <Button small className="mb-4" onClick={() => setDraft(NEW)}><Plus size={16} />Add script</Button>
    <Loaded load={load}>{(list) => list.length === 0 ? <Empty title="No scripts yet" /> : <ul className="panel divide-y divide-line rounded-2xl">{list.map((s) => (
      <li key={s.id} className="flex flex-wrap items-center justify-between gap-3 p-4 sm:p-5"><span className="flex min-w-0 items-center gap-4"><Picture src={covers[s.slug]} /><span className="min-w-0"><span className="font-medium">{s.name}</span> <span className="text-mute">v{s.version}</span> {s.status === "draft" && <Badge tone="draft">Draft</Badge>}{isPremiere(s) && <Badge tone="premiere">Premiere {dateTime(s.release_at!)}</Badge>}<span className="block text-sm text-mute">{s.game_name || CATEGORY_LABEL[s.category]}, {s.loads} {s.loads === 1 ? "load" : "loads"}, {s.last_used_at ? `last used ${ago(s.last_used_at)}` : "not used yet"}</span></span></span>
        <span className="flex flex-wrap items-center gap-2"><select aria-label={`Status of ${s.name}`} className="field w-36! py-2!" disabled={busy} value={s.state} onChange={(e) => setState(s, e.target.value as State)}>{Object.entries(STATE_LABEL).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select><Button kind="ghost" small busy={busy} onClick={() => edit(s)}>Edit</Button><Button kind="danger" small busy={busy} onClick={() => remove(s)}>Delete</Button></span></li>))}</ul>}</Loaded>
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
      <div className="sm:col-span-2"><Toggle label="Requires a key" on={f.needs_key} onChange={(needs_key) => setF({ ...f, needs_key })} /></div>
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
  const update = (u: UserRow, role: Role, banned: boolean) => act(async () => { await rpc("admin_update_user", { p_id: u.id, p_role: role, p_banned: banned }); await load.reload(); }, `${u.username} updated`);
  return <>
    <input type="search" aria-label="Search users" placeholder="Search by username or email" className="field mb-4" value={search} onChange={(e) => setSearch(e.target.value)} />
    <Loaded load={load}>{(list) => list.length === 0 ? <Empty title="No users found" /> : <ul className="panel divide-y divide-line rounded-2xl">{list.map((u) => {
      const self = u.id === profile!.id;
      return <li key={u.id} className="flex flex-wrap items-center gap-3 p-4 sm:p-5">
        <span className="mr-auto min-w-0"><span className="font-medium">{u.username}</span> {u.banned && <Badge tone="suspended">Suspended</Badge>}<span className="block break-all text-sm text-mute">{u.email} · joined {date(u.created_at)} · {u.points} points</span></span>
        {self ? <Badge tone={u.role}>{ROLE_LABEL[u.role]} (you)</Badge> : <>
          <select aria-label={`Rank of ${u.username}`} className="field w-36! py-2!" disabled={busy} value={u.role} onChange={(e) => update(u, e.target.value as Role, u.banned)}>{Object.entries(ROLE_LABEL).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select>
          <Button kind={u.banned ? "ghost" : "danger"} small busy={busy} onClick={() => update(u, u.role, !u.banned)}>{u.banned ? "Restore" : "Suspend"}</Button></>}
      </li>;
    })}</ul>}</Loaded>
  </>;
}

// ------------------------------------------------------------------ keys
type Device = { device: string; roblox_id: string | null; roblox_name: string | null; executor: string | null; last_seen: string | null };
type KeyRow = AccessKey & { owner: { username: string } | null; key_devices: Device[]; key_scripts: { device: string; loads: number; last_used: string; script: { name: string; slug: string; game_name: string } }[] };
const METHOD = { rank: "Rank, no checkpoints", admin: "Made by admin", free: "Free, before checkpoints" };

function Player({ k, d, avatars }: { k: KeyRow; d?: Device; avatars: Record<string, string> }) {
  const id = d?.roblox_id ?? k.roblox_id, name = d?.roblox_id ? d.roblox_name : k.roblox_name;
  return (
    <div className="flex items-center gap-3">
      <RobloxAvatar src={avatars[id ?? ""]} name={name} />
      <span className="min-w-0">
        {id ? <a href={`https://www.roblox.com/users/${id}/profile`} target="_blank" rel="noreferrer" className="block truncate font-medium hover:underline">{name ?? id}</a> : <span className="block font-medium text-mute">Player not known yet</span>}
        <span className="block truncate text-sm text-mute">{d?.executor ?? (d?.last_seen ? "Unknown executor" : "Not used in a game yet")}</span>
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
        <span className="h-10 w-[4.5rem] shrink-0 overflow-hidden rounded-lg bg-[#16203a]">{covers[x.script.slug] && <img src={covers[x.script.slug]} alt="" referrerPolicy="no-referrer" className="size-full object-cover" />}</span>
        <span><span className="block text-sm font-medium">{x.script.name}</span><span className="block text-xs text-mute">Started {x.loads === 1 ? "once" : `${x.loads} times`}, {x.loads === 1 ? "" : "last "}{ago(x.last_used)}</span></span>
      </li>))}
    </ul>
  );
}

function Keys() {
  const load = useLoad(() => run<KeyRow[]>(supabase.from("access_keys").select("*, owner:profiles!access_keys_user_id_fkey(username), key_devices(device, roblox_id, roblox_name, executor, last_seen), key_scripts(device, loads, last_used, script:scripts(name, slug, game_name))").order("created_at", { ascending: false }).limit(100) as never));
  const avatars = useAvatars((load.data ?? []).flatMap((k) => [k.roblox_id ?? [], ...k.key_devices.map((d) => d.roblox_id ?? [])].flat()));
  const covers = useCovers();
  const [find, setFind] = useState("");
  const { act, busy } = useAction();
  const [f, setF] = useState({ hours: 24, count: 1, username: "" });
  const [made, setMade] = useState<AccessKey[]>([]);
  const create = (e: FormEvent) => { e.preventDefault(); void act(async () => { setMade(await rpc<AccessKey[]>("admin_create_keys", { p_hours: f.hours, p_count: f.count, p_username: f.username })); await load.reload(); }, "Keys created"); };
  const revoke = (k: AccessKey) => act(async () => { await rpc("admin_revoke_key", { p_id: k.id }); await load.reload(); }, "Key revoked");
  const resetHwid = (k: AccessKey) => act(async () => { await rpc("admin_reset_hwid", { p_id: k.id }); await load.reload(); }, "HWID reset");
  const banHwid = (k: AccessKey) => confirm("Ban every device this key was used on? The key is revoked too.") && act(async () => { await rpc("admin_ban_hwid", { p_id: k.id }); await Promise.all([load.reload(), bans.reload()]); }, "Device banned");
  const bans = useLoad(() => run<{ device: string; created_at: string }[]>(supabase.from("banned_devices").select().order("created_at", { ascending: false }).limit(100)));
  const unban = (device: string) => act(async () => { must((await supabase.from("banned_devices").delete().eq("device", device)).error); await bans.reload(); }, "Device unbanned");
  return <div className="space-y-5">
    <Card><form onSubmit={create} className="grid items-end gap-4 sm:grid-cols-[7rem_7rem_1fr_auto]">
      <Field label="Length">{(id) => <select id={id} className="field" value={f.hours} onChange={(e) => setF({ ...f, hours: Number(e.target.value) })}><option value={24}>24h</option><option value={48}>48h</option></select>}</Field>
      <Field label="How many">{(id) => <input id={id} type="number" required min={1} max={50} className="field" value={f.count} onChange={(e) => setF({ ...f, count: Number(e.target.value) })} />}</Field>
      <Field label="Username (optional)">{(id) => <input id={id} className="field" placeholder="Leave empty for free keys" value={f.username} onChange={(e) => setF({ ...f, username: e.target.value })} />}</Field>
      <Button type="submit" busy={busy}>Generate</Button></form>
      {made.length > 0 && <div className="mt-5 border-t border-line pt-5"><pre className="mb-3 max-h-48 overflow-auto font-mono text-sm">{made.map((k) => k.key).join("\n")}</pre><CopyButton small text={made.map((k) => k.key).join("\n")} label="Copy all" /></div>}</Card>
    <Loaded load={load}>{(list) => {
      if (list.length === 0) return <Empty title="No keys yet" />;
      const text = find.trim().toLowerCase();
      const shown = list.filter((k) => !text || [k.key, k.roblox_name, k.owner?.username, k.method, ...k.key_devices.flatMap((d) => [d.roblox_name, d.executor]), ...k.key_scripts.flatMap((x) => [x.script.name, x.script.game_name])].some((v) => v?.toLowerCase().includes(text)));
      return <div className="space-y-4">
        <input type="search" aria-label="Search keys" placeholder="Search by player, game, key or executor" className="field" value={find} onChange={(e) => setFind(e.target.value)} />
        {shown.length === 0 ? <Empty title="Nothing found">Only the 100 newest keys are searched.</Empty> : <ul className="space-y-3">{shown.map((k) => {
          const state = keyState(k);
          return <li key={k.id} className="panel grid items-center gap-x-6 gap-y-4 p-4 sm:p-5 lg:grid-cols-[15rem_minmax(0,1fr)_auto]">
            <div className="space-y-3">{k.key_devices.length ? k.key_devices.map((d) => <Player key={d.device} k={k} d={d} avatars={avatars} />) : <Player k={k} avatars={avatars} />}</div>
            <div className="min-w-0 space-y-1.5">
              <div className="flex flex-wrap items-center gap-2"><code className="break-all font-mono text-sm">{k.key}</code><Badge tone={state}>{state}</Badge></div>
              <p className="flex items-center gap-2 text-sm">{k.method in SERVICE ? <><ServiceIcon id={k.method as Service} size={20} />{SERVICE[k.method as Service].name}</> : METHOD[k.method as keyof typeof METHOD]}{k.owner && <span className="text-mute">Account: {k.owner.username}</span>}</p>
              <p className="text-sm text-mute">Created {dateTime(k.created_at)}, {state === "active" ? "expires" : "valid until"} {dateTime(k.expires_at)}</p>
            </div>
            {k.key_scripts.length > 0 && <Used list={k.key_scripts} covers={covers} />}
            <div className="flex flex-wrap gap-2 lg:justify-end">{state === "active" && k.key_devices.length > 0 && <Button kind="ghost" small busy={busy} onClick={() => resetHwid(k)}>Reset HWID</Button>}{state === "active" && <Button kind="danger" small busy={busy} onClick={() => revoke(k)}>Revoke</Button>}{k.key_devices.length > 0 && <Button kind="danger" small busy={busy} onClick={() => banHwid(k)}>Ban HWID</Button>}</div>
          </li>;
        })}</ul>}
      </div>;
    }}</Loaded>
    {bans.data && bans.data.length > 0 && <Card><h2 className="mb-2 text-lg font-semibold">Banned devices</h2><ul className="divide-y divide-line">{bans.data.map((b) => <li key={b.device} className="flex items-center justify-between gap-3 py-2.5"><span><code className="font-mono text-sm">{b.device.slice(0, 16)}</code> <span className="text-sm text-mute">{date(b.created_at)}</span></span><Button kind="ghost" small busy={busy} onClick={() => unban(b.device)}>Unban</Button></li>)}</ul></Card>}
  </div>;
}

// ------------------------------------------------------------------ activity
type Use = { device: string; loads: number; last_used: string; script: { name: string; slug: string; game_name: string }; key: { key: string; roblox_id: string | null; roblox_name: string | null; key_devices: Device[] } };
function Activity() {
  const load = useLoad(() => run<Use[]>(supabase.from("key_scripts").select("device, loads, last_used, script:scripts(name, slug, game_name), key:access_keys(key, roblox_id, roblox_name, key_devices(device, roblox_id, roblox_name, executor, last_seen))").order("last_used", { ascending: false }).limit(100) as never));
  useEvery20s(load.reload);
  const covers = useCovers();
  const rows = (load.data ?? []).map((u) => { const d = u.key.key_devices.find((x) => x.device === u.device); return { ...u, id: d?.roblox_id ?? u.key.roblox_id, name: d?.roblox_name ?? u.key.roblox_name, executor: d?.executor }; });
  const avatars = useAvatars(rows.flatMap((r) => r.id ?? []));
  const [find, setFind] = useState("");
  const text = find.trim().toLowerCase();
  const shown = rows.filter((r) => !text || [r.name, r.executor, r.key.key, r.script.name, r.script.game_name].some((v) => v?.toLowerCase().includes(text)));
  return <Loaded load={load}>{() => rows.length === 0 ? <Empty title="No activity yet">Players appear here after they start a script.</Empty> : <div className="space-y-4">
    <input type="search" aria-label="Search activity" placeholder="Search by player, script or executor" className="field" value={find} onChange={(e) => setFind(e.target.value)} />
    {shown.length === 0 ? <Empty title="Nothing found" /> : <ul className="panel divide-y divide-line">{shown.map((r) => (
      <li key={r.key.key + r.device + r.script.slug} className="grid items-center gap-x-6 gap-y-3 p-4 sm:grid-cols-2 sm:p-5 lg:grid-cols-[1fr_1fr_9rem]">
        <span className="flex min-w-0 items-center gap-3"><RobloxAvatar src={avatars[r.id ?? ""]} name={r.name} /><span className="min-w-0">
          {r.id ? <a href={`https://www.roblox.com/users/${r.id}/profile`} target="_blank" rel="noreferrer" className="block truncate font-medium hover:underline">{r.name ?? r.id}</a> : <span className="block font-medium text-mute">Player not known</span>}
          <span className="block truncate text-sm text-mute">{r.executor ?? "Unknown executor"}</span></span></span>
        <span className="flex min-w-0 items-center gap-3"><Picture src={covers[r.script.slug]} /><span className="min-w-0"><span className="block truncate font-medium">{r.script.name}</span><span className="block text-sm text-mute">Started {r.loads === 1 ? "once" : `${r.loads} times`}</span></span></span>
        <time dateTime={r.last_used} title={dateTime(r.last_used)} className="text-sm text-mute lg:text-right">{ago(r.last_used)}<span className="block text-xs text-faint">{dateTime(r.last_used)}</span></time>
      </li>))}</ul>}
  </div>}</Loaded>;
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
  const save = (e: FormEvent) => {
    e.preventDefault();
    void act(async () => {
      const { site_url, discord_url, youtube_url, max_devices, streak_for_48h, daily_points, maintenance, block_vpn, block_adblock } = f;
      must((await supabase.from("site_settings").update({ site_url: site_url.replace(/\/+$/, ""), discord_url, youtube_url, max_devices, streak_for_48h, daily_points, maintenance, block_vpn, block_adblock }).eq("id", true)).error);
      if (newKey.trim()) { await rpc("admin_vpn_key", { p_key: newKey }); setNewKey(""); await vpnKey.reload(); }
      await reloadSettings();
    }, "Settings saved");
  };
  const url = (label: string, k: "site_url" | "discord_url" | "youtube_url", hint?: string) => <Field label={label} hint={hint}>{(id) => <input id={id} type="url" className="field" value={f[k]} onChange={(e) => setF({ ...f, [k]: e.target.value })} />}</Field>;
  const num = (label: string, k: "max_devices" | "daily_points", min: number, max: number) => <Field label={label}>{(id) => <input id={id} type="number" required min={min} max={max} className="field" value={f[k]} onChange={(e) => setF({ ...f, [k]: Number(e.target.value) })} />}</Field>;
  return <Card><form onSubmit={save} className="space-y-5">
    {url("Website address", "site_url", "“Get key” in the loader copies this address with /key added")}
    {url("Discord invite", "discord_url")}{url("YouTube channel", "youtube_url")}
    <div className="grid gap-4 sm:grid-cols-2">{num("Devices per key (HWID)", "max_devices", 1, 10)}{num("Daily points", "daily_points", 0, 1000)}</div>
    <Toggle label="Block VPN and proxy on Get key" hint="Visitors have to turn it off before a checkpoint opens" on={f.block_vpn} onChange={(block_vpn) => setF({ ...f, block_vpn })} />
    <Toggle label="Block ad blockers on Get key" hint="uBlock, AdBlock, Brave Shields and DNS blockers" on={f.block_adblock} onChange={(block_adblock) => setF({ ...f, block_adblock })} />
    {f.block_vpn && <Field label="proxycheck.io key (optional)" hint="Free account on proxycheck.io: 1,000 VPN checks a day instead of 100. Over the limit nobody is blocked">{(id) => <input id={id} type="password" autoComplete="off" className="field font-mono" placeholder={vpnKey.data ? "Saved. Type a new one to replace it" : "Not set"} value={newKey} onChange={(e) => setNewKey(e.target.value)} />}</Field>}
    <Toggle label="Maintenance mode" hint="Pauses every loader until you turn it off" on={f.maintenance} onChange={(maintenance) => setF({ ...f, maintenance })} />
    <Button type="submit" busy={busy}>Save settings</Button></form></Card>;
}

// ------------------------------------------------------------------ checkpoints (work.ink / lootlabs)
type Checkpoint = { id: string; position: number; provider: Service; url: string; link_id: string | null; enabled: boolean };
const EXAMPLE = { workink: "https://work.ink/…", lootlabs: "https://loot-link.com/s?…", linkvertise: "https://link-target.net/…" };
function Checkpoints() {
  const load = useLoad(async () => ({
    list: await run<Checkpoint[]>(supabase.from("checkpoints").select().order("position").order("created_at")),
    steps: await run<(Omit<Offer, "id"> & { provider: Service })[]>(supabase.from("checkpoint_services").select().order("provider", { ascending: false })),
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
    <Loaded load={load}>{({ list, config, steps: saved }) => { const noToken = (c: Checkpoint) => c.provider !== "workink" && !config[`${c.provider}_set`]; return (
      <div className="space-y-5">
        {!list.some((c) => c.enabled && !noToken(c)) && <p className="rounded-xl bg-warn/10 p-4 text-warn">No active checkpoints, so nobody can get a key. Add your first link below.</p>}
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
