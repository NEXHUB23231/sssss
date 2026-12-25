import { useEffect, useId, useRef, useState, type ButtonHTMLAttributes, type ReactNode } from "react";
import { Link } from "react-router-dom";
import { Check, Copy, LoaderCircle, X } from "lucide-react";
import { useToast } from "../lib/state";

type Kind = "main" | "ghost" | "danger";
const KIND: Record<Kind, string> = {
  main: "sheen bg-brand text-onbrand hover:brightness-110",
  ghost: "border border-line2 bg-white/[0.07] text-ink hover:bg-white/15",
  danger: "border border-bad/50 text-bad hover:bg-bad/15",
};
export const buttonClass = (kind: Kind = "main", small = false) =>
  `inline-flex items-center justify-center gap-2 whitespace-nowrap rounded-full font-semibold transition duration-200 active:scale-95 disabled:opacity-50 ${
    small ? "min-h-10 px-4 text-sm" : "min-h-12 px-6"} ${KIND[kind]}`;

export function Button({ kind, small, busy, children, className = "", ...rest }:
  ButtonHTMLAttributes<HTMLButtonElement> & { kind?: Kind; small?: boolean; busy?: boolean }) {
  return (
    <button type="button" {...rest} disabled={rest.disabled || busy} className={`${buttonClass(kind, small)} ${className}`}>
      {busy && <LoaderCircle size={16} className="animate-spin" />}{children}
    </button>
  );
}
export function LinkButton({ to, kind, small, children, className = "" }:
  { to: string; kind?: Kind; small?: boolean; children: ReactNode; className?: string }) {
  return <Link to={to} className={`${buttonClass(kind, small)} ${className}`}>{children}</Link>;
}

export function CopyButton({ text, label, done = "Copied", kind = "ghost", small, className }:
  { text: string; label: string; done?: string; kind?: Kind; small?: boolean; className?: string }) {
  const toast = useToast();
  const [ok, setOk] = useState(false);
  const copy = async () => {
    try {
      await navigator.clipboard.writeText(text);
      setOk(true);
      setTimeout(() => setOk(false), 1800);
    } catch {
      toast("Your browser blocked copying. Select the text and copy it by hand.", true);
    }
  };
  return (
    <Button kind={kind} small={small} className={className} onClick={copy}>
      {ok ? <Check size={16} className="tick" /> : <Copy size={16} />}{ok ? done : label}
    </Button>
  );
}

export const Card = ({ children, className = "" }: { children: ReactNode; className?: string }) => (
  <section className={`panel p-5 sm:p-6 ${className}`}>{children}</section>
);

/** A number that counts up to its value, and on to a new one. */
export function Count({ n }: { n: number }) {
  const [shown, setShown] = useState(() => (matchMedia("(prefers-reduced-motion: reduce)").matches ? n : 0));
  const from = useRef(shown);
  useEffect(() => {
    const start = performance.now(), a = from.current;
    if (a === n) { setShown(n); return; }
    let id = 0;
    const step = (t: number) => {
      const p = Math.min(1, Math.max(0, t - start) / 1100);
      from.current = Math.round(a + (n - a) * (1 - (1 - p) ** 4));
      setShown(from.current);
      if (p < 1) id = requestAnimationFrame(step);
    };
    id = requestAnimationFrame(step);
    return () => cancelAnimationFrame(id);
  }, [n]);
  return <>{shown.toLocaleString("en-US")}</>;
}

/** Title of a page, one line about it and, on the right, its main action. */
export const PageHead = ({ title, children, action }: { title: string; children?: ReactNode; action?: ReactNode }) => (
  <div className="mb-9 flex flex-wrap items-end justify-between gap-x-8 gap-y-5">
    <div className="min-w-0"><h1 className="text-4xl font-semibold sm:text-5xl">{title}</h1>{children && <p className="mt-3 max-w-2xl text-pretty text-mute sm:text-lg">{children}</p>}</div>{action}
  </div>
);
/** Buttons that choose one of a few options. */
export function Choices<T extends string>({ label, options, value, onChange }: { label: string; options: [T, string, number?][]; value: T; onChange: (v: T) => void }) {
  return (
    <div role="group" aria-label={label} className="flex flex-wrap gap-2">{options.map(([id, text, n]) => (
      <button key={id} type="button" aria-pressed={value === id} onClick={() => onChange(id)} className={buttonClass(value === id ? "main" : "ghost", true)}>{text}{n !== undefined && <span className="tabular-nums opacity-70">{n}</span>}</button>))}
    </div>
  );
}

