import { useEffect, useState } from "react";
import { Link, NavLink, Outlet, useLocation } from "react-router-dom";
import { Menu, X } from "lucide-react";
import { useApp } from "../lib/state";
import { useKeyLabel } from "../lib/keytime";
import { Avatar, LinkButton } from "./ui";

const LINKS = [["/", "Home"], ["/scripts", "Scripts"], ["/executors", "Executors"], ["/how-it-works", "How it works"], ["/community", "Community"]];

function Navbar() {
  const { session, profile, unread, settings } = useApp();
  const keyLabel = useKeyLabel(settings?.key_grace_hours ?? 24);
  const [open, setOpen] = useState(false);
  const { pathname } = useLocation();
  useEffect(() => setOpen(false), [pathname]);

  const links = LINKS.map(([to, label]) => (
    <NavLink key={to} to={to} end={to === "/"}
      className={({ isActive }) => `flex min-h-10 items-center rounded-full font-medium transition-colors whitespace-nowrap hover:text-ink lg:px-4 ${isActive ? "text-ink lg:bg-white/10" : "text-mute"}`}>{label}</NavLink>
  ));
  return (
    <header className="sticky top-0 z-40 border-b border-white/5 bg-bg/75 backdrop-blur-xl">
      <div className="mx-auto flex h-18 max-w-6xl items-center gap-4 px-5">
        <Link to="/" aria-label="NEXUS SCRIPTS home" className="shrink-0"><img src="/logo.png" alt="" width={1598} height={298} className="h-6 w-auto max-[400px]:h-5 sm:h-7" /></Link>
        <nav aria-label="Main" className="mx-auto hidden gap-1 lg:flex">{links}</nav>
        <div className="flex items-center gap-2 max-lg:ml-auto">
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
      {open && <nav aria-label="Mobile" className="flex flex-col border-t border-line px-5 py-3 lg:hidden">{links}{!session && <Link to="/account" className="flex min-h-11 items-center font-medium text-mute">Sign in</Link>}</nav>}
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
  useEffect(() => { window.scrollTo(0, 0); }, [section]);
  return (
    <>
      <div aria-hidden="true" className="glow" data-full={section === ""} />
      <Navbar />
      {settings?.maintenance && <p className="mx-auto mt-6 max-w-6xl px-5 text-center text-warn">Maintenance in progress. Loaders are paused for now.</p>}
      <main className="mx-auto min-h-[70dvh] max-w-6xl px-5 pt-10 sm:pt-14"><Outlet /></main>
      <Footer />
    </>
  );
}
