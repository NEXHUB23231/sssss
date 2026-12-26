import { useEffect, useLayoutEffect, useRef, useState } from "react";
import { Link, NavLink, Outlet, useLocation, useNavigate } from "react-router-dom";
import { motion } from "framer-motion";
import { Menu, Search, X } from "lucide-react";
import { useApp, useLoad } from "../lib/state";
import { STATE_LABEL } from "../lib/types";
import { loadScripts } from "../pages/Home";
import { Cover } from "./ScriptCard";
import { useKeyLabel } from "../lib/keytime";
import { Avatar, LinkButton, Modal } from "./ui";

const LINKS = [["/", "Home"], ["/scripts", "Scripts"], ["/shop", "Shop"], ["/requests", "Vote"], ["/executors", "Executors"], ["/how-it-works", "How it works"], ["/community", "Community"]];

/** Finds a script from any page. */
function GlobalSearch({ onDone }: { onDone: () => void }) {
  const [text, setText] = useState(""), [at, setAt] = useState(0);
  const { data } = useLoad(loadScripts);
  const go = useNavigate(), box = useRef<HTMLInputElement>(null);
  const words = text.toLowerCase().split(/\s+/).filter(Boolean);
  const hits = (data ?? []).filter((s) => words.every((w) => `${s.name} ${s.game_name}`.toLowerCase().includes(w))).slice(0, 6);
  useEffect(() => box.current?.focus(), []);
  const pick = (slug?: string) => { go(slug ? `/scripts/${slug}` : `/scripts?q=${encodeURIComponent(text)}`); onDone(); };
  return (
    <div className="relative">
      <Search size={18} aria-hidden="true" className="pointer-events-none absolute left-4 top-3.5 text-mute" />
      <input ref={box} type="search" role="combobox" aria-expanded aria-controls="search-hits" aria-label="Search games" placeholder="Search games" className="field pl-11!" value={text}
        onChange={(e) => { setText(e.target.value); setAt(0); }}
        onKeyDown={(e) => { if (e.key === "ArrowDown" || e.key === "ArrowUp") { e.preventDefault(); setAt((n) => (n + (e.key === "ArrowDown" ? 1 : -1) + hits.length) % Math.max(hits.length, 1)); } else if (e.key === "Enter") pick(hits[at]?.slug); }} />
      {data && <ul id="search-hits" role="listbox" className="mt-3">
        {hits.length === 0 ? <li className="p-4 text-mute">No script for this yet. <Link to="/requests" className="text-link" onClick={onDone}>Vote for the game</Link></li>
          : hits.map((s, i) => <li key={s.id} role="option" aria-selected={i === at}><button type="button" tabIndex={-1} onMouseDown={(e) => e.preventDefault()} onMouseEnter={() => setAt(i)} onClick={() => pick(s.slug)} className={`flex w-full items-center gap-3 rounded-xl p-2 text-left ${i === at ? "bg-white/10" : ""}`}><span className="w-20 shrink-0"><Cover script={s} className="rounded-lg text-[0px]" /></span><span className="min-w-0"><span className="block truncate font-medium">{s.name}</span><span className="text-sm text-mute">{STATE_LABEL[s.state]}</span></span></button></li>)}</ul>}
    </div>
  );
}

