-- Which scripts (games) a key was used for, counted per device.
create table public.key_scripts (
  key_id    uuid not null references public.access_keys on delete cascade,
  device    text not null,
  script_id uuid not null references public.scripts on delete cascade,
  loads     int  not null default 1,
  last_used timestamptz not null default now(),
  primary key (key_id, device, script_id)
);
alter table public.key_scripts enable row level security;
revoke all on public.key_scripts from anon, authenticated;
grant all on public.key_scripts to service_role;
grant select on public.key_scripts to authenticated;
create policy "admin key scripts" on public.key_scripts for select using (app.is_admin());

drop function public.loader_seen(text, text, text, text, text);
create function public.loader_seen(p_key text, p_device text, p_roblox_id text, p_roblox_name text, p_executor text, p_slug text default '') returns boolean
language plpgsql security definer set search_path = '' as $$
declare rid text := substring(p_roblox_id from '^[0-9]{1,20}$'); rname text := substring(p_roblox_name from '^[A-Za-z0-9_]{1,30}$'); d public.key_devices;
begin
  update public.key_devices x set last_seen = now(),
    roblox_id   = coalesce(rid, x.roblox_id),
    roblox_name = coalesce(rname, x.roblox_name),
    executor    = coalesce(nullif(left(trim(regexp_replace(p_executor, '[^ -~]', '', 'g')), 60), ''), x.executor)
   from public.access_keys k where k.key = upper(trim(p_key)) and x.key_id = k.id and x.device = app.device_hash(p_device)
   returning x.* into d;
  if not found then return false; end if;
  update public.access_keys set roblox_id = rid, roblox_name = rname where id = d.key_id and roblox_id is null and rid is not null;
  insert into public.key_scripts (key_id, device, script_id) select d.key_id, d.device, s.id from public.scripts s where s.slug = p_slug
    on conflict (key_id, device, script_id) do update set loads = public.key_scripts.loads + 1, last_used = now();
  return true;
end $$;
revoke all on function public.loader_seen(text, text, text, text, text, text) from public, anon, authenticated;
grant execute on function public.loader_seen(text, text, text, text, text, text) to service_role;
