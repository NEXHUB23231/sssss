-- Keys without an account: a key session walks through N checkpoints (work.ink / lootlabs)
-- and ends with a key locked to one device (HWID). Replaces the unfinished link gate.

drop function public.start_key_gate(int);
drop function public.issue_key_for_gate(text);
drop function public.admin_set_key_provider(text, int, boolean, text, text, text);
drop function public.admin_key_config();
drop function app.assert_can_claim(public.profiles, int);
drop table public.key_gates;

alter table public.site_settings
  drop column key_provider, drop column lootlabs_tier, drop column key_strict, drop column key_note,
  add column checkpoints_24 int not null default 1 check (checkpoints_24 between 1 and 5),
  add column checkpoints_48 int not null default 2 check (checkpoints_48 between 1 and 10),
  add column min_seconds    int not null default 10 check (min_seconds between 0 and 120),
  alter column max_devices set default 1;
update public.site_settings set max_devices = 1 where id;

alter table public.private_config drop column workink_token,
  add column ip_salt text not null default encode(extensions.gen_random_bytes(16), 'hex');

create table public.checkpoints (
  id         uuid primary key default gen_random_uuid(),
  position   int  not null default 1 check (position between 1 and 99),
  provider   text not null check (provider in ('workink', 'lootlabs')),
  url        text not null check (url ~ '^https://' and length(url) < 500),
  link_id    text,              -- work.ink link number, remembered from the first completion
  enabled    boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.key_sessions (
  token      text primary key default encode(extensions.gen_random_bytes(18), 'hex'),
  device     text,              -- SHA-256 of the HWID when the link came from the loader
  ip         text not null,     -- salted hash
  hours      int  not null default 24 check (hours in (24, 48)),
  step       int  not null default 0,
  checkpoint uuid references public.checkpoints on delete set null,
  pass       text,              -- hash of the one-time secret of the open checkpoint
  opened_at  timestamptz,
  key_id     uuid references public.access_keys on delete cascade,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '2 hours'
);
create index key_sessions_ip on public.key_sessions (ip, created_at);

create table public.used_proofs (proof text primary key, used_at timestamptz not null default now());

create table public.banned_devices (
  device     text primary key,
  created_at timestamptz not null default now()
);
create index key_devices_device on public.key_devices (device);

-- ---------------------------------------------------------------- helpers
create function app.device_hash(p text) returns text
language sql immutable set search_path = '' as $$
  select case when coalesce(p, '') = '' then null else encode(extensions.digest(p, 'sha256'), 'hex') end
$$;

create function app.steps_needed(p_hours int) returns int
language sql stable security definer set search_path = '' as $$
  select case when not exists (select 1 from public.checkpoints where enabled) then 0
              when p_hours = 48 then s.checkpoints_48 else s.checkpoints_24 end
    from public.site_settings s
$$;

create function app.session_json(s public.key_sessions) returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object('ok', true, 'step', s.step, 'total', app.steps_needed(s.hours), 'hours', s.hours,
    'device', s.device is not null, 'key', k.key, 'expires_at', k.expires_at)
    from (select 1) x left join public.access_keys k on k.id = s.key_id
$$;

create function app.session_finish(p_token text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; k public.access_keys;
begin
  select * into s from public.key_sessions where token = p_token for update;
  perform pg_advisory_xact_lock(hashtext(s.ip));
  if (select count(*) from public.key_sessions where ip = s.ip and key_id is not null and created_at > now() - interval '24 hours') >= 10 then
    return json_build_object('ok', false, 'error', 'Too many keys from your network today. Try again tomorrow');
  end if;
  insert into public.access_keys (key, hours, expires_at)
  values (app.new_key(s.hours), s.hours, now() + make_interval(hours => s.hours)) returning * into k;
  if s.device is not null then
    insert into public.key_devices (key_id, device) values (k.id, s.device);
  end if;
  update public.key_sessions set key_id = k.id, pass = null where token = p_token returning * into s;
  return app.session_json(s);
end $$;

-- ---------------------------------------------------------------- called by the Edge Function only
create function public.key_plans() returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object('ok', true, 'steps_24', app.steps_needed(24), 'steps_48', app.steps_needed(48))
$$;

create function public.key_start(p_device text, p_ip text) returns json
language plpgsql security definer set search_path = '' as $$
declare
  d text := app.device_hash(p_device);
  i text := encode(extensions.digest((select ip_salt from public.private_config) || coalesce(p_ip, ''), 'sha256'), 'hex');
  k public.access_keys;
  s public.key_sessions;
begin
  if exists (select 1 from public.banned_devices where device = d) then
    return json_build_object('ok', false, 'error', 'This device is banned');
  end if;
  if (select count(*) from public.key_sessions where ip = i and created_at > now() - interval '1 hour') >= 40 then
    return json_build_object('ok', false, 'error', 'Too many attempts. Try again in an hour');
  end if;
  delete from public.key_sessions where created_at < now() - interval '3 days';
  delete from public.used_proofs where used_at < now() - interval '3 days';
  if d is not null then
    select a.* into k from public.access_keys a join public.key_devices kd on kd.key_id = a.id
     where kd.device = d and a.expires_at > now() order by (a.revoked_at is null) desc, a.expires_at desc limit 1;
    if k.revoked_at is not null then
      return json_build_object('ok', false, 'error', 'Your last key was revoked. Try again when it would have expired');
    end if;
  end if;
  insert into public.key_sessions (device, ip, hours, key_id) values (d, i, coalesce(k.hours, 24), k.id) returning * into s;
  return json_build_object('ok', true, 'token', s.token);
end $$;

create function public.key_status(p_token text) returns json
language plpgsql stable security definer set search_path = '' as $$
declare s public.key_sessions;
begin
  select * into s from public.key_sessions where token = p_token;
  if not found or (s.key_id is null and s.expires_at <= now()) then
    return json_build_object('ok', false, 'error', 'This key link expired. Start again');
  end if;
  return app.session_json(s);
end $$;

-- opens the next checkpoint and makes its one-time secret; without checkpoints the key is issued now
create function public.key_open(p_token text, p_hours int) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; c public.checkpoints; n int; secret text;
begin
  select * into s from public.key_sessions where token = p_token for update;
  if not found or (s.key_id is null and s.expires_at <= now()) then
    return json_build_object('ok', false, 'error', 'This key link expired. Start again');
  end if;
  if s.key_id is not null then return app.session_json(s); end if;
  if s.step = 0 and p_hours in (24, 48) then
    update public.key_sessions set hours = p_hours where token = p_token returning * into s;
  end if;
  select count(*) into n from public.checkpoints where enabled;
  if n = 0 then
    if s.hours = 48 then return json_build_object('ok', false, 'error', '48h keys are not available right now'); end if;
    return app.session_finish(p_token);
  end if;
  if s.step >= app.steps_needed(s.hours) then return app.session_finish(p_token); end if;
  select * into c from public.checkpoints where enabled order by position, created_at, id offset s.step % n limit 1;
  secret := encode(extensions.gen_random_bytes(18), 'hex');
  update public.key_sessions set checkpoint = c.id, pass = app.device_hash(secret), opened_at = now() where token = p_token;
  return json_build_object('ok', true, 'provider', c.provider, 'link', c.url, 'pass', secret);
end $$;

-- which provider has to confirm this return visit
create function public.key_expect(p_token text, p_pass text) returns json
language plpgsql stable security definer set search_path = '' as $$
declare s public.key_sessions; c public.checkpoints;
begin
  select * into s from public.key_sessions where token = p_token;
  if not found or s.pass is null or s.expires_at <= now() or s.pass is distinct from app.device_hash(p_pass) then
    return json_build_object('ok', false, 'error', 'This checkpoint was already used or has expired');
  end if;
  if s.opened_at > now() - make_interval(secs => (select min_seconds from public.site_settings)) then
    return json_build_object('ok', false, 'error', 'That was too fast. Open the checkpoint again and finish every step');
  end if;
  select * into c from public.checkpoints where id = s.checkpoint;
  if not found then return json_build_object('ok', false, 'error', 'This checkpoint was removed. Open the next one'); end if;
  return json_build_object('ok', true, 'provider', c.provider);
end $$;

create function public.key_pass(p_token text, p_pass text, p_proof text, p_link_id text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; c public.checkpoints; e json; n int;
begin
  perform 1 from public.key_sessions where token = p_token for update;
  e := public.key_expect(p_token, p_pass);
  if not (e ->> 'ok')::boolean then return e; end if;
  select * into s from public.key_sessions where token = p_token;
  select * into c from public.checkpoints where id = s.checkpoint for update;
  if c.provider = 'workink' then
    if coalesce(p_proof, '') = '' or coalesce(p_link_id, '') = '' then
      return json_build_object('ok', false, 'error', 'work.ink did not confirm this checkpoint');
    end if;
    if c.link_id is null then
      update public.checkpoints set link_id = p_link_id where id = c.id;
    elsif c.link_id <> p_link_id then
      return json_build_object('ok', false, 'error', 'That token belongs to a different link');
    end if;
    insert into public.used_proofs (proof) values (app.device_hash(p_proof)) on conflict do nothing;
    get diagnostics n = row_count;
    if n = 0 then return json_build_object('ok', false, 'error', 'This checkpoint was already used'); end if;
  end if;
  update public.key_sessions set step = step + 1, pass = null, checkpoint = null where token = p_token returning * into s;
  if s.step >= app.steps_needed(s.hours) then return app.session_finish(p_token); end if;
  return app.session_json(s);
end $$;

create function public.key_secret() returns text
language sql stable security definer set search_path = '' as $$ select lootlabs_token from public.private_config $$;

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

-- ---------------------------------------------------------------- accounts: VIP and staff skip the checkpoints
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
  return app.do_issue_key(me.id, p_hours);
end $$;

-- ---------------------------------------------------------------- admin
create function public.admin_key_config(p_lootlabs text default '') returns json
language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  if coalesce(p_lootlabs, '') <> '' then update public.private_config set lootlabs_token = trim(p_lootlabs) where id; end if;
  return json_build_object('lootlabs_set', (select lootlabs_token <> '' from public.private_config));
end $$;

create function public.admin_reset_hwid(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  delete from public.key_devices where key_id = p_id;
end $$;

create function public.admin_ban_hwid(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  if not exists (select 1 from public.key_devices where key_id = p_id) then raise exception 'This key has not been used on a device yet'; end if;
  insert into public.banned_devices (device) select device from public.key_devices where key_id = p_id on conflict do nothing;
  update public.access_keys set revoked_at = coalesce(revoked_at, now()) where id = p_id;
end $$;

-- ---------------------------------------------------------------- permissions
do $$
declare t text; f record;
begin
  foreach t in array array['checkpoints', 'key_sessions', 'used_proofs', 'banned_devices'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
  for f in select p.oid::regprocedure as sig, p.proname from pg_proc p where p.pronamespace = 'public'::regnamespace
     and p.proname in ('key_plans', 'key_start', 'key_status', 'key_open', 'key_expect', 'key_pass', 'key_secret',
       'admin_key_config', 'admin_reset_hwid', 'admin_ban_hwid') loop
    execute format('revoke all on function %s from public, anon, authenticated', f.sig);
    execute format('grant execute on function %s to %I', f.sig, case when f.proname like 'admin%' then 'authenticated' else 'service_role' end);
  end loop;
end $$;
revoke all on all functions in schema app from public, anon, authenticated;
grant execute on function app.is_admin(), app.is_staff() to anon, authenticated;

grant select, insert, update, delete on public.checkpoints to authenticated;
grant select on public.key_devices to authenticated;
grant select, delete on public.banned_devices to authenticated;
create policy "admin checkpoints" on public.checkpoints    for all    using (app.is_admin()) with check (app.is_admin());
create policy "admin devices"     on public.key_devices    for select using (app.is_admin());
create policy "admin bans"        on public.banned_devices for all    using (app.is_admin()) with check (app.is_admin());
