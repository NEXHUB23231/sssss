import type { Service } from "../components/Service";
export type Role = "member" | "vip" | "moderator" | "admin";
export type Category = "game" | "universal" | "utility";

export type Settings = {
  site_url: string; discord_url: string; youtube_url: string;
  max_devices: number; streak_for_48h: number; daily_points: number; maintenance: boolean;
  min_seconds: number;
};
export type Profile = {
  id: string; username: string; avatar_url: string | null; bio: string; role: Role; points: number;
  streak: number; last_daily: string | null; banned: boolean; theme: string; compact: boolean;
  announcements_seen_at: string; created_at: string;
};
export type Script = {
  id: string; slug: string; name: string; description: string; category: Category; game_name: string;
  place_ids: string[]; universe_id: string | null; version: string; needs_key: boolean;
  status: "draft" | "published"; author_name: string; loads: number; created_at: string; updated_at: string;
  state: State; release_at: string | null; last_used_at: string | null;
};
export type State = "working" | "updating" | "offline";
export const STATE_LABEL: Record<State, string> = { working: "Working", updating: "Updating", offline: "Offline" };
export const isPremiere = (s: Script) => !!s.release_at && Date.parse(s.release_at) > Date.now();
/** "2d 4h", "3h 12m", "4m 09s" until a moment. */
export function until(value: string) {
  const s = Math.max(0, Math.floor((Date.parse(value) - Date.now()) / 1000));
  const d = Math.floor(s / 86400), h = Math.floor(s / 3600) % 24, m = Math.floor(s / 60) % 60;
  return d ? `${d}d ${h}h` : h ? `${h}h ${m}m` : `${m}m ${String(s % 60).padStart(2, "0")}s`;
}
export type AccessKey = {
  id: string; key: string; user_id: string | null; hours: number; created_at: string;
  expires_at: string; revoked_at: string | null; last_used_at: string | null; method: Service | "rank" | "admin" | "free";
  roblox_id: string | null; roblox_name: string | null;
};
export type Submission = {
  id: string; display_name: string; slug: string; version: string; description: string; category: Category;
  game_name: string; place_id: string | null; code: string; status: "pending" | "approved" | "rejected";
  review_note: string; created_at: string;
};
export type Announcement = { id: string; kind: "news" | "update"; title: string; body: string; created_at: string };
export type Notification = { id: string; title: string; body: string; read_at: string | null; created_at: string };
export type Ticket = { id: string; user_id: string; category: string; subject: string; status: "open" | "answered" | "closed"; updated_at: string };
export type TicketMessage = { id: string; author_name: string; from_staff: boolean; body: string; created_at: string };

export const ROLE_LABEL: Record<Role, string> = { member: "Member", vip: "VIP", moderator: "Moderator", admin: "Admin" };
export const CATEGORY_LABEL: Record<Category, string> = { game: "Game scripts", universal: "Universal", utility: "Utility" };
export const TICKET_LABEL: Record<string, string> = {
  script: "Script not working", key: "Key problem", account: "Account", other: "Something else",
};
export const MAX_CODE = 512 * 1024;
export const bytes = (s: string) => new Blob([s]).size;
export const slugify = (s: string) => s.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 49);
export const keyState = (k: AccessKey) => (k.revoked_at ? "revoked" : new Date(k.expires_at) <= new Date() ? "expired" : "active");

export const date = (s: string) => new Date(s).toLocaleDateString("en-GB", { day: "numeric", month: "short", year: "numeric" });
export const dateTime = (s: string) =>
  new Date(s).toLocaleString("en-GB", { day: "numeric", month: "short", hour: "2-digit", minute: "2-digit" });

const relative = new Intl.RelativeTimeFormat("en", { numeric: "auto" });
/** "3 hours ago", "yesterday"; a plain date after a month. */
export function ago(value: string) {
  const min = (Date.now() - Date.parse(value)) / 6e4;
  if (min < 1) return "just now";
  if (min < 60) return relative.format(-Math.floor(min), "minute");
  if (min < 1440) return relative.format(-Math.floor(min / 60), "hour");
  return min < 43200 ? relative.format(-Math.floor(min / 1440), "day") : date(value);
}
