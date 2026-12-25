import { useEffect, useRef, useState } from "react";
import { Check, LoaderCircle, RotateCw } from "lucide-react";
import { Modal } from "./ui";

type Puzzle = { human: boolean; width: number; height: number; size: number; y: number; back: string; piece: string };
type Ask = <T>(route: string, params?: Record<string, string>) => Promise<T>;

/** "I am not a robot": ticking it opens a puzzle that the server draws and checks. */
export function Captcha({ passed, onPass, start, ask }: { passed: boolean; onPass: () => void; start: () => Promise<string>; ask: Ask }) {
  const [open, setOpen] = useState(false);
  return (
    <>
      <button type="button" role="checkbox" aria-checked={passed} disabled={passed || open} onClick={() => setOpen(true)}
        className={`flex w-full items-center gap-4 rounded-xl border px-4 py-3.5 text-left transition-colors ${passed ? "border-ok/50 bg-ok/10" : "border-line2 bg-black/25 hover:border-brand"}`}>
        <span className={`grid size-7 shrink-0 place-items-center rounded-md border-2 ${passed ? "border-ok bg-ok text-black" : "border-white/45"}`}>
          {passed ? <Check size={19} strokeWidth={3.2} /> : open ? <LoaderCircle size={17} className="animate-spin" /> : null}</span>
        <span className="font-semibold">{passed ? "You are verified" : "I am not a robot"}</span>
      </button>
      {open && <Modal title="Slide the piece into place" onClose={() => setOpen(false)}><Slide start={start} ask={ask} onPass={() => { onPass(); setOpen(false); }} /></Modal>}
    </>
  );
}

function Slide({ start, ask, onPass }: { start: () => Promise<string>; ask: Ask; onPass: () => void }) {
  const [p, setP] = useState<Puzzle>();
  const [x, setX] = useState(0);
  const [note, setNote] = useState("");
  const [busy, setBusy] = useState(true), [wrong, setWrong] = useState(0);
  const token = useRef("");
  const pass = useRef(onPass);
  pass.current = onPass;

  const load = async () => {
    setBusy(true);
    try {
      token.current ||= await start();
      const next = await ask<Puzzle>("captcha", { s: token.current });
      if (next.human) { pass.current(); return; }
      setP(next); setX(0);
    } catch (e) {
      setP(undefined); setNote(e instanceof Error ? e.message : "The check did not load. Try again");
    }
    setBusy(false);
  };
  const first = useRef(true);
  useEffect(() => { if (first.current) { first.current = false; void load(); } });

  const check = async () => {
    if (busy || !p || x === 0) return;
    setBusy(true); setNote("");
    try {
      await ask("human", { s: token.current, x: String(x) });
      pass.current();
    } catch (e) {
      setNote(e instanceof Error ? e.message : "Try again"); setWrong((n) => n + 1);
      await load();
    }
  };
  const percent = (n: number, of: number) => `${(n / of) * 100}%`;
  return (
    <div>
      <div key={wrong} className={`${wrong ? "shake" : ""} relative aspect-[320/170] w-full select-none overflow-hidden rounded-xl bg-white/[0.07]`}>
        {p ? <><img src={p.back} alt="Picture with a hole" draggable={false} className="size-full" />
          <img src={p.piece} alt="" draggable={false} className="absolute drop-shadow-[0_3px_8px_#000c]" style={{ width: percent(p.size, p.width), left: percent(x, p.width), top: percent(p.y, p.height) }} /></>
          : <span className="grid size-full place-items-center text-mute">{busy ? <LoaderCircle className="animate-spin" /> : "No picture"}</span>}
      </div>
      <input type="range" aria-label="Move the piece" min={0} max={p ? p.width - p.size : 268} step={1} value={x} disabled={!p || busy}
        onChange={(e) => setX(Number(e.target.value))} onPointerUp={() => void check()} onKeyDown={(e) => { if (e.key === "Enter") void check(); }} className="slide mt-5" />
      <div className="mt-4 flex items-center justify-between gap-4">
        <p role="status" className={`text-sm ${note ? "text-warn" : "text-mute"}`}>{note || "Drag the handle until the piece fills the hole of the same shape, then let go."}</p>
        <button type="button" aria-label="Another picture" disabled={busy} onClick={() => { setNote(""); void load(); }} className="grid size-10 shrink-0 place-items-center rounded-full border border-line2 text-mute hover:text-ink disabled:opacity-50"><RotateCw size={17} /></button>
      </div>
    </div>
  );
}
