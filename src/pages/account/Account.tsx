import { useEffect, useState, type ChangeEvent, type FormEvent } from "react";
import { Link, NavLink, Navigate, useParams } from "react-router-dom";
import { Bell, Gift, LayoutDashboard, LifeBuoy, LogOut, Palette, Shield, ShieldCheck, User } from "lucide-react";
import { rpc, run, supabase } from "../../lib/supabase";
import { useAction, useApp, useLoad } from "../../lib/state";
import { ROLE_LABEL, TICKET_LABEL, date, dateTime, keyState, type Announcement, type Notification, type Ticket } from "../../lib/types";
import { Avatar, Badge, Button, Card, Empty, Field, LinkButton, Loaded, Toggle, buttonClass, useTitle } from "../../components/ui";
import { Thread } from "../../components/Thread";
import { ActiveKey, KeyChecker, loadKeys } from "../Key";
import { Password } from "../Auth";

const TABS = [
  ["overview", "Overview", LayoutDashboard, Overview], ["profile", "Profile", User, ProfileTab], ["notifications", "Notifications", Bell, Notifications],
  ["support", "Support", LifeBuoy, Support], ["security", "Security", Shield, Security], ["appearance", "Appearance", Palette, Appearance],
] as const;

type SessionRow = { id: string; created_at: string; last_active: string; user_agent: string | null; is_current: boolean };
const loadSessions = () => rpc<SessionRow[]>("my_sessions");
const must = (error: { message: string } | null) => { if (error) throw new Error(error.message); };

export default function Account() {
  const { tab = "overview" } = useParams();
  const { profile, unread } = useApp();
  const current = TABS.find((t) => t[0] === tab);
  useTitle(current?.[1] ?? "Account");
  if (!current) return <Navigate to="/account" replace />;
  const Tab = current[3];
  const staff = profile!.role === "admin" || profile!.role === "moderator";
  const item = "flex min-w-0 items-center gap-2.5 rounded-xl px-3 py-2.5 font-medium transition-colors";
  return (
    <div className="grid items-start gap-6 lg:grid-cols-[15rem_1fr]">
      <nav aria-label="Account" className="panel grid grid-cols-2 gap-1 rounded-2xl p-2 sm:grid-cols-4 lg:sticky lg:top-24 lg:grid-cols-1">
        {TABS.map(([id, label, Icon]) => (
          <NavLink key={id} to={id === "overview" ? "/account" : `/account/${id}`} end className={({ isActive }) => `${item} ${isActive ? "bg-brand/20 text-ink" : "text-mute hover:text-ink"}`}>
            <Icon size={18} className="shrink-0" />{label}{id === "notifications" && unread > 0 && <span className="ml-auto rounded-xl bg-bad px-1.5 text-xs font-bold text-black">{unread}</span>}
          </NavLink>
        ))}
        {staff && <Link to="/admin" className={`${item} text-link hover:bg-brand/10`}><ShieldCheck size={18} />Admin panel</Link>}
        <button onClick={() => supabase.auth.signOut({ scope: "local" })} className={`${item} text-mute hover:text-bad`}><LogOut size={18} />Sign out</button>
      </nav>
      <div key={tab} className="page-in min-w-0"><h1 className="mb-6 text-3xl font-bold">{current[1]}</h1><Tab /></div>
    </div>
  );
}

