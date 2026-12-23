import { useEffect, useState } from "react";
import { Link, NavLink, Outlet, useLocation } from "react-router-dom";
import { motion } from "framer-motion";
import { KeyRound, Menu, X } from "lucide-react";
import { useApp } from "../lib/state";
import { Avatar, LinkButton } from "./ui";

export const Mark = ({ size = 34 }: { size?: number }) => (
  <img src="/mark-256.png" alt="" width={size} height={size} className="drop-shadow-[0_2px_10px_rgba(80,120,255,0.35)]" />
);

const LINKS = [["/", "Home"], ["/scripts", "Scripts"], ["/how-it-works", "How it works"], ["/community", "Community"]];

function Navbar() {
  const { session, profile, unread } = useApp();
  const [open, setOpen] = useState(false);
  const { pathname } = useLocation();
  useEffect(() => setOpen(false), [pathname]);

  const links = LINKS.map(([to, label]) => (
    <NavLink key={to} to={to} end={to === "/"}
      className={({ isActive }) => `relative rounded-lg px-3 py-2 font-medium transition-colors hover:text-ink ${isActive ? "text-ink" : "text-mute"}`}>
      {({ isActive }) => (<>{label}{isActive && <span className="absolute inset-x-3 -bottom-px h-0.5 rounded-full neon" />}</>)}
    </NavLink>
  ));
  return (
    <header className="sticky top-3 z-40 mx-auto w-[calc(100%-1.5rem)] max-w-6xl">
      <div className="glass rounded-2xl">
        <div className="flex items-center gap-2 px-3 py-2.5 sm:px-4">
          <Link to="/" aria-label="NEXUS SCRIPTS home" className="mr-3 flex items-center gap-2.5 font-display text-lg font-bold tracking-[0.18em]"><Mark /><span className="max-[430px]:hidden">NEXUS</span></Link>
          <nav aria-label="Main" className="hidden gap-1 md:flex">{links}</nav>
          <div className="ml-auto flex items-center gap-2">
            <LinkButton to="/key" small className="max-[380px]:hidden"><KeyRound size={16} />GET KEY</LinkButton>
            {session && profile ? (
              <Link to="/account" aria-label={`Account${unread ? `, ${unread} unread` : ""}`} className="relative rounded-xl transition-transform hover:scale-105">
                <Avatar name={profile.username} url={profile.avatar_url} size={38} />
                {unread > 0 && <span className="absolute -right-1 -top-1 grid h-5 min-w-5 place-items-center rounded-full bg-bad px-1 text-xs font-bold text-black">{Math.min(unread, 99)}</span>}
              </Link>
            ) : <LinkButton to="/account" kind="ghost" small>ACCOUNT</LinkButton>}
            <button className="rounded-lg p-2 md:hidden" aria-expanded={open} aria-label="Menu" onClick={() => setOpen(!open)}>{open ? <X /> : <Menu />}</button>
          </div>
        </div>
        {open && <motion.nav aria-label="Mobile" initial={{ opacity: 0, y: -6 }} animate={{ opacity: 1, y: 0 }} className="flex flex-col gap-1 border-t border-line p-3 md:hidden">{links}</motion.nav>}
      </div>
    </header>
  );
}

function Footer() {
  const { settings } = useApp();
  return (
    <footer className="mx-auto mt-24 border-t border-line px-5 py-10 text-sm text-mute">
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
    </footer>
  );
}

export function Layout() {
  const { settings } = useApp();
  const { pathname } = useLocation();
  const section = pathname.split("/")[1];
  useEffect(() => { window.scrollTo(0, 0); }, [section]);
  return (
    <>
      <Navbar />
      {settings?.maintenance && <p className="mx-auto mt-6 max-w-6xl px-5 text-center text-warn">Maintenance in progress. Loaders are paused for now.</p>}
      <motion.main key={section} initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.3 }}
        className="mx-auto min-h-[70dvh] max-w-6xl px-4 pt-10 sm:px-5 sm:pt-14">
        <Outlet />
      </motion.main>
      <Footer />
    </>
  );
}
