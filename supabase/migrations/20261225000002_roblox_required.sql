-- Every new key belongs to a Roblox account: the loader sends it, or the visitor names it on the key page.
alter table public.access_keys  add column roblox_id text check (roblox_id ~ '^[0-9]{1,20}$'), add column roblox_name text check (roblox_name ~ '^[A-Za-z0-9_]{1,30}$');
alter table public.key_sessions add column roblox_id text check (roblox_id ~ '^[0-9]{1,20}$'), add column roblox_name text check (roblox_name ~ '^[A-Za-z0-9_]{1,30}$');
update public.access_keys k set (roblox_id, roblox_name) =
  (select d.roblox_id, d.roblox_name from public.key_devices d where d.key_id = k.id and d.roblox_id is not null order by d.first_seen limit 1);

create or replace function app.session_json(s public.key_sessions) returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object('ok', true, 'step', s.step, 'total', app.steps_needed(s.hours, s.provider), 'hours', s.hours,
    'service', s.provider, 'device', s.device is not null, 'key', k.key, 'expires_at', k.expires_at,
    'roblox_id', coalesce(k.roblox_id, s.roblox_id), 'roblox_name', coalesce(k.roblox_name, s.roblox_name))
    from (select 1) x left join public.access_keys k on k.id = s.key_id
$$;

-- the account of a session; it cannot change once a checkpoint is done
create function public.key_account(p_token text, p_roblox_id text, p_roblox_name text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions;
begin
  update public.key_sessions set roblox_id = p_roblox_id, roblox_name = p_roblox_name
   where token = p_token and key_id is null and expires_at > now() and (step = 0 or roblox_id is null) returning * into s;
  if not found then return json_build_object('ok', false, 'error', 'The Roblox account can no longer be changed. Start over to use another one'); end if;
  return app.session_json(s);
end $$;
revoke all on function public.key_account(text, text, text) from public, anon, authenticated;
grant execute on function public.key_account(text, text, text) to service_role;

create or replace function public.key_open(p_token text, p_hours int, p_provider text default '') returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; c public.checkpoints; secret text;
begin
  select * into s from public.key_sessions where token = p_token for update;
  if not found or (s.key_id is null and s.expires_at <= now()) then
    return json_build_object('ok', false, 'error', 'This key link expired. Start again');
  end if;
  if s.key_id is not null then return app.session_json(s); end if;
  if s.roblox_id is null then return json_build_object('ok', false, 'error', 'Add your Roblox account first'); end if;
  if s.step > 0 and s.step >= app.steps_needed(s.hours, s.provider) then return app.session_finish(p_token); end if;
  -- the service and the length are fixed after the first checkpoint. Links opened least come first
  select l.* into c from app.live_checkpoints() l
   where l.provider = case when s.step > 0 then s.provider else coalesce(nullif(p_provider, ''), l.provider) end
   order by (select count(*) from unnest(s.opened) o where o = l.id), l.position, l.created_at, l.id limit 1;
  if not found then
    return json_build_object('ok', false, 'error', case when exists (select 1 from app.live_checkpoints())
      then 'That service is not available. Start over and choose another one' else 'Keys are not available right now' end);
  end if;
  secret := encode(extensions.gen_random_bytes(18), 'hex');
  update public.key_sessions set checkpoint = c.id, provider = c.provider, pass = app.device_hash(secret), opened_at = now(),
    hours = case when step = 0 and p_hours in (24, 48) then p_hours else hours end,
    opened = (array_append(opened, c.id))[greatest(1, cardinality(opened) - 48):] where token = p_token;
  return json_build_object('ok', true, 'provider', c.provider, 'link', c.url, 'pass', secret);
end $$;

create or replace function app.session_finish(p_token text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; k public.access_keys;
begin
  select * into s from public.key_sessions where token = p_token for update;
  perform pg_advisory_xact_lock(hashtext(s.ip));
  if (select count(*) from public.key_sessions where ip = s.ip and key_id is not null and created_at > now() - interval '24 hours') >= 10 then
    return json_build_object('ok', false, 'error', 'Too many keys from your network today. Try again tomorrow');
  end if;
  insert into public.access_keys (key, hours, expires_at, method, roblox_id, roblox_name)
  values (app.new_key(s.hours), s.hours, now() + make_interval(hours => s.hours), s.provider, s.roblox_id, s.roblox_name) returning * into k;
  if s.device is not null then
    insert into public.key_devices (key_id, device) values (k.id, s.device);
  end if;
  update public.key_sessions set key_id = k.id, pass = null where token = p_token returning * into s;
  return app.session_json(s);
end $$;

-- keys made by hand or before this change get the account that uses them first
create or replace function public.loader_seen(p_key text, p_device text, p_roblox_id text, p_roblox_name text, p_executor text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare rid text := substring(p_roblox_id from '^[0-9]{1,20}$'); rname text := substring(p_roblox_name from '^[A-Za-z0-9_]{1,30}$');
begin
  update public.key_devices d set last_seen = now(),
    roblox_id   = coalesce(rid, d.roblox_id),
    roblox_name = coalesce(rname, d.roblox_name),
    executor    = coalesce(nullif(left(trim(regexp_replace(p_executor, '[^ -~]', '', 'g')), 60), ''), d.executor)
   from public.access_keys k where k.key = upper(trim(p_key)) and d.key_id = k.id and d.device = app.device_hash(p_device);
  if not found then return false; end if;
  update public.access_keys set roblox_id = rid, roblox_name = rname where key = upper(trim(p_key)) and roblox_id is null and rid is not null;
  return true;
end $$;
