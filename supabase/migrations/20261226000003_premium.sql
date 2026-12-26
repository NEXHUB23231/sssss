-- Premium: its own loader and menu, sold for a week, a month, 3 months or forever, with a 24 hour trial.
-- Buying again adds the time to the same key.
alter table public.access_keys add column premium boolean not null default false, add column plan text not null default '',
  drop constraint access_keys_hours_check, add constraint access_keys_hours_check check (hours in (0, 24, 48, 168, 720, 2160)),
  drop constraint access_keys_method_check, add constraint access_keys_method_check check (method in ('workink', 'lootlabs', 'linkvertise', 'rank', 'admin', 'free', 'robux', 'trial'));
alter table public.key_sessions drop constraint key_sessions_hours_check, add constraint key_sessions_hours_check check (hours in (0, 24, 48, 168, 720, 2160));
alter table public.site_settings add column trial_on boolean not null default true;

create table public.premium_plans (
  id text primary key, name text not null, hours int not null, position int not null,
  price int not null default 0 check (price between 0 and 1000000),
  pass text not null default '' check (pass ~ '^[0-9]{0,20}$')
);
create unique index premium_plans_pass on public.premium_plans (pass) where pass <> ''; -- the pass says which plan was bought
insert into public.premium_plans (id, name, hours, position) values
  ('week', '1 week', 168, 1), ('month', '1 month', 720, 2), ('quarter', '3 months', 2160, 3), ('life', 'Lifetime', 0, 4);
alter table public.premium_plans enable row level security;
create policy "everyone sees the plans" on public.premium_plans for select using (true);
revoke insert, update, delete, truncate on public.premium_plans from anon, authenticated;

alter table public.orders add column plan text not null default 'life' references public.premium_plans, add column done_at timestamptz;

create table public.trials (
  roblox_id text primary key, device text not null unique, ip text not null, created_at timestamptz not null default now()
);
create index trials_ip on public.trials (ip, created_at);
alter table public.trials enable row level security;
revoke all on public.trials from anon, authenticated;

create function app.new_premium_key() returns text language sql volatile security definer set search_path = '' as $$
  select 'NEXUS-PREMIUM' || substr(app.new_key(24), 9)
