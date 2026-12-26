import { useEffect, useRef, useState, type ReactNode } from "react";
import { Link } from "react-router-dom";
import { ChevronLeft, ChevronRight, Gem, KeyRound, Pause, Play } from "lucide-react";
import { loaderCode } from "../lib/supabase";
import { useCovers } from "../lib/covers";
import { isPremiere, until, type Script } from "../lib/types";
import { Cover, StateLabel } from "./ScriptCard";
import { CopyButton, LinkButton } from "./ui";

const STAY = 8000;
/** The big screen at the top of the home page: one game at a time, the others below it. */
export function Spotlight({ scripts }: { scripts: Script[] }) {
  const covers = useCovers();
  const [at, setAt] = useState(0);
  const [still, setStill] = useState(() => matchMedia("(prefers-reduced-motion: reduce)").matches);
  const [over, setOver] = useState(false);
  const run = !still && !over && scripts.length > 1;
  useEffect(() => { if (!run) return; const t = setTimeout(() => setAt((n) => (n + 1) % scripts.length), STAY); return () => clearTimeout(t); }, [run, at, scripts.length]);
  const s = scripts[at % scripts.length];
  if (!s) return null;
  const premiere = isPremiere(s);
  return (
    <section aria-label="Games" onMouseEnter={() => setOver(true)} onMouseLeave={() => setOver(false)} onFocus={() => setOver(true)} onBlur={(e) => { if (!e.currentTarget.contains(e.relatedTarget)) setOver(false); }}>
      <div className="relative isolate overflow-hidden rounded-[1.75rem] border border-line2 bg-panel lg:min-h-[31rem]">
        {covers[s.slug] && <img key={`${s.id}-back`} src={covers[s.slug]} alt="" referrerPolicy="no-referrer" className="absolute inset-0 -z-20 size-full scale-125 object-cover opacity-35 blur-3xl" />}
        <div key={s.id} className="appear relative -z-10 lg:absolute lg:inset-y-0 lg:right-0 lg:w-[70%]"><Cover script={s} eager className="stage lg:h-full lg:aspect-auto!" /></div>
        <div key={`${s.id}-text`} className="lines relative flex flex-col justify-end p-5 sm:p-8 lg:min-h-[31rem] lg:max-w-[36rem] lg:p-12">
          <p className="font-medium">{premiere ? <>Premiere in <span className="tabular-nums">{until(s.release_at!)}</span></> : <StateLabel script={s} />}</p>
          <h1 className="mt-3 text-4xl font-semibold leading-[1.02] sm:text-6xl"><Link to={`/scripts/${s.slug}`} className="hover:underline hover:decoration-2 hover:underline-offset-8">{s.name}</Link></h1>
          <p className="mt-4 text-lg text-white/85">{s.loads > 0 ? `Started ${s.loads.toLocaleString("en-US")} ${s.loads === 1 ? "time" : "times"}. ` : ""}Works on PC and mobile with one loader.</p>
          <div className="mt-7 flex flex-wrap gap-3"><CopyButton text={loaderCode(s)} label="Copy loader" kind="main" className="max-sm:w-full" />{s.premium ? <LinkButton to="/shop" kind="ghost" className="bg-black/40! max-sm:w-full"><Gem size={17} aria-hidden="true" />Get Premium</LinkButton> : <LinkButton to="/key" kind="ghost" className="bg-black/40! max-sm:w-full"><KeyRound size={17} aria-hidden="true" />Get key</LinkButton>}</div>
        </div>
      </div>
      <div className="mt-3 flex items-center gap-3">
        <div className="grid min-w-0 flex-1 grid-cols-6 gap-2 sm:gap-3">{scripts.map((x, i) => (
          <button key={x.id} type="button" aria-label={`Show ${x.name}`} aria-current={i === at} onClick={() => setAt(i)} className={`group relative overflow-hidden rounded-lg border-2 transition sm:rounded-xl ${i === at ? "border-brand" : "border-transparent opacity-55 hover:opacity-100"}`}>
            <Cover script={x} className="text-[0px]" />{i === at && run && <span key={at} aria-hidden="true" className="fill absolute inset-x-0 bottom-0 h-1 origin-left bg-brand" style={{ animationDuration: `${STAY}ms` }} />}</button>))}</div>
        <button type="button" aria-label={still ? "Play" : "Pause"} onClick={() => setStill(!still)} className="grid size-11 shrink-0 place-items-center rounded-full border border-line2 text-mute hover:text-ink">{still ? <Play size={17} /> : <Pause size={17} />}</button>
      </div>
    </section>
  );
}

/** A row that scrolls sideways, with arrows on a computer. */
export function Shelf({ title, action, children }: { title: string; action?: ReactNode; children: ReactNode }) {
  const row = useRef<HTMLUListElement>(null);
  const go = (way: number) => row.current?.scrollBy({ left: way * row.current.clientWidth * 0.8, behavior: "smooth" });
  const arrow = "grid size-11 place-items-center rounded-full border border-line2 text-mute hover:border-brand hover:text-ink max-lg:hidden";
  return (
    <section className="mt-16">
      <div className="mb-5 flex items-center gap-3"><h2 className="mr-auto text-2xl font-semibold sm:text-3xl">{title}</h2>{action}
        <button type="button" aria-label={`${title}, back`} className={arrow} onClick={() => go(-1)}><ChevronLeft size={20} /></button><button type="button" aria-label={`${title}, forward`} className={arrow} onClick={() => go(1)}><ChevronRight size={20} /></button></div>
      <ul ref={row} className="-mx-5 flex snap-x gap-4 overflow-x-auto scroll-px-5 px-5 pb-3 [scrollbar-width:none] lg:mx-0 lg:scroll-px-0 lg:px-0">{children}</ul>
    </section>
  );
}