function Navbar() {
  const [find, setFind] = useState(false);
  const { session, profile, unread, settings } = useApp();
  const keyLabel = useKeyLabel(settings?.key_grace_hours ?? 24);
  const [open, setOpen] = useState(false);
  const { pathname } = useLocation();
  useEffect(() => setOpen(false), [pathname]);

  const links = (wide: boolean) => LINKS.map(([to, label]) => (
    <NavLink key={to} to={to} end={to === "/"}
      className={({ isActive }) => `relative flex min-h-10 items-center rounded-full font-medium transition-colors whitespace-nowrap hover:text-ink lg:px-2.5 xl:px-3.5 ${isActive ? "text-ink" : "text-mute"}`}>{({ isActive }) => <>{wide && isActive && <motion.span layoutId="nav" aria-hidden="true" className="absolute inset-0 rounded-full bg-white/12" transition={{ type: "spring", stiffness: 420, damping: 34 }} />}<span className="relative">{label}</span></>}</NavLink>
  ));
  return (
    <header className="sticky top-0 z-40 border-b border-white/5 bg-bg/75 backdrop-blur-xl">
      <div className="mx-auto flex h-18 max-w-6xl items-center gap-4 px-5">
        <Link to="/" aria-label="NEXUS SCRIPTS home" className="shrink-0"><img src="/logo.png" alt="" width={1598} height={298} className="h-6 w-auto max-[400px]:h-5 sm:h-7" /></Link>
        <nav aria-label="Main" className="mx-auto hidden lg:flex xl:gap-1">{links(true)}</nav>
        <div className="flex items-center gap-2 max-lg:ml-auto">
          <button type="button" aria-label="Search" onClick={() => setFind(true)} className="grid size-10 shrink-0 place-items-center rounded-full border border-line2 text-mute hover:text-ink max-[400px]:hidden"><Search size={18} /></button>
          <LinkButton to="/key" small className="tabular-nums max-[360px]:hidden">{keyLabel}</LinkButton>
          {session && profile ? (
            <Link to="/account" aria-label={`Account${unread ? `, ${unread} unread` : ""}`} className="relative">
              <Avatar name={profile.username} url={profile.avatar_url} size={40} />
              {unread > 0 && <span className="absolute -right-1 -top-1 grid h-5 min-w-5 place-items-center rounded-full bg-bad px-1 text-xs font-bold text-black">{Math.min(unread, 99)}</span>}
            </Link>
          ) : <LinkButton to="/account" kind="ghost" small className="max-lg:hidden">Sign in</LinkButton>}
          <button type="button" className="grid size-10 place-items-center lg:hidden" aria-expanded={open} aria-label="Menu" onClick={() => setOpen(!open)}>{open ? <X /> : <Menu />}</button>
        </div>
      </div>
      {open && <nav aria-label="Mobile" className="page-in flex flex-col border-t border-line px-5 py-3 lg:hidden">{links(false)}{!session && <Link to="/account" className="flex min-h-11 items-center font-medium text-mute">Sign in</Link>}</nav>}
      {find && <Modal title="Search games" onClose={() => setFind(false)}><GlobalSearch onDone={() => setFind(false)} /></Modal>}
    </header>
  );
}

function Footer() {
  const { settings } = useApp();
  return (
    <footer className="mt-24 border-t border-line bg-black/20 text-mute"><div className="mx-auto max-w-6xl px-5 py-12">
      <div className="grid gap-10 sm:grid-cols-[1.6fr_1fr_1fr]">
        <div><img src="/logo.png" alt="NEXUS HUB" className="h-8 w-auto" /><p className="mt-5 max-w-sm">Scripts for Roblox games, one loader and one key.</p></div>
        <nav aria-label="Website"><p className="mb-3 font-semibold text-ink">Website</p><ul className="space-y-2">{[...LINKS.slice(1), ["/key", "Get key"]].map(([to, label]) => <li key={to}><Link className="hover:text-ink" to={to}>{label}</Link></li>)}</ul></nav>
        <nav aria-label="Help"><p className="mb-3 font-semibold text-ink">Help</p><ul className="space-y-2">
          <li><Link className="hover:text-ink" to="/account/support">Support</Link></li><li><Link className="hover:text-ink" to="/account">Your account</Link></li>
          {settings?.discord_url && <li><a className="hover:text-ink" href={settings.discord_url} target="_blank" rel="noreferrer">Discord</a></li>}
          {settings?.youtube_url && <li><a className="hover:text-ink" href={settings.youtube_url} target="_blank" rel="noreferrer">YouTube</a></li>}</ul></nav>
      </div>
      <p className="mt-10 border-t border-line pt-6 text-sm">NEXUS SCRIPTS is an independent project and is not affiliated with Roblox Corporation. Using scripts can break the Roblox Terms of Use, so your account may be at risk.</p>
    </div></footer>
  );
}

export function Layout() {
  const { settings } = useApp();
  const { pathname } = useLocation();
  const section = pathname.split("/")[1];
  const page = section === "scripts" ? pathname : section;
  useLayoutEffect(() => { window.scrollTo({ top: 0, behavior: "instant" }); }, [page]);
  return (
    <>
      <div aria-hidden="true" className="aurora"><i /><i /></div>
      <div aria-hidden="true" className="glow" data-full={section === ""} />
      <Navbar />
      {settings?.maintenance && <p className="mx-auto mt-6 max-w-6xl px-5 text-center text-warn">Maintenance in progress. Loaders are paused for now.</p>}
      <main className="mx-auto min-h-[70dvh] max-w-6xl px-5 pt-10 sm:pt-14"><div key={page} className="page-in"><Outlet /></div></main>
      <Footer />
    </>
  );
}