/** Label + control. The child gets the id through a render function. */
export function Field({ label, hint, children }: { label: string; hint?: ReactNode; children: (id: string) => ReactNode }) {
  const id = useId();
  return (
    <div>
      <label htmlFor={id} className="mb-1.5 block text-sm font-medium">{label}</label>
      {children(id)}
      {hint && <p className="mt-1.5 text-sm text-mute">{hint}</p>}
    </div>
  );
}

export function Toggle({ on, onChange, label, hint }: { on: boolean; onChange: (v: boolean) => void; label: string; hint?: string }) {
  return (
    <button type="button" role="switch" aria-checked={on} onClick={() => onChange(!on)} className="flex w-full items-center justify-between gap-4 py-1 text-left">
      <span><span className="block font-medium">{label}</span>{hint && <span className="text-sm text-mute">{hint}</span>}</span>
      <span className={`relative h-6 w-11 shrink-0 rounded-full transition-colors ${on ? "bg-brand" : "bg-white/15"}`}>
        <span className={`absolute left-1 top-1 size-4 rounded-full transition-transform ${on ? "translate-x-5 bg-onbrand" : "bg-white"}`} />
      </span>
    </button>
  );
}

const TONE: Record<string, string> = {
  working: "text-ok bg-ok/10", updating: "text-warn bg-warn/10", offline: "text-bad bg-bad/10", premiere: "text-link bg-brand/15",
  active: "text-ok bg-ok/10", approved: "text-ok bg-ok/10", published: "text-ok bg-ok/10", answered: "text-ok bg-ok/10",
  pending: "text-warn bg-warn/10", open: "text-warn bg-warn/10", draft: "text-warn bg-warn/10",
  revoked: "text-bad bg-bad/10", rejected: "text-bad bg-bad/10", suspended: "text-bad bg-bad/10",
  admin: "text-link bg-brand/15", vip: "text-link bg-brand/15", moderator: "text-link bg-brand/15",
};
export const Badge = ({ children, tone = "" }: { children: ReactNode; tone?: string }) => (
  <span className={`inline-block rounded px-2 py-0.5 text-xs font-semibold capitalize ${TONE[tone] ?? "bg-white/[0.07] text-mute"}`}>{children}</span>
);

export const Loading = () => (
  <div className="grid place-items-center py-16 text-mute" role="status" aria-label="Loading"><LoaderCircle className="animate-spin" /></div>
);
export const Empty = ({ title, children }: { title: string; children?: ReactNode }) => (
  <div className="panel border-dashed px-6 py-14 text-center">
    <p className="font-display text-lg font-semibold">{title}</p>
    {children && <div className="mx-auto mt-2 max-w-md text-mute">{children}</div>}
  </div>
);
export function Loaded<T>({ load, children }: { load: { data?: T; error: string; reload: () => void }; children: (data: T) => ReactNode }) {
  if (load.data !== undefined) return <>{children(load.data)}</>;
  if (load.error) return <Empty title="Could not load this">{load.error}<Button kind="ghost" small className="mx-auto mt-4 flex" onClick={load.reload}>Try again</Button></Empty>;
  return <Loading />;
}

export function Modal({ title, onClose, wide, children }: { title: string; onClose: () => void; wide?: boolean; children: ReactNode }) {
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => { ref.current?.showModal(); }, []);
  return (
    <dialog ref={ref} onClose={onClose} aria-label={title}
      className={`m-auto max-h-[92dvh] w-[calc(100%-1.5rem)] overflow-y-auto rounded-2xl border border-line bg-panel p-5 text-ink backdrop:bg-black/70 backdrop:backdrop-blur-sm sm:p-7 ${wide ? "max-w-3xl" : "max-w-lg"}`}>
      <div className="mb-5 flex items-start justify-between gap-4">
        <h2 className="text-xl font-semibold">{title}</h2>
        <button type="button" aria-label="Close" onClick={() => ref.current?.close()} className="rounded-2xl p-1 text-mute hover:text-ink"><X /></button>
      </div>
      {children}
    </dialog>
  );
}

export const Avatar = ({ name, url, size = 40 }: { name: string; url?: string | null; size?: number }) =>
  url ? <img src={url} alt="" width={size} height={size} className="shrink-0 rounded-xl object-cover" style={{ width: size, height: size }} />
    : <span className="bg-brand grid shrink-0 place-items-center rounded-xl font-display font-bold text-onbrand" style={{ width: size, height: size, fontSize: size * 0.42 }}>{name.slice(0, 1).toUpperCase()}</span>;

export function useTitle(title: string) {
  useEffect(() => { document.title = title ? `${title} · NEXUS SCRIPTS` : "NEXUS SCRIPTS"; }, [title]);
}
