// Roblox profile pictures by user id. Their links expire, so they are looked up here and kept for an hour.
const saved = new Map<string, { at: number; url: string }>();

export async function avatars(ids: string[]): Promise<Record<string, string>> {
  const list = [...new Set(ids.filter((id) => /^[1-9][0-9]{0,19}$/.test(id)))].slice(0, 100);
  if (saved.size > 5000) saved.clear();
  const missing = list.filter((id) => Date.now() - (saved.get(id)?.at ?? 0) > 36e5);
  if (missing.length) {
    try {
      const res = await fetch(`https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=${missing.join(",")}&size=150x150&format=Png&isCircular=false`, { signal: AbortSignal.timeout(8_000) });
      const { data = [] } = await res.json();
      for (const a of data) if (a.imageUrl) saved.set(String(a.targetId), { at: Date.now(), url: a.imageUrl });
    } catch (e) {
      console.error("avatars:", e);
    }
  }
  return Object.fromEntries(list.flatMap((id) => saved.has(id) ? [[id, saved.get(id)!.url]] : []));
}
