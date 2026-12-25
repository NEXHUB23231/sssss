import { createContext, useCallback, useContext, useEffect, useRef, useState, type ReactNode } from "react";
import type { Session } from "@supabase/supabase-js";
import { AnimatePresence, motion } from "framer-motion";
import { run, supabase } from "./supabase";
import type { Profile, Settings } from "./types";

// ------------------------------------------------------------------ toasts
type Toast = { id: number; text: string; bad: boolean };
const ToastContext = createContext<(text: string, bad?: boolean) => void>(() => {});
export const useToast = () => useContext(ToastContext);

export function ToastProvider({ children }: { children: ReactNode }) {
  const [toasts, setToasts] = useState<Toast[]>([]);
  const next = useRef(0);
  const show = useCallback((text: string, bad = false) => {
    const id = next.current++;
    setToasts((t) => [...t.slice(-2), { id, text, bad }]);
    setTimeout(() => setToasts((t) => t.filter((x) => x.id !== id)), bad ? 6000 : 3500);
  }, []);
  return (
    <ToastContext.Provider value={show}>
      {children}
      <div aria-live="polite" className="pointer-events-none fixed inset-x-4 bottom-5 z-[60] flex flex-col items-center gap-2">
        <AnimatePresence>
          {toasts.map((t) => (
            <motion.p key={t.id} initial={{ opacity: 0, y: 16 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: 8 }}
              className={`max-w-md rounded-xl border bg-panel px-4 py-3 text-sm shadow-2xl ${t.bad ? "border-bad/50" : "border-ok/40"}`}>
              {t.text}
            </motion.p>
          ))}
        </AnimatePresence>
      </div>
    </ToastContext.Provider>
  );
}

/** Runs an action, shows the result as a toast and tracks the busy state. */
export function useAction() {
  const toast = useToast();
  const [busy, setBusy] = useState(false);
  const act = async (fn: () => Promise<unknown>, done?: string) => {
    setBusy(true);
    try {
      await fn();
      if (done) toast(done);
      return true;
    } catch (e) {
      toast(e instanceof Error ? e.message : "Something went wrong", true);
      return false;
    } finally {
      setBusy(false);
    }
  };
  return { act, busy };
}

/** Loads data, with reload and error state. */
export function useLoad<T>(fn: () => Promise<T>, deps: unknown[] = []) {
  const [data, setData] = useState<T>();
  const [error, setError] = useState("");
  const latest = useRef(0);
  const reload = useCallback(async () => {
    const mine = ++latest.current;
    try {
      const d = await fn();
      if (mine === latest.current) { setData(d); setError(""); }
    } catch (e) {
      if (mine === latest.current) setError(e instanceof Error ? e.message : "Could not load");
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, deps);
  useEffect(() => { void reload(); }, [reload]);
  return { data, error, reload };
}

// ------------------------------------------------------------------ session
type App = {
  ready: boolean; session: Session | null; profile: Profile | null; settings: Settings | null;
  unread: number; refresh: () => Promise<void>; reloadSettings: () => Promise<void>;
};
const AppContext = createContext<App>(null!);
export const useApp = () => useContext(AppContext);

export function AppProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(null);
  const [profile, setProfile] = useState<Profile | null>(null);
  const [settings, setSettings] = useState<Settings | null>(null);
  const [unread, setUnread] = useState(0);
  const [booted, setBooted] = useState(false);
  const [loadedFor, setLoadedFor] = useState<string>();
  const userId = session?.user.id;
  const ready = booted && (!userId || loadedFor === userId);

  const reloadSettings = useCallback(async () => {
    setSettings(await run<Settings>(supabase.from("site_settings").select().single()).catch(() => null));
  }, []);

  const refresh = useCallback(async () => {
    if (!userId) return;
    const p = await run<Profile | null>(supabase.from("profiles").select().eq("id", userId).maybeSingle()).catch(() => null);
    setProfile(p);
    if (!p) return;
    const [mine, news] = await Promise.all([
      supabase.from("notifications").select("id", { count: "exact", head: true }).is("read_at", null),
      supabase.from("announcements").select("id", { count: "exact", head: true }).gt("created_at", p.announcements_seen_at),
    ]);
    setUnread((mine.count ?? 0) + (news.count ?? 0));
  }, [userId]);

  useEffect(() => {
    void reloadSettings();
    void supabase.auth.getSession().then(({ data }) => {
      setSession(data.session);
      setBooted(true);
    });
    const { data } = supabase.auth.onAuthStateChange((_e, s) => setSession(s));
    return () => data.subscription.unsubscribe();
  }, [reloadSettings]);

  useEffect(() => {
    if (!userId) { setProfile(null); setUnread(0); setLoadedFor(undefined); return; }
    void refresh().finally(() => setLoadedFor(userId));
  }, [userId, refresh]);

  useEffect(() => {
    document.documentElement.dataset.compact = String(profile?.compact ?? false);
  }, [profile?.compact]);
  const look = settings?.look;
  useEffect(() => {
    if (!look) return;
    document.documentElement.dataset.look = look;
    try { localStorage.setItem("nexus-look", look); } catch { /* private mode */ }
  }, [look]);

  return (
    <AppContext.Provider value={{ ready, session, profile, settings, unread, refresh, reloadSettings }}>
      {children}
    </AppContext.Provider>
  );
}
