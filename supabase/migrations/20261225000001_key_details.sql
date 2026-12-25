-- How a key was made, and who uses it: Roblox account and executor, as the loader reports them.
alter table public.access_keys add column method text not null default 'admin'
  check (method in ('workink', 'lootlabs', 'linkvertise', 'rank', 'admin', 'free'));
update public.access_keys k set method = case
  when k.created_by is null then coalesce((select s.provider from public.key_sessions s where s.key_id = k.id and s.step > 0 order by s.created_at limit 1), 'free')
  when k.created_by = k.user_id then 'rank' else 'admin' end;

alter table public.key_devices
  add column roblox_id text check (roblox_id ~ '^[0-9]{1,20}$'),
  add column roblox_name text check (roblox_name ~ '^[A-Za-z0-9_]{1,30}$'),
  add column executor text check (length(executor) <= 60),
  add column last_seen timestamptz;

create or replace function app.session_finish(p_token text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; k public.access_keys;
begin
  select * into s from public.key_sessions where token = p_token for update;
  perform pg_advisory_xact_lock(hashtext(s.ip));
  if (select count(*) from public.key_sessions where ip = s.ip and key_id is not null and created_at > now() - interval '24 hours') >= 10 then
    return json_build_object('ok', false, 'error', 'Too many keys from your network today. Try again tomorrow');
  end if;
  insert into public.access_keys (key, hours, expires_at, method)
  values (app.new_key(s.hours), s.hours, now() + make_interval(hours => s.hours), s.provider) returning * into k;
  if s.device is not null then
    insert into public.key_devices (key_id, device) values (k.id, s.device);
  end if;
  update public.key_sessions set key_id = k.id, pass = null where token = p_token returning * into s;
  return app.session_json(s);
end $$;

create or replace function app.do_issue_key(p_user uuid, p_hours int) returns public.access_keys
language plpgsql security definer set search_path = '' as $$
declare k public.access_keys;
begin
  insert into public.access_keys (key, user_id, hours, created_by, expires_at, method)
  values (app.new_key(p_hours), p_user, p_hours, p_user, now() + make_interval(hours => p_hours), 'rank')
  returning * into k;
  perform app.log(p_user, 'key', format('Generated a %sh key', p_hours));
  return k;
end $$;

-- called by the Edge Function after a key was accepted; anything malformed is dropped
create function public.loader_seen(p_key text, p_device text, p_roblox_id text, p_roblox_name text, p_executor text) returns boolean
language plpgsql security definer set search_path = '' as $$
begin
  update public.key_devices d set last_seen = now(),
    roblox_id   = coalesce(substring(p_roblox_id from '^[0-9]{1,20}$'), d.roblox_id),
    roblox_name = coalesce(substring(p_roblox_name from '^[A-Za-z0-9_]{1,30}$'), d.roblox_name),
    executor    = coalesce(nullif(left(trim(regexp_replace(p_executor, '[^ -~]', '', 'g')), 60), ''), d.executor)
   from public.access_keys k where k.key = upper(trim(p_key)) and d.key_id = k.id and d.device = app.device_hash(p_device);
  return found;
end $$;
revoke all on function public.loader_seen(text, text, text, text, text) from public, anon, authenticated;
grant execute on function public.loader_seen(text, text, text, text, text) to service_role;
