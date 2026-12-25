-- An expired key waits (24 hours by default) so its owner can renew the same key. After that it is deleted.
alter table public.site_settings add column key_grace_hours int not null default 24 check (key_grace_hours between 1 and 720);
alter table public.access_keys add column renewals int not null default 0, add column renewed_at timestamptz;
alter table public.key_sessions add column renew uuid references public.access_keys on delete set null;
create index access_keys_expires on public.access_keys (expires_at);

-- Counts and activity stay after a key is deleted.
create table public.key_days (day date primary key, made int not null default 0, renewed int not null default 0);
create table public.use_history (
  id uuid primary key default gen_random_uuid(),
  key text not null, device text not null, script_id uuid not null references public.scripts on delete cascade,
  roblox_id text, roblox_name text, executor text, loads int not null, last_used timestamptz not null
);
create index use_history_last on public.use_history (last_used desc);
alter table public.key_days enable row level security;
alter table public.use_history enable row level security;
revoke all on public.key_days, public.use_history from anon, authenticated;
grant all on public.key_days, public.use_history to service_role;
grant select on public.use_history to authenticated;
create policy "admin use history" on public.use_history for select using (app.is_admin());

insert into public.key_days (day, made) select (created_at at time zone 'utc')::date, count(*) from public.access_keys group by 1;
create function app.count_key() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.key_days (day, made) values ((now() at time zone 'utc')::date, 1) on conflict (day) do update set made = public.key_days.made + 1;
  return null;
end $$;
create trigger count_key after insert on public.access_keys for each row execute function app.count_key();

create function app.key_delete_at(k public.access_keys) returns timestamptz
language sql stable security definer set search_path = '' as $$
  select k.expires_at + make_interval(hours => (select key_grace_hours from public.site_settings))
$$;

-- More time on the same key. A key that still works keeps the time it has left.
create function app.renew(p_id uuid, p_hours int, p_method text) returns public.access_keys
language plpgsql security definer set search_path = '' as $$
declare k public.access_keys;
begin
  update public.access_keys set hours = p_hours, expires_at = greatest(expires_at, now()) + make_interval(hours => p_hours),
    method = coalesce(p_method, method), renewals = renewals + 1, renewed_at = now()
   where id = p_id and revoked_at is null returning * into k;
  if k.id is not null then
    insert into public.key_days (day, renewed) values ((now() at time zone 'utc')::date, 1) on conflict (day) do update set renewed = public.key_days.renewed + 1;
  end if;
  return k;
end $$;

-- Deletes keys nobody renewed in time. Someone who is in the middle of a renewal keeps the key.
create function app.purge_keys() returns int
language plpgsql security definer set search_path = '' as $$
declare gone uuid[];
begin
  select array_agg(id) into gone from (
    select k.id from public.access_keys k
     where k.expires_at < now() - make_interval(hours => (select key_grace_hours from public.site_settings))
       and not exists (select 1 from public.key_sessions s where s.renew = k.id and s.key_id is null and (s.step > 0 or s.pass is not null) and s.expires_at > now())
     for update skip locked) x;
  if gone is null then return 0; end if;
  insert into public.use_history (key, device, script_id, roblox_id, roblox_name, executor, loads, last_used)
    select k.key, u.device, u.script_id, coalesce(d.roblox_id, k.roblox_id), coalesce(d.roblox_name, k.roblox_name), d.executor, u.loads, u.last_used
      from public.key_scripts u join public.access_keys k on k.id = u.key_id
      left join public.key_devices d on d.key_id = u.key_id and d.device = u.device
     where u.key_id = any(gone);
  delete from public.access_keys where id = any(gone);
  return cardinality(gone);
end $$;

create or replace function app.session_json(s public.key_sessions) returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object('ok', true, 'step', s.step, 'total', app.steps_needed(s.hours, s.provider), 'hours', s.hours,
    'service', s.provider, 'device', s.device is not null, 'key', k.key, 'expires_at', k.expires_at,
    'renew', r.key, 'expired_at', r.expires_at, 'delete_at', case when r.id is not null then app.key_delete_at(r) end,
    'roblox_id', coalesce(k.roblox_id, r.roblox_id, s.roblox_id), 'roblox_name', coalesce(k.roblox_name, r.roblox_name, s.roblox_name))
    from (select 1) x left join public.access_keys k on k.id = s.key_id
      left join public.access_keys r on r.id = s.renew and s.key_id is null
