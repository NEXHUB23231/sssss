-- The key page finds a player's own key: same Roblox account and same network as when the key was made. Nothing has to be typed or pasted.
create index if not exists key_sessions_key on public.key_sessions (key_id);
create or replace function public.key_account(p_token text, p_roblox_id text, p_roblox_name text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; k public.access_keys;
begin
  update public.key_sessions set roblox_id = p_roblox_id, roblox_name = p_roblox_name
   where token = p_token and key_id is null and expires_at > now() and (step = 0 or roblox_id is null) returning * into s;
  if not found then return json_build_object('ok', false, 'error', 'The Roblox account can no longer be changed. Start over to use another one'); end if;
  if s.step = 0 and s.renew is null then
    select a.* into k from public.access_keys a
     where a.roblox_id = p_roblox_id and a.revoked_at is null and app.key_delete_at(a) > now()
       and exists (select 1 from public.key_sessions o where o.key_id = a.id and o.ip = s.ip)
       -- a second device needs its own key
       and (s.device is null or (select count(*) from public.key_devices d where d.key_id = a.id) < (select max_devices from public.site_settings))
     order by a.expires_at desc limit 1;
    if k.id is not null then
      update public.key_sessions set hours = k.hours, key_id = case when k.expires_at > now() then k.id end,
        renew = case when k.expires_at <= now() then k.id end where token = p_token returning * into s;
    end if;
  end if;
  return app.session_json(s);
end $$;

-- "Get a new key instead"
create function public.key_fresh(p_token text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions;
begin
  update public.key_sessions set renew = null where token = p_token and key_id is null and step = 0 and expires_at > now() returning * into s;
  if not found then return json_build_object('ok', false, 'error', 'This key link expired. Start again'); end if;
  return app.session_json(s);
end $$;
revoke all on function public.key_fresh(text) from public;
grant execute on function public.key_fresh(text) to anon, authenticated, service_role;

-- Looking at the same key again no longer counts towards the ten keys per network.
create or replace function app.session_finish(p_token text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; k public.access_keys;
begin
  select * into s from public.key_sessions where token = p_token for update;
  perform pg_advisory_xact_lock(hashtext(s.ip));
  if (select count(distinct key_id) from public.key_sessions where ip = s.ip and key_id is not null and created_at > now() - interval '24 hours') >= 10 then
    return json_build_object('ok', false, 'error', 'Too many keys from your network today. Try again tomorrow');
  end if;
  if s.renew is not null then
    k := app.renew(s.renew, s.hours, s.provider);
    if k.id is null then return json_build_object('ok', false, 'error', 'This key was revoked and cannot be renewed'); end if;
    update public.access_keys set roblox_id = s.roblox_id, roblox_name = s.roblox_name where id = k.id and roblox_id is null;
  else
    insert into public.access_keys (key, hours, expires_at, method, roblox_id, roblox_name)
    values (app.new_key(s.hours), s.hours, now() + make_interval(hours => s.hours), s.provider, s.roblox_id, s.roblox_name) returning * into k;
    if s.device is not null then
      insert into public.key_devices (key_id, device) values (k.id, s.device);
    end if;
  end if;
  update public.key_sessions set key_id = k.id, pass = null where token = p_token returning * into s;
  return app.session_json(s);
end $$;

create or replace function public.public_stats() returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object(
    'scripts', (select count(*) from public.scripts where status = 'published'),
    'games',   (select count(distinct lower(game_name)) from public.scripts where status = 'published' and game_name <> ''),
    'users',   (select count(*) from public.profiles),
    'loads',   (select coalesce(sum(loads), 0) from public.scripts where status = 'published'),
    'players', (select count(*) from public.players),
    'countries', (select count(distinct country) from public.players))
$$;

-- How many devices each executor was used on: counts only, nothing about a player.
create function public.public_executor_counts() returns json
language sql stable security definer set search_path = '' as $$
  select coalesce(json_object_agg(name, n), '{}') from (
    select name, count(distinct device) as n from (
      select lower(substring(executor from '^[A-Za-z]{2,20}')) as name, device from public.key_devices where last_seen is not null
      union select lower(substring(executor from '^[A-Za-z]{2,20}')), device from public.use_history) u
     where name is not null group by name) x
$$;
revoke all on function public.public_executor_counts() from public;
grant execute on function public.public_executor_counts() to anon, authenticated;

-- How many people open the checkpoints of a service and how many reach the key (sessions are kept for about three days).
create function public.admin_checkpoint_stats() returns table (provider text, opened bigint, finished bigint)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform app.require_admin();
  return query select s.provider, count(*), count(*) filter (where s.key_id is not null) from public.key_sessions s
    where s.provider is not null and s.created_at > now() - interval '3 days' group by 1;
end $$;
revoke all on function public.admin_checkpoint_stats() from public, anon;
grant execute on function public.admin_checkpoint_stats() to authenticated;

-- An executor stays confirmed after the key it was used with is deleted.
create or replace function public.public_executors() returns json
language sql stable security definer set search_path = '' as $$
  select coalesce(json_object_agg(name, last_used), '{}') from (
    select name, max(last_used) as last_used from (
      select lower(substring(d.executor from '^[A-Za-z]{2,20}')) as name, s.last_used
        from public.key_devices d join public.key_scripts s on s.key_id = d.key_id and s.device = d.device
      union all select lower(substring(executor from '^[A-Za-z]{2,20}')), last_used from public.use_history) u
     where name is not null group by name) x
$$;
