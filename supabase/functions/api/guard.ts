// Who is asking: address, country and whether they hide behind a VPN, proxy or Tor.
const API = Deno.env.get("PROXYCHECK_API") ?? "https://proxycheck.io/v3";
type Db = (path: string, body?: unknown) => Promise<any>;

export const clientIp = (req: Request) =>
  (req.headers.get("cf-connecting-ip") ?? req.headers.get("x-real-ip") ?? req.headers.get("x-forwarded-for") ?? "").split(",")[0].trim();

/** Two-letter country code from Cloudflare, or "" when it is not known. */
export function country(req: Request) {
  const code = (req.headers.get("cf-ipcountry") ?? "").toUpperCase();
  return /^[A-Z]{2}$/.test(code) && code !== "XX" ? code : "";
}

/** Asks proxycheck.io once a day per address. When it does not answer, the visitor is let through. */
export async function usesVpn(ip: string, db: Db): Promise<boolean> {
  if (!/^[0-9a-f.:]{3,45}$/i.test(ip)) return false;
  try {
    const saved = await db("rpc/ip_check", { p_ip: ip });
    if (saved.vpn !== null) return saved.vpn;
    const res = await fetch(`${API}/${encodeURIComponent(ip)}${saved.key ? `?key=${encodeURIComponent(saved.key)}` : ""}`, { signal: AbortSignal.timeout(4000) });
    const data = await res.json();
    const found = Object.values(data).find((v: any) => v && typeof v === "object" && v.detections) as any;
    if (!found) {
      console.error("proxycheck.io:", data.status, data.message);
      return false;
    }
    const d = found.detections;
    const vpn = Boolean(d.vpn || d.proxy || d.tor);
    await db("rpc/ip_save", { p_ip: ip, p_vpn: vpn });
    return vpn;
  } catch (e) {
    console.error(e);
    return false;
  }
}