function Overview() {
  const { profile, refresh } = useApp();
  const me = profile!;
  const { act, busy } = useAction();
  const load = useLoad(async () => {
    const [keys, sessions, activity] = await Promise.all([
      loadKeys(me.id), loadSessions(),
      run<{ id: number; detail: string; created_at: string }[]>(supabase.from("activity").select().order("created_at", { ascending: false }).limit(10)),
    ]);
    return { keys, sessions, activity };
  }, [me.id]);
  const claimed = me.last_daily === new Date().toISOString().slice(0, 10);
  const claim = () => act(async () => { await rpc("claim_daily"); await Promise.all([refresh(), load.reload()]); }, "Daily reward claimed");
  return (
    <div className="space-y-5">
      <Card className="flex flex-wrap items-center gap-5">
        <Avatar name={me.username} url={me.avatar_url} size={68} />
        <div className="mr-auto min-w-0"><p className="break-all font-display text-2xl font-bold">{me.username}</p><p className="mt-1 flex items-center gap-2 text-mute"><Badge tone={me.role}>{ROLE_LABEL[me.role]}</Badge>Joined {date(me.created_at)}</p></div>
        <Button small busy={busy} disabled={claimed} onClick={claim}><Gift size={16} />{claimed ? "Claimed today" : "Claim daily reward"}</Button>
      </Card>
      <Loaded load={load}>{({ keys, sessions, activity }) => {
        const active = keys.find((k) => keyState(k) === "active");
        const facts: [string, string | number][] = [["Points", me.points.toLocaleString("en-US")], ["Day streak", me.streak], ["Active sessions", sessions.length]];
        return <>
          <dl className="panel grid grid-cols-3 rounded-2xl">{facts.map(([k, v], i) => <div key={k} className={`flex flex-col-reverse p-4 sm:p-5 ${i ? "border-l border-line" : ""}`}><dt className="text-sm text-mute">{k}</dt><dd className="font-display text-2xl font-bold">{v}</dd></div>)}</dl>
          <Card>
            <h2 className="mb-4 text-lg font-semibold">Your key</h2>
            {active ? <ActiveKey k={active} onExpire={load.reload} />
              : <div className="flex flex-wrap items-center justify-between gap-4"><div className="min-w-0"><p className="text-mute">{keys[0] ? keyState(keys[0]) === "expired" ? "Your key expired. Renew it before it is deleted and keep the same one." : "Your last key was revoked." : "You have no key yet."}</p>{keys[0] && keyState(keys[0]) === "expired" && <code className="mt-1 block font-mono text-sm [overflow-wrap:anywhere]">{keys[0].key}</code>}</div>
                {keys[0] && keyState(keys[0]) === "expired" ? <Link to="/key" state={{ renew: keys[0].key }} className={buttonClass("main", true)}>Renew key</Link> : <LinkButton to="/key" small>Get key</LinkButton>}</div>}
            {keys.length > 1 && <ul className="mt-6 divide-y divide-line border-t border-line pt-2">{keys.filter((k) => k !== active && (active || k !== keys[0])).map((k) => { const state = keyState(k); return (
              <li key={k.id} className="flex flex-wrap items-center gap-x-4 gap-y-2 py-3"><span className="mr-auto min-w-0"><code className="block font-mono text-sm [overflow-wrap:anywhere]">{k.key}</code><span className="text-sm text-mute">{k.hours === 0 ? "Lifetime" : `${state === "active" ? "Works until" : "Worked until"} ${dateTime(k.expires_at)}`}</span></span><Badge tone={state}>{state}</Badge>
                {state === "expired" && !active && <Link to="/key" state={{ renew: k.key }} className={buttonClass("ghost", true)}>Renew key</Link>}</li>); })}</ul>}
            <details className="mt-5 border-t border-line pt-4"><summary className="min-h-8 text-sm text-mute hover:text-ink">Add a key you got from us</summary><div className="mt-3"><KeyChecker onAttached={load.reload} /></div></details>
          </Card>
          <Card><h2 className="mb-2 text-lg font-semibold">Recent activity</h2>
            <ul className="divide-y divide-line">{activity.map((a) => <li key={a.id} className="flex justify-between gap-4 py-2.5"><span className="min-w-0 break-words">{a.detail}</span><time className="shrink-0 text-sm text-mute">{dateTime(a.created_at)}</time></li>)}</ul>
          </Card>
        </>;
      }}</Loaded>
    </div>
  );
}

