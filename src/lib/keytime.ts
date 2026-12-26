import { useEffect, useState } from "react";

const STORE = "nexus-key-until", EVENT = "nexus-key";
/** Remembers in this browser when the visitor's key runs out, for the button in the header. */
export function setKeyUntil(at: string | null) {
  try { at ? localStorage.setItem(STORE, at) : localStorage.removeItem(STORE); } catch { /* private mode */ }
  window.dispatchEvent(new Event(EVENT));
}
const read = () => { try { return Date.parse(localStorage.getItem(STORE) ?? "") || 0; } catch { return 0; } };

/** "Get key", "Key: 12h left" or "Renew key". */
export function useKeyLabel(graceHours: number) {
  const [, tick] = useState(0);
  useEffect(() => {
    const go = () => tick((n) => n + 1), t = setInterval(go, 20_000);
    window.addEventListener(EVENT, go);
    window.addEventListener("storage", go);
    return () => { clearInterval(t); window.removeEventListener(EVENT, go); window.removeEventListener("storage", go); };
  }, []);
  const min = Math.ceil((read() - Date.now()) / 6e4);
  if (min > 6e6) return "Lifetime key";
  if (min > 72 * 60) return `Key: ${Math.floor(min / 1440)}d left`;
  if (min > 0) return min >= 60 ? `Key: ${Math.floor(min / 60)}h left` : `Key: ${min}m left`;
  return min > -graceHours * 60 ? "Renew key" : "Get key";
}

export const LAST_KEY = "nexus-last-key";
/** The key this browser knows about, or null when there is none or it is already deleted. */
export function useStoredKey(graceHours: number) {
  const label = useKeyLabel(graceHours);
  let key: string | null = null;
  try { key = localStorage.getItem(LAST_KEY); } catch { /* private mode */ }
  return key && label !== "Get key" ? { key, expired: label === "Renew key", until: new Date(read()).toISOString() } : null;
}