$$;
-- Adds a plan to the player's Premium key, or makes the key.
create function app.give_premium(p_roblox_id text, p_roblox_name text, p_plan text, p_method text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare p public.premium_plans; k public.access_keys;
begin
  select * into p from public.premium_plans where id = p_plan;
  select * into k from public.access_keys where premium and roblox_id = p_roblox_id and revoked_at is null order by expires_at desc limit 1 for update;
  if k.id is null then
    insert into public.access_keys (key, hours, expires_at, method, roblox_id, roblox_name, premium, plan)
      values (app.new_premium_key(), p.hours, app.key_end(p.hours), p_method, p_roblox_id, p_roblox_name, true, p.name) returning * into k;
  elsif k.hours > 0 then
    update public.access_keys set hours = p.hours, plan = p.name, method = p_method, renewals = renewals + 1, renewed_at = now(),
      expires_at = case when p.hours = 0 then app.key_end(0) else greatest(expires_at, now()) + make_interval(hours => p.hours) end where id = k.id;
  end if;
  return k.id;
end $$;

create or replace function app.order_key(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare o public.orders;
begin
  select * into o from public.orders where id = p_id for update;
  if not found or o.status = 'done' then return; end if;
  update public.orders set status = 'done', done_at = now(), key_id = app.give_premium(o.roblox_id, o.roblox_name, o.plan, 'robux') where id = p_id;
end $$;
create or replace function app.order_json(o public.orders) returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object('ok', true, 'token', o.token, 'status', case when o.status = 'done' and (k.id is null or k.revoked_at is not null) then 'rejected' else o.status end,
    'roblox_id', o.roblox_id, 'roblox_name', o.roblox_name, 'pass', o.pass, 'price', o.price, 'email', o.email <> '', 'instant', o.had_pass is false, 'owned', o.had_pass is true,
    'plan', (select name from public.premium_plans where id = o.plan), 'expires_at', case when k.hours > 0 then k.expires_at end,
    'key', case when o.status = 'done' and k.revoked_at is null then k.key end)
    from (select 1) x left join public.access_keys k on k.id = o.key_id
$$;

drop function public.shop_start(text, text, boolean, text);
create function public.shop_start(p_plan text, p_roblox_id text, p_roblox_name text, p_had_pass boolean, p_ip text) returns json
language plpgsql security definer set search_path = '' as $$
declare
  p public.premium_plans; o public.orders;
  i text := encode(extensions.digest((select ip_salt from public.private_config) || coalesce(p_ip, ''), 'sha256'), 'hex');
begin
  select * into p from public.premium_plans where id = p_plan and pass <> '' and price > 0;
  if p.id is null or not (select shop_open from public.site_settings) then return json_build_object('ok', false, 'error', 'The shop is closed right now'); end if;
  if exists (select 1 from public.access_keys where premium and hours = 0 and roblox_id = p_roblox_id and revoked_at is null) then
    return json_build_object('ok', false, 'error', 'This account already has Lifetime Premium');
  end if;
  if (select count(*) from public.orders where ip = i and created_at > now() - interval '1 hour') >= 10 then
    return json_build_object('ok', false, 'error', 'Too many orders. Try again in an hour');
  end if;
  delete from public.orders where status = 'open' and created_at < now() - interval '7 days';
  insert into public.orders (plan, roblox_id, roblox_name, pass, price, had_pass, ip)
    values (p.id, p_roblox_id, p_roblox_name, p.pass, p.price, p_had_pass, i) returning * into o;
  return app.order_json(o);
end $$;
create or replace function public.shop_check(p_token text, p_has_pass boolean) returns json
language plpgsql security definer set search_path = '' as $$
declare o public.orders;
begin
  select * into o from public.orders where token = p_token;
  if not found then return json_build_object('ok', false, 'error', 'This order does not exist'); end if;
  if o.status in ('open', 'waiting') then
    perform pg_advisory_xact_lock(hashtext('order' || o.roblox_id));
    if p_has_pass is false then
      return json_build_object('ok', false, 'error', 'Roblox does not show this purchase yet. Buy the pass, wait a minute and check again');
    -- bought after this order was made, and no other order used this purchase
    elsif p_has_pass and o.had_pass is false and not exists (select 1 from public.orders d where d.roblox_id = o.roblox_id and d.pass = o.pass and d.status = 'done' and d.done_at > o.created_at) then
      perform app.order_key(o.id);
    else
      update public.orders set status = 'waiting' where id = o.id and status = 'open';
    end if;
    select * into o from public.orders where id = o.id;
  end if;
  return app.order_json(o);
end $$;

-- called by the API for the Premium loader: once for each Roblox account and device
create function public.trial_start(p_device text, p_roblox_id text, p_roblox_name text, p_ip text) returns json
language plpgsql security definer set search_path = '' as $$
declare
  d text := app.device_hash(p_device); k public.access_keys;
  i text := encode(extensions.digest((select ip_salt from public.private_config) || coalesce(p_ip, ''), 'sha256'), 'hex');
begin
  if not (select trial_on from public.site_settings) then return json_build_object('ok', false, 'error', 'There is no trial right now'); end if;
  if d is null then return json_build_object('ok', false, 'error', 'Device not recognised'); end if;
  if exists (select 1 from public.banned_devices where device = d) then return json_build_object('ok', false, 'error', 'This device is banned'); end if;
  perform pg_advisory_xact_lock(hashtext('trial' || i));
  if exists (select 1 from public.trials where roblox_id = p_roblox_id or device = d) then return json_build_object('ok', false, 'error', 'You already used your trial'); end if;
  if exists (select 1 from public.access_keys where premium and roblox_id = p_roblox_id and revoked_at is null and expires_at > now()) then
    return json_build_object('ok', false, 'error', 'You already have Premium');
  end if;
  if (select count(*) from public.trials where ip = i and created_at > now() - interval '30 days') >= 2 then return json_build_object('ok', false, 'error', 'The trial was already used on your network'); end if;
  insert into public.trials (roblox_id, device, ip) values (p_roblox_id, d, i);
  insert into public.access_keys (key, hours, expires_at, method, roblox_id, roblox_name, premium, plan)
    values (app.new_premium_key(), 24, now() + interval '24 hours', 'trial', p_roblox_id, p_roblox_name, true, 'Trial') returning * into k;
  insert into public.key_devices (key_id, device) values (k.id, d);
  return json_build_object('ok', true, 'key', k.key);
exception when unique_violation then return json_build_object('ok', false, 'error', 'You already used your trial');
end $$;
-- the plan of a working Premium key, or null
create function public.premium_plan(p_key text) returns text language sql stable security definer set search_path = '' as $$
  select plan from public.access_keys k where key = upper(trim(p_key)) and premium and app.key_state(k) = 'active'
$$;

-- free keys: a Premium key is never renewed with checkpoints
create or replace function app.renew(p_id uuid, p_hours int, p_method text) returns public.access_keys
language plpgsql security definer set search_path = '' as $$
declare k public.access_keys;
begin
  select * into k from public.access_keys where id = p_id and hours = 0 and revoked_at is null;
  if found then return k; end if;
  -- more time for a Premium key does not change its plan
  update public.access_keys set expires_at = greatest(expires_at, now()) + make_interval(hours => p_hours), renewals = renewals + 1, renewed_at = now()
   where id = p_id and premium and revoked_at is null returning * into k;
  if found then return k; end if;
  update public.access_keys set hours = p_hours, expires_at = greatest(expires_at, now()) + make_interval(hours => p_hours),
    method = coalesce(p_method, method), renewals = renewals + 1, renewed_at = now()
   where id = p_id and revoked_at is null returning * into k;
  if k.id is not null then
    insert into public.key_days (day, renewed) values ((now() at time zone 'utc')::date, 1) on conflict (day) do update set renewed = public.key_days.renewed + 1;
  end if;
  return k;
end $$;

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
       where kd.device = d and a.revoked_at is null and not a.premium and app.key_delete_at(a) > now() order by a.expires_at desc limit 1;
    end if;
  end if;
  insert into public.key_sessions (device, ip, hours, key_id, renew, roblox_id, roblox_name)
  values (d, i, coalesce(k.hours, r.hours, 24), k.id, r.id, r.roblox_id, r.roblox_name) returning * into s;
  return json_build_object('ok', true, 'token', s.token);
end $$;

create or replace function public.key_account(p_token text, p_roblox_id text, p_roblox_name text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; k public.access_keys;
begin
  update public.key_sessions set roblox_id = p_roblox_id, roblox_name = p_roblox_name
   where token = p_token and key_id is null and expires_at > now() and (step = 0 or roblox_id is null) returning * into s;
  if not found then return json_build_object('ok', false, 'error', 'The Roblox account can no longer be changed. Start over to use another one'); end if;
  if s.step = 0 and s.renew is null then
    select a.* into k from public.access_keys a
     where a.roblox_id = p_roblox_id and a.revoked_at is null and app.key_delete_at(a) > now() and (not a.premium or a.expires_at > now())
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

create or replace function public.key_renew(p_token text, p_key text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; k public.access_keys;
begin
  select * into s from public.key_sessions where token = p_token for update;
  if not found or s.key_id is not null or s.expires_at <= now() then return json_build_object('ok', false, 'error', 'This key link expired. Start again'); end if;
  if s.step > 0 then return json_build_object('ok', false, 'error', 'Finish or start over the key you are getting now first'); end if;
  select * into k from public.access_keys where key = upper(trim(p_key));
  if not found or app.key_delete_at(k) <= now() then return json_build_object('ok', false, 'error', 'This key does not exist or was already deleted. Get a new one'); end if;
  if k.revoked_at is not null then return json_build_object('ok', false, 'error', 'This key was revoked and cannot be renewed'); end if;
  if k.premium then return json_build_object('ok', false, 'error', 'Premium is extended in the shop'); end if;
  if k.expires_at > now() then return json_build_object('ok', false, 'error', 'This key still works. You can renew it after it expires'); end if;
  update public.key_sessions set renew = k.id, hours = k.hours, roblox_id = coalesce(k.roblox_id, roblox_id), roblox_name = coalesce(k.roblox_name, roblox_name)
   where token = p_token returning * into s;
  return app.session_json(s);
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
  if app.key_state(k) = 'expired' and k.premium then return json_build_object('ok', false, 'error', 'Your Premium ran out. Extend it in the shop on our website'); end if;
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
  -- no seconds_left: the loader shows "Lifetime"
  return json_build_object('ok', true, 'premium', k.premium, 'expires_at', k.expires_at,
    'seconds_left', case when k.hours > 0 then floor(extract(epoch from k.expires_at - now())) end);
end $$;

create or replace function public.admin_create_keys(p_hours int, p_count int, p_username text) returns setof public.access_keys
language plpgsql security definer set search_path = '' as $$
declare target uuid;
begin
  perform app.require_admin();
  if p_count not between 1 and 50 then raise exception 'Generate between 1 and 50 keys at a time'; end if;
  if p_hours is null or p_hours not in (24, 48) then raise exception 'Choose 24h or 48h'; end if;
  if coalesce(p_username, '') <> '' then
    select id into target from public.profiles where lower(username) = lower(trim(p_username));
    if target is null then raise exception 'No user named %', p_username; end if;
    perform app.notify(target, 'You received a key', format('A %sh key is waiting in your account.', p_hours));
  end if;
  return query insert into public.access_keys (key, user_id, hours, created_by, expires_at)
    select app.new_key(p_hours), target, p_hours, auth.uid(), app.key_end(p_hours)
      from generate_series(1, p_count) returning *;
end $$;

create function public.admin_plan_set(p_id text, p_price int, p_pass text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  if p_pass <> '' and exists (select 1 from public.premium_plans where pass = p_pass and id <> p_id) then raise exception 'Every plan needs its own game pass'; end if;
  update public.premium_plans set price = p_price, pass = p_pass where id = p_id;
  if not found then raise exception 'This plan does not exist'; end if;
end $$;
create function public.admin_create_premium(p_plan text, p_count int) returns setof public.access_keys
language plpgsql security definer set search_path = '' as $$
declare p public.premium_plans;
begin
  perform app.require_admin();
  if p_count not between 1 and 50 then raise exception 'Generate between 1 and 50 keys at a time'; end if;
  select * into p from public.premium_plans where id = p_plan;
  if not found then raise exception 'This plan does not exist'; end if;
  return query insert into public.access_keys (key, hours, created_by, expires_at, premium, plan)
    select app.new_premium_key(), p.hours, auth.uid(), app.key_end(p.hours), true, p.name from generate_series(1, p_count) returning *;
end $$;
drop function public.admin_orders();
create function public.admin_orders() returns table (id uuid, roblox_id text, roblox_name text, email text, plan text, price int, pass text, had_pass boolean, status text, created_at timestamptz, key text)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform app.require_admin();
  return query select o.id, o.roblox_id, o.roblox_name, o.email, p.name, o.price, o.pass, o.had_pass, o.status, o.created_at, k.key
    from public.orders o join public.premium_plans p on p.id = o.plan left join public.access_keys k on k.id = o.key_id
   where o.status <> 'open' order by (o.status = 'waiting') desc, o.created_at desc limit 300;
end $$;

revoke all on function app.new_premium_key(), app.give_premium(text, text, text, text), app.order_json(public.orders), app.order_key(uuid) from public, anon, authenticated;
revoke all on function public.shop_start(text, text, text, boolean, text), public.trial_start(text, text, text, text), public.premium_plan(text) from public, anon, authenticated;
grant execute on function public.shop_start(text, text, text, boolean, text), public.trial_start(text, text, text, text), public.premium_plan(text) to service_role;
revoke all on function public.admin_plan_set(text, int, text), public.admin_create_premium(text, int), public.admin_orders() from public, anon;
grant execute on function public.admin_plan_set(text, int, text), public.admin_create_premium(text, int), public.admin_orders() to authenticated;
