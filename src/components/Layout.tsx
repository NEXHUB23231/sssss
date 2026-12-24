import { useEffect, useState } from "react";
import { Link, NavLink, Outlet, useLocation } from "react-router-dom";
import { Menu, X } from "lucide-react";
import { useApp } from "../lib/state";
import { Avatar, LinkButton } from "./ui";

const LINKS = [["/", "Home"], ["/scripts", "Scripts"], ["/how-it-works", "How it works"], ["/community", "Community"]];

function Navbar() {
  const { session, profile, unread } = useApp();
  const [open, setOpen] = useState(false);
  const { pathname } = useLocation();
  useEffect(() => setOpen(false), [pathname]);

  const links = LINKS.map(([to, label]) => (
    <NavLink key={to} to={to} end={to === "/"}
      className={({ isActive }) => `flex min-h-10 items-center rounded-full font-medium transition-colors hover:text-ink md:px-4 ${isActive ? "text-ink md:bg-white/10" : "text-mute"}`}>{label}</NavLink>
  ));
  return (
    <header className="sticky top-0 z-40 border-b border-white/5 bg-bg/75 backdrop-blur-xl">
      <div className="mx-auto flex h-18 max-w-6xl items-center gap-4 px-5">
        <Link to="/" aria-label="NEXUS SCRIPTS home" className="shrink-0"><img src="/logo.png" alt="" width={1598} height={298} className="h-6 w-auto max-[400px]:h-5 sm:h-7" /></Link>
        <nav aria-label="Main" className="mx-auto hidden gap-1 md:flex">{links}</nav>
        <div className="flex items-center gap-2 max-md:ml-auto">
          <LinkButton to="/key" small className="max-[360px]:hidden">Get key</LinkButton>
          {session && profile ? (
            <Link to="/account" aria-label={`Account${unread ? `, ${unread} unread` : ""}`} className="relative">
              <Avatar name={profile.username} url={profile.avatar_url} size={40} />
              {unread > 0 && <span className="absolute -right-1 -top-1 grid h-5 min-w-5 place-items-center rounded-full bg-bad px-1 text-xs font-bold text-black">{Math.min(unread, 99)}</span>}
            </Link>
          ) : <LinkButton to="/account" kind="ghost" small className="max-md:hidden">Sign in</LinkButton>}
          <button type="button" className="grid size-10 place-items-center md:hidden" aria-expanded={open} aria-label="Menu" onClick={() => setOpen(!open)}>{open ? <X /> : <Menu />}</button>
        </div>
      </div>
      {open && <nav aria-label="Mobile" className="flex flex-col border-t border-line px-5 py-3 md:hidden">{links}{!session && <Link to="/account" className="flex min-h-11 items-center font-medium text-mute">Sign in</Link>}</nav>}
    </header>
  );
}

function Footer() {
  const { settings } = useApp();
  return (
    <footer className="mt-24 border-t border-line text-sm text-mute"><div className="mx-auto max-w-6xl px-5 py-10">
      <img src="/logo.png" alt="NEXUS HUB" className="mb-6 h-8 w-auto opacity-90" />
      <div className="flex flex-wrap items-center justify-between gap-6">
      <p className="max-w-md">NEXUS SCRIPTS is an independent project and is not affiliated with Roblox Corporation. Using scripts can break the Roblox Terms of Use, so your account may be at risk.</p>
      <nav aria-label="Footer" className="flex flex-wrap gap-5">
        <Link className="hover:text-ink" to="/scripts">Scripts</Link>
        <Link className="hover:text-ink" to="/submit">Submit script</Link>
        <Link className="hover:text-ink" to="/account/support">Support</Link>
        {settings?.discord_url && <a className="hover:text-ink" href={settings.discord_url} target="_blank" rel="noreferrer">Discord</a>}
        {settings?.youtube_url && <a className="hover:text-ink" href={settings.youtube_url} target="_blank" rel="noreferrer">YouTube</a>}
      </nav>
      </div>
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