function ProfileTab() {
  const { profile, session, refresh } = useApp();
  const me = profile!;
  const { act, busy } = useAction();
  const [username, setUsername] = useState(me.username), [bio, setBio] = useState(me.bio), [email, setEmail] = useState(session!.user.email ?? "");
  const save = (e: FormEvent) => { e.preventDefault(); void act(async () => { await rpc("update_profile", { p_username: username, p_bio: bio }); await refresh(); }, "Profile saved"); };
  const saveEmail = (e: FormEvent) => { e.preventDefault(); void act(async () => must((await supabase.auth.updateUser({ email }, { emailRedirectTo: `${location.origin}/account` })).error), "Check your inbox to confirm the change"); };
  const setAvatar = async (avatar_url: string | null) => { must((await supabase.from("profiles").update({ avatar_url }).eq("id", me.id)).error); await refresh(); };
  const upload = (e: ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    e.target.value = "";
    if (!file) return;
    void act(async () => {
      if (!["image/png", "image/jpeg", "image/webp"].includes(file.type)) throw new Error("Use a PNG, JPG or WebP image");
      if (file.size > 2 * 1024 * 1024) throw new Error("The image must be under 2 MB");
      const bucket = supabase.storage.from("avatars"), path = `${me.id}/avatar`;
      must((await bucket.upload(path, file, { upsert: true, contentType: file.type })).error);
      await setAvatar(`${bucket.getPublicUrl(path).data.publicUrl}?v=${Date.now()}`);
    }, "Avatar updated");
  };
  return (
    <div className="space-y-5">
      <Card className="flex flex-wrap items-center gap-5">
        <Avatar name={me.username} url={me.avatar_url} size={80} />
        <div><p className="mb-3 text-mute">PNG, JPG or WebP, up to 2 MB</p><div className="flex gap-2">
          <label className="inline-flex cursor-pointer items-center rounded-xl border border-line bg-white/[0.04] px-3.5 py-2 font-display text-sm font-semibold focus-within:border-brand hover:border-brand/50">Upload avatar<input type="file" accept="image/png,image/jpeg,image/webp" className="sr-only" disabled={busy} onChange={upload} /></label>
          {me.avatar_url && <Button kind="ghost" small busy={busy} onClick={() => act(() => setAvatar(null), "Avatar removed")}>Remove</Button>}</div></div>
      </Card>
      <Card><form onSubmit={save} className="space-y-4">
        <Field label="Username">{(id) => <input id={id} required pattern="[A-Za-z0-9_]{3,20}" className="field" value={username} onChange={(e) => setUsername(e.target.value)} />}</Field>
        <Field label="Bio" hint={`${bio.length} of 200`}>{(id) => <textarea id={id} maxLength={200} rows={3} className="field" value={bio} onChange={(e) => setBio(e.target.value)} />}</Field>
        <Button type="submit" small busy={busy}>Save profile</Button></form></Card>
      <Card><form onSubmit={saveEmail} className="space-y-4">
        <Field label="Email">{(id) => <input id={id} type="email" required className="field" value={email} onChange={(e) => setEmail(e.target.value)} />}</Field>
        <Button type="submit" small busy={busy} disabled={email === session!.user.email}>Change email</Button></form></Card>
    </div>
  );
}

function Notifications() {
  const { profile, refresh } = useApp();
  const [seen] = useState(profile!.announcements_seen_at);
  const load = useLoad(async () => {
    const [mine, news] = await Promise.all([
      run<Notification[]>(supabase.from("notifications").select().order("created_at", { ascending: false }).limit(50)),
      run<Announcement[]>(supabase.from("announcements").select().order("created_at", { ascending: false }).limit(20)),
    ]);
    return [...mine.map((n) => ({ ...n, fresh: !n.read_at })), ...news.map((n) => ({ ...n, fresh: n.created_at > seen }))].sort((a, b) => b.created_at.localeCompare(a.created_at));
  });
  const loaded = Boolean(load.data);
  // opening the tab marks everything as read; the "New" labels stay until you leave
  useEffect(() => { if (loaded) void rpc("mark_notifications_read").then(refresh, () => {}); }, [loaded, refresh]);
  return <Loaded load={load}>{(list) => list.length === 0 ? <Empty title="No notifications yet">Support replies and announcements land here.</Empty> : (
    <ul className="panel divide-y divide-line rounded-2xl">{list.map((n) => (
      <li key={n.id} className="p-5"><div className="flex items-start justify-between gap-4"><p className="font-semibold">{n.title} {n.fresh && <Badge tone="vip">New</Badge>}</p><time className="shrink-0 text-sm text-mute">{dateTime(n.created_at)}</time></div>{n.body && <p className="mt-1 whitespace-pre-wrap break-words text-mute">{n.body}</p>}</li>))}</ul>)}</Loaded>;
}

