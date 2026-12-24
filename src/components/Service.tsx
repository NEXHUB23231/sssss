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
    <span aria-hidden="true" className="grid shrink-0 place-items-center overflow-hidden rounded-lg bg-white font-display font-bold text-black" style={{ width: size, height: size }}>
      {failed ? name[0].toUpperCase() : <img src={`https://icons.duckduckgo.com/ip3/${domain}.ico`} alt="" width={size} height={size} referrerPolicy="no-referrer" onError={() => setFailed(true)} />}
    </span>
  );
}

export function ServicePicker({ options, value, onChange }: { options: Offer[]; value: Service; onChange: (s: Service) => void }) {
  return (
    <fieldset>
      <legend className="mb-3 text-sm font-medium">{options.length > 1 ? "1. Choose a service" : "Checkpoint service"}</legend>
      <div className="grid gap-3 sm:grid-cols-3">
        {options.map(({ id: s, steps_24, steps_48 }) => (
          <label key={s} className={`flex min-h-14 cursor-pointer items-center gap-3 rounded-xl border px-4 py-3 transition-colors has-focus-visible:outline-2 has-focus-visible:outline-offset-2 has-focus-visible:outline-white ${s === value ? "border-[#8f6bff] bg-[#8f6bff]/15" : "border-line bg-black/30 hover:bg-white/5"}`}>
            <input type="radio" name="service" className="sr-only" checked={s === value} onChange={() => onChange(s)} />
            <ServiceIcon id={s} />
            <span><span className="block font-medium">{SERVICE[s].name}</span><span className="block text-sm text-mute">24h: {steps_24} · 48h: {steps_48}</span></span>
          </label>
        ))}
      </div>
    </fieldset>
  );
}
