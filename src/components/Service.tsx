import { useState } from "react";

export type Service = "workink" | "lootlabs" | "linkvertise";
export type Offer = { id: Service; steps_24: number; steps_48: number };
export const SERVICE: Record<Service, { name: string; domain: string }> = {
  workink: { name: "work.ink", domain: "work.ink" },
  lootlabs: { name: "lootlabs", domain: "lootlabs.gg" },
  linkvertise: { name: "Linkvertise", domain: "linkvertise.com" },
};

/** The service's own site icon, or its first letter if that cannot load. */
export function ServiceIcon({ id, size = 28 }: { id: Service; size?: number }) {
  const [failed, setFailed] = useState(false);
  const { name, domain } = SERVICE[id];
  return (
    <span aria-hidden="true" className="grid shrink-0 place-items-center overflow-hidden rounded-[28%] bg-white font-display font-bold text-black" style={{ width: size, height: size }}>
      {failed ? name[0].toUpperCase() : <img src={`https://icons.duckduckgo.com/ip3/${domain}.ico`} alt="" width={size} height={size} referrerPolicy="no-referrer" onError={() => setFailed(true)} />}
    </span>
  );
}

export const checkpoints = (n: number) => `${n} checkpoint${n === 1 ? "" : "s"}`;
export const choiceClass = (on: boolean) =>
  `flex min-h-16 cursor-pointer items-center gap-4 rounded-xl border-2 px-4 py-3 transition-colors has-focus-visible:outline-2 has-focus-visible:outline-offset-2 has-focus-visible:outline-white ${on ? "border-brand bg-brand/15" : "border-line hover:border-line2"}`;

export function ServicePicker({ options, value, hours, onChange }: { options: Offer[]; value: Service; hours: 24 | 48; onChange: (s: Service) => void }) {
  if (options.length < 2) return null; // nothing to choose, the list of checkpoints names the service
  return (
    <fieldset>
      <legend className="mb-4 text-2xl font-semibold tracking-tight sm:text-3xl">Where do you want to do them?</legend>
      <div className="grid gap-3 sm:grid-cols-2 sm:gap-4">
        {options.map((o) => { const n = hours === 48 ? o.steps_48 : o.steps_24; return (
          <label key={o.id} className={choiceClass(o.id === value)}>
            <input type="radio" name="service" className="sr-only" checked={o.id === value} onChange={() => onChange(o.id)} />
            <ServiceIcon id={o.id} size={48} />
            <span className="min-w-0 flex-1"><span className="block font-semibold">{SERVICE[o.id].name}</span><span className="text-sm text-mute">{checkpoints(n)}</span></span>
            <span aria-hidden="true" className="flex gap-1.5">{Array.from({ length: n }, (_, i) => <span key={i} className={`size-2 rounded-full ${o.id === value ? "bg-brand" : "bg-white/25"}`} />)}</span>
          </label>); })}
      </div>
    </fieldset>
  );
}
