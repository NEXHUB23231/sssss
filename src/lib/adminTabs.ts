import { Activity, BarChart3, Code2, Gamepad2, KeyRound, LifeBuoy, Megaphone, Route, Settings, ShoppingBag, ThumbsUp, Users, type LucideIcon } from "lucide-react";

export type AdminTab = { id: string; label: string; about: string; icon: LucideIcon; staff?: boolean };
/** The tabs of the admin panel. The server checks every action again; hiding tabs is only for convenience. */
export const ADMIN: { name: string; tabs: AdminTab[] }[] = [
  { name: "Today", tabs: [
    { id: "stats", label: "Overview", about: "How the site is doing. The numbers refresh by themselves.", icon: BarChart3, staff: true },
    { id: "activity", label: "Activity", about: "Who started which script, newest first.", icon: Activity },
    { id: "tickets", label: "Tickets", about: "Questions from members.", icon: LifeBuoy, staff: true }] },
  { name: "People", tabs: [
    { id: "keys", label: "Keys", about: "Every key, the player it belongs to and the device it is locked to.", icon: KeyRound },
    { id: "shop", label: "Shop", about: "Premium: plans, prices, game passes and orders.", icon: ShoppingBag },
    { id: "users", label: "Users", about: "Accounts on this website.", icon: Users },
    { id: "requests", label: "Game votes", about: "Games players want a script for. A suggestion is public only after you accept it.", icon: ThumbsUp }] },
  { name: "Website", tabs: [
    { id: "scripts", label: "Scripts", about: "Add scripts, set their status and plan premieres.", icon: Code2 },
    { id: "game", label: "Game panel", about: "The admin panel inside Roblox: online players, bans, news, giveaways and polls.", icon: Gamepad2 },
    { id: "announcements", label: "Announcements", about: "News for the home page and the loader.", icon: Megaphone },
    { id: "checkpoints", label: "Checkpoints", about: "The links people finish to get a key.", icon: Route },
    { id: "settings", label: "Settings", about: "Colours, protection and links.", icon: Settings }] },
];
export const adminPath = (id: string) => (id === "stats" ? "/admin" : `/admin/${id}`);
export const adminTabs = (admin: boolean) => ADMIN.map((g) => ({ ...g, tabs: g.tabs.filter((t) => t.staff || admin) })).filter((g) => g.tabs.length);