function Support() {
  const { session } = useApp();
  const { act, busy } = useAction();
  const [form, setForm] = useState({ category: "script", subject: "", body: "" });
  const [open, setOpen] = useState<Ticket>();
  const load = useLoad(() => run<Ticket[]>(supabase.from("tickets").select().eq("user_id", session!.user.id).order("updated_at", { ascending: false })));
  const send = async (e: FormEvent) => {
    e.preventDefault();
    if (await act(() => rpc("create_ticket", { p_category: form.category, p_subject: form.subject, p_body: form.body }), "Ticket sent")) { setForm({ category: "script", subject: "", body: "" }); void load.reload(); }
  };
  return (
    <div className="space-y-5">
      <Card><form onSubmit={send} className="space-y-4">
        <Field label="What is it about?">{(id) => <select id={id} className="field" value={form.category} onChange={(e) => setForm({ ...form, category: e.target.value })}>{Object.entries(TICKET_LABEL).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select>}</Field>
        <Field label="Subject">{(id) => <input id={id} required minLength={3} maxLength={120} className="field" value={form.subject} onChange={(e) => setForm({ ...form, subject: e.target.value })} />}</Field>
        <Field label="Message" hint="For a script problem, add the game, your executor and the error text.">{(id) => <textarea id={id} required maxLength={4000} rows={4} className="field" value={form.body} onChange={(e) => setForm({ ...form, body: e.target.value })} />}</Field>
        <Button type="submit" small busy={busy}>Send ticket</Button></form></Card>
      <Loaded load={load}>{(list) => list.length === 0 ? null : (
        <ul className="panel divide-y divide-line rounded-2xl">{list.map((t) => <li key={t.id}><button onClick={() => setOpen(t)} className="flex w-full items-center justify-between gap-4 p-5 text-left hover:bg-white/[0.03]"><span className="min-w-0"><span className="block break-words font-medium">{t.subject}</span><span className="text-sm text-mute">{TICKET_LABEL[t.category]}, {dateTime(t.updated_at)}</span></span><Badge tone={t.status}>{t.status}</Badge></button></li>)}</ul>)}</Loaded>
      {open && <Thread ticket={open} onClose={() => { setOpen(undefined); void load.reload(); }} />}
    </div>
  );
}

const device = (ua: string | null) => {
  if (!ua) return "Unknown device";
  const os = /iPhone|iPad/.test(ua) ? "iOS" : /Android/.test(ua) ? "Android" : /Windows/.test(ua) ? "Windows" : /Mac OS/.test(ua) ? "macOS" : /Linux/.test(ua) ? "Linux" : "";
  const app = /Edg\//.test(ua) ? "Edge" : /OPR\//.test(ua) ? "Opera" : /Firefox\//.test(ua) ? "Firefox" : /Chrome\//.test(ua) ? "Chrome" : /Safari\//.test(ua) ? "Safari" : "";
  return [app, os].filter(Boolean).join(" on ") || ua.slice(0, 40);
};

function Security() {
  const { session } = useApp();
  const { act, busy } = useAction();
  const [old, setOld] = useState(""), [fresh, setFresh] = useState("");
  const load = useLoad(loadSessions);
  const change = async (e: FormEvent) => {
    e.preventDefault();
    const ok = await act(async () => {
      const { error } = await supabase.auth.signInWithPassword({ email: session!.user.email!, password: old });
      if (error) throw new Error("The current password is not correct");
      must((await supabase.auth.updateUser({ password: fresh })).error);
      must((await supabase.auth.signOut({ scope: "others" })).error);
      await load.reload();
    }, "Password changed. Other devices were signed out.");
    if (ok) { setOld(""); setFresh(""); }
  };
  const signOutOthers = () => act(async () => { must((await supabase.auth.signOut({ scope: "others" })).error); await load.reload(); }, "Other sessions signed out");
  return (
    <div className="space-y-5">
      <Card><form onSubmit={change} className="space-y-4"><h2 className="text-lg font-semibold">Change password</h2><Password label="Current password" value={old} onChange={setOld} /><Password label="New password" value={fresh} onChange={setFresh} fresh /><Button type="submit" small busy={busy}>Change password</Button></form></Card>
      <Loaded load={load}>{(list) => (
        <Card><div className="mb-3 flex flex-wrap items-center justify-between gap-3"><h2 className="text-lg font-semibold">Active sessions</h2>{list.length > 1 && <Button kind="danger" small busy={busy} onClick={signOutOthers}>Sign out other sessions</Button>}</div>
          <ul className="divide-y divide-line">{list.map((s) => <li key={s.id} className="flex items-center justify-between gap-4 py-3"><span><span className="block font-medium">{device(s.user_agent)}</span><span className="text-sm text-mute">Last active {dateTime(s.last_active ?? s.created_at)}</span></span>{s.is_current && <Badge tone="active">This device</Badge>}</li>)}</ul></Card>)}</Loaded>
    </div>
  );
}

function Appearance() {
  const { profile, refresh } = useApp();
  const me = profile!;
  const { act } = useAction();
  const save = (patch: { compact: boolean }) => act(async () => { must((await supabase.from("profiles").update(patch).eq("id", me.id)).error); await refresh(); });
  return (
    <div className="space-y-5">
      <Card><Toggle label="Compact layout" hint="Smaller text and spacing" on={me.compact} onChange={(compact) => save({ compact })} /></Card>
    </div>
  );
}
