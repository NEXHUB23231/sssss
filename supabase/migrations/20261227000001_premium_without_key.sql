-- A device that already has Premium needs no key window and no checkpoints: the loader finds its key here.
create function public.device_premium(p_device text, p_roblox_id text) returns text
language sql stable security definer set search_path = '' as $$
  select k.key from public.access_keys k join public.key_devices d on d.key_id = k.id
   where d.device = app.device_hash(p_device) and k.premium and app.key_state(k) = 'active'
     and (k.method <> 'trial' or k.roblox_id = p_roblox_id)
     and not exists (select 1 from public.banned_devices b where b.device = d.device)
   order by k.expires_at desc limit 1
$$;
revoke all on function public.device_premium(text, text) from public, anon, authenticated;
grant execute on function public.device_premium(text, text) to service_role;
