// Game pictures from Roblox. Their links expire, so they are looked up here and kept for an hour.
type Row = { slug: string; universe_id: string | null; place_ids: string[] };
const universes = new Map<string, string>(); // place id -> universe id, never changes
let saved: { at: number; map: Record<string, string> } | undefined;

const get = async (url: string) => {
  const res = await fetch(url, { signal: AbortSignal.timeout(8_000) });
  if (!res.ok) throw new Error(`${url}: ${res.status}`);
  return res.json();
};

async function universe(row: Row): Promise<string> {
  if (row.universe_id) return row.universe_id;
  const place = row.place_ids[0];
  if (!place) return "";
  if (!universes.has(place)) {
    const r = await get(`https://apis.roblox.com/universes/v1/places/${encodeURIComponent(place)}/universe`).catch(() => null);
    if (r?.universeId) universes.set(place, String(r.universeId));
  }
  return universes.get(place) ?? "";
}

export async function covers(rows: () => Promise<Row[]>): Promise<Record<string, string>> {
  if (saved && Date.now() - saved.at < 36e5) return saved.map;
  const list = await rows();
  const ids = await Promise.all(list.map(universe));
  const pictures = new Map<string, string>();
  const unique = [...new Set(ids.filter(Boolean))];
  for (let i = 0; i < unique.length; i += 50) {
    const r = await get(`https://thumbnails.roblox.com/v1/games/multiget/thumbnails?universeIds=${unique.slice(i, i + 50).join(",")}&countPerUniverse=1&defaults=true&size=768x432&format=Png&isCircular=false`)
      .catch((e) => { console.error(e); return { data: [] }; });
    for (const g of r.data ?? []) if (g.thumbnails?.[0]?.imageUrl) pictures.set(String(g.universeId), g.thumbnails[0].imageUrl);
  }
  const map = Object.fromEntries(list.flatMap((row, i) => pictures.has(ids[i]) ? [[row.slug, pictures.get(ids[i])!]] : []));
  // a short memory when something is missing, so new games get their picture soon
  saved = { at: Date.now() - (Object.keys(map).length < list.length ? 33e5 : 0), map };
  return map;
}
