-- The trial can also be started on the website. The key then belongs to one Roblox account and locks to
-- the first device it is used on. One trial for each account, device (HWID) and network (30 days).
alter table public.trials alter column device drop not null,
  add column key_id uuid references public.access_keys on delete set null;
create index trials_key on public.trials (key_id);

create or replace function public.trial_start(p_device text, p_roblox_id text, p_roblox_name text, p_ip text) returns json
language plpgsql security definer set search_path = '' as $$
declare
  d text := app.device_hash(p_device); k public.access_keys; t public.trials;
  i text := encode(extensions.digest((select ip_salt from public.private_config) || coalesce(p_ip, ''), 'sha256'), 'hex');
begin
  if not (select trial_on from public.site_settings) then return json_build_object('ok', false, 'error', 'There is no trial right now'); end if;
  if d is not null and exists (select 1 from public.banned_devices where device = d) then return json_build_object('ok', false, 'error', 'This device is banned'); end if;
  perform pg_advisory_xact_lock(hashtext('trial' || i));
  select * into t from public.trials where roblox_id = p_roblox_id;
  if found then
    -- the same player again on the same network: show the key that still works
    select * into k from public.access_keys a where a.id = t.key_id and a.method = 'trial' and app.key_state(a) = 'active';
    if found and t.ip = i and (d is null or t.device is null or t.device = d) then
      return json_build_object('ok', true, 'key', k.key, 'expires_at', k.expires_at, 'roblox_id', k.roblox_id, 'roblox_name', k.roblox_name);
    end if;
    return json_build_object('ok', false, 'error', 'This Roblox account already used its trial');
  end if;
  if d is not null and exists (select 1 from public.trials where device = d) then return json_build_object('ok', false, 'error', 'This device already used its trial'); end if;
  if exists (select 1 from public.access_keys where premium and roblox_id = p_roblox_id and revoked_at is null and expires_at > now()) then
    return json_build_object('ok', false, 'error', 'This Roblox account already has Premium');
  end if;
  if exists (select 1 from public.trials where ip = i and created_at > now() - interval '30 days') then return json_build_object('ok', false, 'error', 'The trial was already used on your network'); end if;
  insert into public.access_keys (key, hours, expires_at, method, roblox_id, roblox_name, premium, plan)
    values (app.new_premium_key(), 24, now() + interval '24 hours', 'trial', p_roblox_id, p_roblox_name, true, 'Trial') returning * into k;
  insert into public.trials (roblox_id, device, ip, key_id) values (p_roblox_id, d, i, k.id);
  if d is not null then insert into public.key_devices (key_id, device) values (k.id, d); end if;
  return json_build_object('ok', true, 'key', k.key, 'expires_at', k.expires_at, 'roblox_id', k.roblox_id, 'roblox_name', k.roblox_name);
exception when unique_violation then return json_build_object('ok', false, 'error', 'You already used your trial');
end $$;

-- Called before a Premium key is checked: why this player may not use a trial key, or null.
create function public.trial_bind(p_key text, p_device text, p_roblox_id text) returns text
language plpgsql security definer set search_path = '' as $$
declare d text := app.device_hash(p_device); k public.access_keys; t public.trials;
begin
  select * into k from public.access_keys where key = upper(trim(p_key)) and method = 'trial';
  if not found or d is null then return null; end if;
  if k.roblox_id <> p_roblox_id then return 'This trial key only works on the Roblox account ' || k.roblox_name; end if;
  select * into t from public.trials where key_id = k.id for update;
  if not found then return null; end if;
  if t.device is null then update public.trials set device = d where roblox_id = t.roblox_id;
  elsif t.device <> d then return 'This key is locked to another device (HWID)'; end if;
  return null;
exception when unique_violation then return 'This device already used its trial';
end $$;
revoke all on function public.trial_bind(text, text, text) from public, anon, authenticated;
grant execute on function public.trial_bind(text, text, text) to service_role;