$$;

-- Turns a new session into the renewal of an expired key. Knowing the whole key is the proof.
create function public.key_renew(p_token text, p_key text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; k public.access_keys;
begin
  select * into s from public.key_sessions where token = p_token for update;
  if not found or s.key_id is not null or s.expires_at <= now() then return json_build_object('ok', false, 'error', 'This key link expired. Start again'); end if;
  if s.step > 0 then return json_build_object('ok', false, 'error', 'Finish or start over the key you are getting now first'); end if;
  select * into k from public.access_keys where key = upper(trim(p_key));
  if not found or app.key_delete_at(k) <= now() then return json_build_object('ok', false, 'error', 'This key does not exist or was already deleted. Get a new one'); end if;
  if k.revoked_at is not null then return json_build_object('ok', false, 'error', 'This key was revoked and cannot be renewed'); end if;
  if k.expires_at > now() then return json_build_object('ok', false, 'error', 'This key still works. You can renew it after it expires'); end if;
  update public.key_sessions set renew = k.id, hours = k.hours, roblox_id = coalesce(k.roblox_id, roblox_id), roblox_name = coalesce(k.roblox_name, roblox_name)
   where token = p_token returning * into s;
  return app.session_json(s);
end $$;
revoke all on function public.key_renew(text, text) from public;
grant execute on function public.key_renew(text, text) to anon, authenticated, service_role;

create or replace function app.session_finish(p_token text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; k public.access_keys;
begin
  select * into s from public.key_sessions where token = p_token for update;
  perform pg_advisory_xact_lock(hashtext(s.ip));
  if (select count(*) from public.key_sessions where ip = s.ip and key_id is not null and created_at > now() - interval '24 hours') >= 10 then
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

-- "Get key" in the loader: an expired key of this device is offered for renewal.
create or replace function public.key_start(p_device text, p_ip text) returns json
language plpgsql security definer set search_path = '' as $$
declare
  d text := app.device_hash(p_device);
  i text := encode(extensions.digest((select ip_salt from public.private_config) || coalesce(p_ip, ''), 'sha256'), 'hex');
  k public.access_keys;
  r public.access_keys;
  s public.key_sessions;
begin
  if exists (select 1 from public.banned_devices where device = d) then
    return json_build_object('ok', false, 'error', 'This device is banned');
  end if;
  if (select count(*) from public.key_sessions where ip = i and created_at > now() - interval '1 hour') >= 40 then
    return json_build_object('ok', false, 'error', 'Too many attempts. Try again in an hour');
  end if;
  delete from public.key_sessions where created_at < now() - interval '3 days' and key_id is null;
  delete from public.used_proofs where used_at < now() - interval '3 days';
  if d is not null then
    select a.* into k from public.access_keys a join public.key_devices kd on kd.key_id = a.id
     where kd.device = d and a.expires_at > now() order by (a.revoked_at is null) desc, a.expires_at desc limit 1;
    if k.revoked_at is not null then
      return json_build_object('ok', false, 'error', 'Your last key was revoked. Try again when it would have expired');
    end if;
    if k.id is null then
      select a.* into r from public.access_keys a join public.key_devices kd on kd.key_id = a.id
       where kd.device = d and a.revoked_at is null and app.key_delete_at(a) > now() order by a.expires_at desc limit 1;
    end if;
  end if;
  insert into public.key_sessions (device, ip, hours, key_id, renew, roblox_id, roblox_name)
  values (d, i, coalesce(k.hours, r.hours, 24), k.id, r.id, r.roblox_id, r.roblox_name) returning * into s;
  return json_build_object('ok', true, 'token', s.token);
end $$;

create or replace function public.loader_check(p_key text, p_device text) returns json
language plpgsql security definer set search_path = '' as $$
declare
  k public.access_keys;
  d text := app.device_hash(p_device);
begin
  if d is null then return json_build_object('ok', false, 'error', 'Device not recognised'); end if;
  if exists (select 1 from public.banned_devices where device = d) then
    return json_build_object('ok', false, 'error', 'This device is banned');
  end if;
  select * into k from public.access_keys where key = upper(trim(p_key)) for update;
  if not found then return json_build_object('ok', false, 'error', 'Invalid key'); end if;
  if app.key_state(k) = 'expired' then return json_build_object('ok', false, 'error', 'This key expired. Press Get key to renew the same key'); end if;
  if app.key_state(k) <> 'active' then return json_build_object('ok', false, 'error', 'This key is ' || app.key_state(k)); end if;
  if exists (select 1 from public.profiles where id = k.user_id and banned) then
    return json_build_object('ok', false, 'error', 'This account is suspended');
  end if;
  if not exists (select 1 from public.key_devices where key_id = k.id and device = d) then
    if (select count(*) from public.key_devices where key_id = k.id) >= (select max_devices from public.site_settings) then
      return json_build_object('ok', false, 'error', 'This key is locked to another device (HWID)');
    end if;
    insert into public.key_devices (key_id, device) values (k.id, d);
    if k.user_id is not null then perform app.log(k.user_id, 'key', 'Key used on a new device'); end if;
  end if;
  update public.access_keys set last_used_at = now() where id = k.id;
  return json_build_object('ok', true, 'expires_at', k.expires_at,
    'seconds_left', floor(extract(epoch from k.expires_at - now())));
end $$;

-- VIP and staff get their old key back too.
create or replace function public.claim_key(p_hours int) returns public.access_keys
language plpgsql security definer set search_path = '' as $$
declare me public.profiles := app.me(); k public.access_keys;
begin
  if me.role = 'member' then raise exception 'Only VIP can skip the checkpoints'; end if;
  if p_hours is null or p_hours not in (24, 48) then raise exception 'Choose a 24h or 48h key'; end if;
  select * into k from public.access_keys where user_id = me.id and expires_at > now()
   order by (revoked_at is null) desc, expires_at desc limit 1;
  if k.revoked_at is not null then raise exception 'Your last key was revoked. Try again when it would have expired'; end if;
  if k.id is not null then return k; end if;
  select * into k from public.access_keys a where a.user_id = me.id and a.revoked_at is null and app.key_delete_at(a) > now()
   order by a.expires_at desc limit 1 for update;
  if k.id is not null then
    perform app.log(me.id, 'key', format('Renewed a key for %sh', p_hours));
    return app.renew(k.id, p_hours, 'rank');
  end if;
  return app.do_issue_key(me.id, p_hours);
end $$;

create function public.admin_renew_key(p_id uuid, p_hours int) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.access_keys;
begin
  perform app.require_admin();
  if p_hours is null or p_hours not in (24, 48) then raise exception 'Choose 24 or 48 hours'; end if;
  k := app.renew(p_id, p_hours, null);
  if k.id is null then raise exception 'This key was revoked or deleted'; end if;
  if k.user_id is not null then perform app.notify(k.user_id, 'Your key was extended', format('You got %s more hours.', p_hours)); end if;
end $$;
revoke all on function public.admin_renew_key(uuid, int) from public, anon;
grant execute on function public.admin_renew_key(uuid, int) to authenticated;

create or replace function public.admin_stats() returns json
language plpgsql stable security definer set search_path = '' as $$
begin
  perform app.require_staff();
  return json_build_object(
    'users',       (select count(*) from public.profiles),
    'users_week',  (select count(*) from public.profiles where created_at > now() - interval '7 days'),
    'active_keys', (select count(*) from public.access_keys where revoked_at is null and expires_at > now()),
    'expired_keys', (select count(*) from public.access_keys where revoked_at is null and expires_at <= now()),
    'loads',       (select coalesce(sum(loads), 0) from public.scripts),
    'pending',     (select count(*) from public.submissions where status = 'pending'),
    'tickets',     (select count(*) from public.tickets where status = 'open'),
    'keys_by_day', (select json_agg(json_build_object('day', d::date, 'n', coalesce(k.made + k.renewed, 0), 'renewed', coalesce(k.renewed, 0)) order by d)
                    from generate_series((now() at time zone 'utc')::date - 13, (now() at time zone 'utc')::date, interval '1 day') d
                    left join public.key_days k on k.day = d::date),
    'top_scripts', (select coalesce(json_agg(t), '[]') from
                      (select name, loads from public.scripts where loads > 0 order by loads desc limit 5) t));
end $$;

revoke all on function app.count_key(), app.key_delete_at(public.access_keys), app.renew(uuid, int, text), app.purge_keys() from public, anon, authenticated;

-- Every ten minutes on Supabase; a plain Postgres without pg_cron skips this.
do $$ begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('delete-expired-keys', '*/10 * * * *', 'select app.purge_keys()');
  end if;
end $$;
