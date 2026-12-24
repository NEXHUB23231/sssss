import { useState, type FormEvent, type ReactNode } from "react";
import { Link, Navigate, useNavigate, useSearchParams } from "react-router-dom";
import { rpc, supabase } from "../lib/supabase";
import { useAction, useApp } from "../lib/state";
import { Button, Card, Field, Loading, useTitle } from "../components/ui";

const Shell = ({ title, children, below }: { title: string; children: ReactNode; below?: ReactNode }) => (
  <div className="mx-auto max-w-md">
    <Card><h1 className="mb-6 text-2xl font-bold">{title}</h1>{children}</Card>
    {below && <p className="mt-5 text-center text-mute">{below}</p>}
  </div>
);
const check = (error: { message: string } | null) => { if (error) throw new Error(error.message); };
export const Password = ({ value, onChange, label = "Password", fresh }: { value: string; onChange: (v: string) => void; label?: string; fresh?: boolean }) => (
  <Field label={label} hint={fresh && "At least 8 characters"}>{(id) =>
    <input id={id} type="password" required minLength={fresh ? 8 : undefined} autoComplete={fresh ? "new-password" : "current-password"} value={value} onChange={(e) => onChange(e.target.value)} className="field" />}
  </Field>
);
const Email = ({ value, onChange }: { value: string; onChange: (v: string) => void }) => (
  <Field label="Email">{(id) => <input id={id} type="email" required autoComplete="email" value={value} onChange={(e) => onChange(e.target.value)} className="field" />}</Field>
);
/** Only paths inside this site, never another address. */
function useNext() {
  const next = useSearchParams()[0].get("next") ?? "";
  return /^\/[a-z]/.test(next) ? next : "/account";
}

export function Login() {
  useTitle("Sign in");
  const { session } = useApp();
  const next = useNext();
  const { act, busy } = useAction();
  const [email, setEmail] = useState(""), [password, setPassword] = useState("");
  if (session) return <Navigate to={next} replace />;
  const submit = (e: FormEvent) => { e.preventDefault(); void act(async () => check((await supabase.auth.signInWithPassword({ email, password })).error)); };
  return (
    <Shell title="Sign in" below={<>No account? <Link className="text-link hover:underline" to={`/register?next=${encodeURIComponent(next)}`}>Create one</Link></>}>
      <form onSubmit={submit} className="space-y-4">
        <Email value={email} onChange={setEmail} />
        <Password value={password} onChange={setPassword} />
        <Button type="submit" busy={busy} className="w-full">Sign in</Button>
        <Link to="/forgot" className="block text-center text-sm text-mute hover:text-ink">Forgot your password?</Link>
      </form>
    </Shell>
  );
}

export function Register() {
  useTitle("Create account");
  const { session } = useApp();
  const next = useNext();
  const { act, busy } = useAction();
  const [username, setUsername] = useState(""), [email, setEmail] = useState(""), [password, setPassword] = useState("");
  const [sent, setSent] = useState(false);
  if (session) return <Navigate to={next} replace />;
  if (sent) return <Shell title="Check your inbox"><p className="text-mute">We sent a confirmation link to {email}. Open it to finish creating your account.</p></Shell>;
  const submit = (e: FormEvent) => {
    e.preventDefault();
    void act(async () => {
      if (!(await rpc<boolean>("username_available", { p_username: username }))) throw new Error("That username is taken");
      const { data, error } = await supabase.auth.signUp({ email, password, options: { data: { username }, emailRedirectTo: `${location.origin}/account` } });
      check(error);
      if (!data.session) setSent(true);
    });
  };
  return (
    <Shell title="Create account" below={<>Already have one? <Link className="text-link hover:underline" to={`/login?next=${encodeURIComponent(next)}`}>Sign in</Link></>}>
      <form onSubmit={submit} className="space-y-4">
        <Field label="Username" hint="3–20 letters, numbers or underscores">{(id) =>
          <input id={id} required pattern="[A-Za-z0-9_]{3,20}" autoComplete="username" value={username} onChange={(e) => setUsername(e.target.value)} className="field" />}</Field>
        <Email value={email} onChange={setEmail} />
        <Password value={password} onChange={setPassword} fresh />
        <Button type="submit" busy={busy} className="w-full">Create account</Button>
      </form>
    </Shell>
  );
}

export function Forgot() {
  useTitle("Reset password");
  const { act, busy } = useAction();
  const [email, setEmail] = useState(""), [sent, setSent] = useState(false);
  if (sent) return <Shell title="Check your inbox"><p className="text-mute">If {email} has an account, a reset link is on its way.</p></Shell>;
  const submit = (e: FormEvent) => {
    e.preventDefault();
    void act(async () => { check((await supabase.auth.resetPasswordForEmail(email, { redirectTo: `${location.origin}/reset` })).error); setSent(true); });
  };
  return (
    <Shell title="Reset password" below={<Link className="hover:text-ink" to="/login">Back to sign in</Link>}>
      <form onSubmit={submit} className="space-y-4"><Email value={email} onChange={setEmail} /><Button type="submit" busy={busy} className="w-full">Send reset link</Button></form>
    </Shell>
  );
}

export function Reset() {
  useTitle("New password");
  const { ready, session } = useApp();
  const { act, busy } = useAction();
  const navigate = useNavigate();
  const [password, setPassword] = useState("");
  if (!ready) return <Loading />;
  if (!session) return <Shell title="This link has expired"><p className="text-mute">Reset links work once and for a short time. <Link to="/forgot" className="text-link hover:underline">Send a new one</Link>.</p></Shell>;
  const submit = async (e: FormEvent) => {
    e.preventDefault();
    const ok = await act(async () => {
      check((await supabase.auth.updateUser({ password })).error);
      await supabase.auth.signOut({ scope: "others" });
    }, "Password changed. Other devices were signed out.");
    if (ok) navigate("/account");
  };
  return <Shell title="Choose a new password"><form onSubmit={submit} className="space-y-4"><Password label="New password" value={password} onChange={setPassword} fresh /><Button type="submit" busy={busy} className="w-full">Save password</Button></form></Shell>;
}
