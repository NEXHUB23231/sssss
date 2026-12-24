import { useState, type ChangeEvent, type FormEvent } from "react";
import { Upload } from "lucide-react";
import { rpc, run, supabase } from "../lib/supabase";
import { useAction, useApp, useLoad, useToast } from "../lib/state";
import { CATEGORY_LABEL, MAX_CODE, bytes, date, slugify, type Submission } from "../lib/types";
import { Badge, Button, Card, Field, Loaded, useTitle } from "../components/ui";

const BLANK = { display_name: "", slug: "", version: "1.0", description: "", category: "game", game_name: "", place_id: "", code: "" };

export function Submit() {
  useTitle("Submit script");
  const { session } = useApp();
  const toast = useToast();
  const { act, busy } = useAction();
  const [form, setForm] = useState(BLANK);
  const [ownSlug, setOwnSlug] = useState(false);
  const mine = useLoad(() => run<Omit<Submission, "code">[]>(supabase.from("submissions")
    .select("id,display_name,slug,version,status,review_note,created_at").eq("user_id", session!.user.id).order("created_at", { ascending: false }).limit(20) as never));
  const set = (k: keyof typeof BLANK) => (e: { target: { value: string } }) => setForm((f) => ({ ...f, [k]: e.target.value }));
  const size = bytes(form.code);

  const pickFile = async (e: ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    e.target.value = "";
    if (!file) return;
    if (file.size > MAX_CODE) return toast("That file is larger than 512 KB", true);
    const code = await file.text();
    setForm((f) => ({ ...f, code }));
  };
  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (await act(() => rpc("submit_script", { p: form }), "Sent for review. You will get a notification.")) {
      setForm(BLANK); setOwnSlug(false); void mine.reload();
    }
  };
  return (
    <div className="mx-auto max-w-3xl">
      <h1 className="text-4xl font-extrabold sm:text-5xl">Submit a script</h1>
      <p className="mt-3 text-mute">Staff read every script before it goes live. To update one of yours, submit it again with the same Script ID.</p>
      <Card className="mt-8">
        <form onSubmit={submit} className="grid gap-5 sm:grid-cols-2">
          <Field label="Display name">{(id) => <input id={id} required minLength={2} maxLength={60} className="field" value={form.display_name}
            onChange={(e) => setForm((f) => ({ ...f, display_name: e.target.value, slug: ownSlug ? f.slug : slugify(e.target.value) }))} />}</Field>
          <Field label="Script ID" hint="Lowercase letters, numbers and dashes">{(id) => <input id={id} required pattern="[a-z0-9][a-z0-9\-]{1,48}" className="field font-mono" value={form.slug}
            onChange={(e) => { setOwnSlug(true); set("slug")(e); }} />}</Field>
          <Field label="Version">{(id) => <input id={id} required maxLength={20} className="field" value={form.version} onChange={set("version")} />}</Field>
          <Field label="Category">{(id) => <select id={id} className="field" value={form.category} onChange={set("category")}>{Object.entries(CATEGORY_LABEL).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</select>}</Field>
          {form.category === "game" && <>
            <Field label="Game name">{(id) => <input id={id} required maxLength={80} className="field" value={form.game_name} onChange={set("game_name")} />}</Field>
            <Field label="Place ID" hint="The number in the game's Roblox link">{(id) => <input id={id} required inputMode="numeric" pattern="[0-9]{1,20}" className="field font-mono" value={form.place_id} onChange={set("place_id")} />}</Field>
          </>}
          <div className="sm:col-span-2"><Field label="Description">{(id) => <textarea id={id} required minLength={10} maxLength={4000} rows={4} className="field" value={form.description} onChange={set("description")} />}</Field></div>
          <div className="sm:col-span-2">
            <Field label="Lua code" hint={<span className="flex flex-wrap items-center justify-between gap-3">
              <span className={size > MAX_CODE ? "text-bad" : ""}>{(size / 1024).toFixed(1)} of 512 KB</span>
              <label className="inline-flex cursor-pointer items-center gap-2 text-link focus-within:underline hover:underline"><Upload size={15} />Load from file<input type="file" accept=".lua,.luau,.txt" className="sr-only" onChange={pickFile} /></label></span>}>
              {(id) => <textarea id={id} required minLength={10} rows={12} spellCheck={false} className="field font-mono text-sm" value={form.code} onChange={set("code")} />}
            </Field>
          </div>
          <Button type="submit" busy={busy} disabled={size > MAX_CODE} className="sm:col-span-2">Submit script</Button>
        </form>
      </Card>
      <Loaded load={mine}>{(list) => list.length === 0 ? null : (
        <Card className="mt-5"><h2 className="mb-3 text-lg font-semibold">Your submissions</h2>
          <ul className="divide-y divide-line">{list.map((s) => (
            <li key={s.id} className="py-3"><div className="flex flex-wrap items-center justify-between gap-2"><span className="font-medium">{s.display_name} <span className="text-mute">v{s.version}, {date(s.created_at)}</span></span><Badge tone={s.status}>{s.status}</Badge></div>{s.review_note && <p className="mt-1 text-mute">{s.review_note}</p>}</li>))}</ul>
        </Card>)}
      </Loaded>
    </div>
  );
}
