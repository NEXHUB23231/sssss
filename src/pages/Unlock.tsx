import { useEffect, useRef, useState } from "react";
import { useNavigate, useSearchParams } from "react-router-dom";
import { LoaderCircle } from "lucide-react";
import { API } from "../lib/supabase";
import { useApp, useToast } from "../lib/state";
import { Card, LinkButton, useTitle } from "../components/ui";
import { Mark } from "../components/Layout";

// Where the work.ink / lootlabs link sends the user back to. It confirms the
// unlock with the server, which issues the key to the account that started it.
export function Unlock() {
  useTitle("Unlocking");
  const [params] = useSearchParams();
  const navigate = useNavigate();
  const toast = useToast();
  const { refresh } = useApp();
  const [error, setError] = useState("");
  const ran = useRef(false);

  useEffect(() => {
    if (ran.current) return; // the effect must fire once, even in strict mode
    ran.current = true;
    (async () => {
      if (!params.get("gate")) { setError("This link is missing its unlock code. Start again from the key page."); return; }
      try {
        const r = await fetch(`${API}/gate/finish?${params.toString()}`).then((x) => x.json());
        if (r.ok) { await refresh().catch(() => {}); toast("Key unlocked"); navigate("/key", { replace: true }); }
        else setError(r.error || "We could not unlock your key.");
      } catch {
        setError("We could not reach the server. Please try again.");
      }
    })();
  }, [params, navigate, refresh, toast]);

  return (
    <div className="mx-auto max-w-md">
      <Card className="flex flex-col items-center gap-4 py-12 text-center">
        <Mark size={48} />
        {!error ? (
          <>
            <LoaderCircle className="animate-spin text-blue" />
            <p className="text-lg font-semibold">Unlocking your key…</p>
            <p className="text-sm text-mute">One moment while we confirm you finished the link.</p>
          </>
        ) : (
          <>
            <p className="text-lg font-semibold">That didn’t work</p>
            <p className="text-mute">{error}</p>
            <LinkButton to="/key" small className="mt-2">Back to the key page</LinkButton>
          </>
        )}
      </Card>
    </div>
  );
}
