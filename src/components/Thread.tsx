import { useState, type FormEvent } from "react";
import { rpc, run, supabase } from "../lib/supabase";
import { useAction, useLoad } from "../lib/state";
import { dateTime, type Ticket, type TicketMessage } from "../lib/types";
import { Button, Field, Loaded, Modal } from "./ui";

/** A support ticket conversation, used by both the user and staff. */
export function Thread({ ticket, onClose }: { ticket: Ticket; onClose: () => void }) {
  const { act, busy } = useAction();
  const [body, setBody] = useState("");
  const load = useLoad(() => run<TicketMessage[]>(supabase.from("ticket_messages").select().eq("ticket_id", ticket.id).order("created_at")), [ticket.id]);
  const send = async (e: FormEvent) => {
    e.preventDefault();
    if (await act(() => rpc("reply_ticket", { p_id: ticket.id, p_body: body }))) { setBody(""); void load.reload(); }
  };
  const close = async () => { if (await act(() => rpc("close_ticket", { p_id: ticket.id }), "Ticket closed")) onClose(); };
  return (
    <Modal title={ticket.subject} onClose={onClose}>
      <Loaded load={load}>{(list) => <ul className="space-y-3">{list.map((m) => (
        <li key={m.id} className={`rounded-xl p-4 ${m.from_staff ? "bg-violet/15" : "bg-white/[0.05]"}`}>
          <p className="mb-1 flex justify-between gap-3 text-sm text-mute"><span className="font-semibold text-ink">{m.author_name}{m.from_staff && " (staff)"}</span><time>{dateTime(m.created_at)}</time></p>
          <p className="whitespace-pre-wrap break-words">{m.body}</p></li>))}</ul>}</Loaded>
      {ticket.status === "closed" ? <p className="mt-5 text-mute">This ticket is closed.</p> : (
        <form onSubmit={send} className="mt-5 space-y-3"><Field label="Reply">{(id) => <textarea id={id} required maxLength={4000} rows={3} className="field" value={body} onChange={(e) => setBody(e.target.value)} />}</Field>
          <div className="flex justify-between gap-3"><Button kind="ghost" small busy={busy} onClick={close}>Close ticket</Button><Button type="submit" small busy={busy}>Send reply</Button></div></form>)}
    </Modal>
  );
}
