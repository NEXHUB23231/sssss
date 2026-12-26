// Roblox profile pictures by user id. Their links expire, so they are looked up here and kept for an hour.
const USERS = Deno.env.get("ROBLOX_USERS_API") ?? "https://users.roblox.com/v1/usernames/users";
const INVENTORY = Deno.env.get("ROBLOX_INVENTORY_API") ?? "https://inventory.roblox.com/v1/users";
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

/** The Roblox account with this name; null when there is none. */
export async function findPlayer(name: string): Promise<{ id: string; name: string } | null> {
  if (!/^[A-Za-z0-9_]{3,20}$/.test(name)) return null;
  const res = await fetch(USERS, {
    method: "POST", headers: { "content-type": "application/json" },
    body: JSON.stringify({ usernames: [name], excludeBannedUsers: true }), signal: AbortSignal.timeout(8_000),
  });
  if (!res.ok) throw new Error(`users.roblox.com: ${res.status}`);
  const user = (await res.json()).data?.[0];
  return user?.id ? { id: String(user.id), name: user.name } : null;
}

/** Does this account own the game pass? null when its inventory is private or Roblox does not answer. */
export async function ownsPass(user: string, pass: string): Promise<boolean | null> {
  try {
    const res = await fetch(`${INVENTORY}/${user}/items/GamePass/${pass}/is-owned`, { signal: AbortSignal.timeout(8_000) });
    const answer = await res.json();
    return res.ok && typeof answer === "boolean" ? answer : null;
  } catch (e) {
    console.error("ownsPass:", e);
    return null;
  }
}
