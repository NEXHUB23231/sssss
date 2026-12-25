import { useState, type FormEvent } from "react";
import { Link } from "react-router-dom";
import { ChevronUp, ExternalLink, Plus } from "lucide-react";
import { rpc } from "../lib/supabase";
import { useAction, useLoad } from "../lib/state";
import { useCovers } from "../lib/covers";
import { Button, Choices, Empty, Field, Loaded, Modal, PageHead, useTitle } from "../components/ui";

export type GameRequest = { id: string; name: string; place_id: string; status: "waiting" | "open" | "planned" | "done" | "rejected"; created_at: string; votes: number; mine: boolean };
export const loadRequests = () => rpc<GameRequest[]>("game_requests_list");
/** The game's picture; its first letter until Roblox gives one. */
export function GamePicture({ r, className = "" }: { r: Pick<GameRequest, "id" | "name">; className?: string }) {
  const src = useCovers()[`request-${r.id}`];
  return <span className={`grid aspect-video place-items-center overflow-hidden bg-white/[0.07] text-3xl font-semibold text-white/45 ${className}`}>{src ? <img src={src} alt="" referrerPolicy="no-referrer" loading="lazy" className="size-full object-cover" /> : r.name[0].toUpperCase()}</span>;
}
export function VoteButton({ r, reload }: { r: GameRequest; reload: () => Promise<void> }) {
  const { act, busy } = useAction();
  if (r.status !== "open") return <span className="shrink-0 text-center font-semibold tabular-nums">{r.votes}<span className="block text-sm font-normal text-mute">{r.votes === 1 ? "vote" : "votes"}</span></span>;
  return (
    <button type="button" aria-pressed={r.mine} disabled={busy} aria-label={`${r.mine ? "Take back your vote for" : "Vote for"} ${r.name}, ${r.votes} votes`} onClick={() => act(async () => { await rpc("game_vote", { p_id: r.id, p_on: !r.mine }); await reload(); })}
      className={`flex min-w-18 shrink-0 flex-col items-center rounded-2xl border-2 px-3 py-2 transition active:scale-90 disabled:opacity-60 ${r.mine ? "border-transparent bg-brand bg-origin-border text-onbrand" : "border-line2 hover:border-brand"}`}>
      <ChevronUp size={22} strokeWidth={2.6} aria-hidden="true" /><span className="text-xl font-semibold leading-none tabular-nums"><span key={r.votes} className="tick">{r.votes}</span></span><span className="mt-1 text-xs">{r.mine ? "Voted" : "Vote"}</span></button>
  );
}

export function Requests() {
  useTitle("Vote for the next game");
  const load = useLoad(loadRequests);
  const { act, busy } = useAction();
  const [show, setShow] = useState<"open" | "planned" | "done">("open");
  const [form, setForm] = useState<{ name: string; link: string }>();
  const n = (s: string) => (load.data ?? []).filter((r) => r.status === s).length;
  const send = async (e: FormEvent) => { e.preventDefault(); if (await act(async () => { await rpc("game_suggest", { p_name: form!.name, p_link: form!.link.trim() }); await load.reload(); }, "Thank you. It shows up here once we have looked at it")) setForm(undefined); };
  const suggest = <Button onClick={() => setForm({ name: "", link: "" })}><Plus size={18} aria-hidden="true" />Suggest a game</Button>;
  return (
    <>
      <PageHead title="Vote for the next game" action={suggest}>The game with the most votes is the first one we look at. You need no account to vote.</PageHead>
      <Choices label="Show" options={[["open", "Voting now", n("open")], ["planned", "In the works", n("planned")], ["done", "Added", n("done")]]} value={show} onChange={setShow} />
      <div className="mt-6"><Loaded load={load}>{(all) => { const list = all.filter((r) => r.status === show); return list.length === 0
        ? <Empty title={show === "open" ? "No games to vote for yet" : "Nothing here yet"}>{show === "open" && <>Be the first and tell us which game you play.<div className="mt-5">{suggest}</div></>}</Empty>
        : <ol className="grid gap-4 xl:grid-cols-2">{list.map((r, i) => (
          <li key={r.id} className="panel flex items-center gap-4 p-3 pr-4 sm:gap-5 sm:pr-5">
            <GamePicture r={r} className="w-32 shrink-0 rounded-xl sm:w-48" />
            <div className="min-w-0 flex-1">{show === "open" && <p className="text-sm text-link">Place {i + 1}</p>}<h2 className="break-words text-lg font-semibold leading-snug sm:text-xl">{r.name}</h2>
              <a href={`https://www.roblox.com/games/${r.place_id}`} target="_blank" rel="noreferrer" className="mt-1.5 inline-flex min-h-8 items-center gap-1.5 text-sm whitespace-nowrap text-mute hover:text-ink"><ExternalLink size={14} aria-hidden="true" />On Roblox</a></div>
            <VoteButton r={r} reload={load.reload} />
          </li>))}</ol>; }}</Loaded></div>
      {form && <Modal title="Suggest a game" onClose={() => setForm(undefined)}><form onSubmit={send} className="space-y-4">
        <Field label="Name of the game">{(id) => <input id={id} required minLength={2} maxLength={60} className="field" value={form.name} onChange={(e) => setForm({ ...form, name: e.target.value })} />}</Field>
        <Field label="Link from roblox.com" hint="Open the game on Roblox and copy the address of the page">{(id) => <input id={id} type="url" required placeholder="https://www.roblox.com/games/…" className="field" value={form.link} onChange={(e) => setForm({ ...form, link: e.target.value })} />}</Field>
        <Button type="submit" busy={busy} className="w-full">Send</Button>
        <p className="text-sm text-mute">Already have a script? Look in the <Link to="/scripts" className="text-link">library</Link> first.</p></form></Modal>}
    </>
  );
}
