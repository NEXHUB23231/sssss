-- Shop: a Lifetime key for Robux. The player buys a game pass; when Roblox shows the purchase the key
-- comes at once, otherwise the order waits for the admin. A Lifetime key has hours = 0.
alter table public.access_keys drop constraint access_keys_hours_check, add constraint access_keys_hours_check check (hours in (0, 24, 48)),
  drop constraint access_keys_method_check, add constraint access_keys_method_check check (method in ('workink', 'lootlabs', 'linkvertise', 'rank', 'admin', 'free', 'robux'));
alter table public.key_sessions drop constraint key_sessions_hours_check, add constraint key_sessions_hours_check check (hours in (0, 24, 48));
alter table public.site_settings add column shop_open boolean not null default false,
  add column robux_pass text not null default '' check (robux_pass ~ '^[0-9]{0,20}$'),
  add column robux_price int not null default 0 check (robux_price between 0 and 1000000);

create table public.orders (
  id          uuid primary key default gen_random_uuid(),
  token       text not null unique default encode(extensions.gen_random_bytes(24), 'hex'),
  roblox_id   text not null check (roblox_id ~ '^[0-9]{1,20}$'),
  roblox_name text not null check (roblox_name ~ '^[A-Za-z0-9_]{1,30}$'),
  email       text not null default '' check (email = '' or (length(email) <= 254 and email ~ '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$')),
  pass        text not null,
  price       int  not null,
  had_pass    boolean, -- before the order; null when Roblox did not say
  status      text not null default 'open' check (status in ('open', 'waiting', 'done', 'rejected')),
  key_id      uuid references public.access_keys on delete set null,
  ip          text not null,
  created_at  timestamptz not null default now()
);
create index orders_status on public.orders (status, created_at desc);
alter table public.orders enable row level security;
revoke all on public.orders from anon, authenticated;

create or replace function app.new_key(p_hours int) returns text
language plpgsql volatile security definer set search_path = '' as $$
declare
  letters constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  bytes bytea := extensions.gen_random_bytes(20);
  k text := 'NEXUS-' || case when p_hours = 0 then 'LIFE' else p_hours::text end;
begin
  for i in 0..19 loop
    if i % 5 = 0 then k := k || '-'; end if;
    k := k || substr(letters, (get_byte(bytes, i) & 31) + 1, 1);
  end loop;
  return k;
end $$;
create function app.key_end(p_hours int) returns timestamptz language sql stable set search_path = '' as $$
  select case when p_hours = 0 then timestamptz '9999-12-31 00:00+00' else now() + make_interval(hours => p_hours) end
$$;

-- a Lifetime key is never turned into a 24h one
create or replace function app.renew(p_id uuid, p_hours int, p_method text) returns public.access_keys
language plpgsql security definer set search_path = '' as $$
declare k public.access_keys;
begin
  select * into k from public.access_keys where id = p_id and hours = 0 and revoked_at is null;
  if found then return k; end if;
  update public.access_keys set hours = p_hours, expires_at = greatest(expires_at, now()) + make_interval(hours => p_hours),
    method = coalesce(p_method, method), renewals = renewals + 1, renewed_at = now()
   where id = p_id and revoked_at is null returning * into k;
  if k.id is not null then
    insert into public.key_days (day, renewed) values ((now() at time zone 'utc')::date, 1) on conflict (day) do update set renewed = public.key_days.renewed + 1;
  end if;
  return k;
end $$;

create or replace function public.admin_create_keys(p_hours int, p_count int, p_username text) returns setof public.access_keys
language plpgsql security definer set search_path = '' as $$
declare target uuid;
begin
  perform app.require_admin();
  if p_count not between 1 and 50 then raise exception 'Generate between 1 and 50 keys at a time'; end if;
  if p_hours is null or p_hours not in (0, 24, 48) then raise exception 'Choose 24h, 48h or Lifetime'; end if;
  if coalesce(p_username, '') <> '' then
    select id into target from public.profiles where lower(username) = lower(trim(p_username));
    if target is null then raise exception 'No user named %', p_username; end if;
    perform app.notify(target, 'You received a key', format('A %s key is waiting in your account.', case when p_hours = 0 then 'Lifetime' else p_hours || 'h' end));
  end if;
  return query insert into public.access_keys (key, user_id, hours, created_by, expires_at)
    select app.new_key(p_hours), target, p_hours, auth.uid(), app.key_end(p_hours)
      from generate_series(1, p_count) returning *;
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
  -- no seconds_left: the loader shows "Lifetime"
  return json_build_object('ok', true, 'expires_at', k.expires_at,
    'seconds_left', case when k.hours > 0 then floor(extract(epoch from k.expires_at - now())) end);
end $$;

create function app.order_json(o public.orders) returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object('ok', true, 'token', o.token, 'status', case when o.status = 'done' and (k.id is null or k.revoked_at is not null) then 'rejected' else o.status end,
    'roblox_id', o.roblox_id, 'roblox_name', o.roblox_name, 'pass', o.pass, 'price', o.price, 'email', o.email <> '', 'instant', o.had_pass is false,
    'key', case when o.status = 'done' and k.revoked_at is null then k.key end)
    from (select 1) x left join public.access_keys k on k.id = o.key_id
$$;
create function app.order_key(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare o public.orders; k public.access_keys;
begin
  select * into o from public.orders where id = p_id for update;
  if o.status = 'done' then return; end if;
  insert into public.access_keys (key, hours, expires_at, method, roblox_id, roblox_name)
    values (app.new_key(0), 0, app.key_end(0), 'robux', o.roblox_id, o.roblox_name) returning * into k;
  update public.orders set status = 'done', key_id = k.id where id = p_id;
end $$;

-- called by the API only, which asks Roblox about the account and the pass
create function public.shop_start(p_roblox_id text, p_roblox_name text, p_had_pass boolean, p_ip text) returns json
language plpgsql security definer set search_path = '' as $$
declare
  c public.site_settings; o public.orders;
  i text := encode(extensions.digest((select ip_salt from public.private_config) || coalesce(p_ip, ''), 'sha256'), 'hex');
begin
  select * into c from public.site_settings;
  if not c.shop_open or c.robux_pass = '' then return json_build_object('ok', false, 'error', 'The shop is closed right now'); end if;
  if (select count(*) from public.orders where ip = i and created_at > now() - interval '1 hour') >= 10 then
    return json_build_object('ok', false, 'error', 'Too many orders. Try again in an hour');
  end if;
  delete from public.orders where status = 'open' and created_at < now() - interval '7 days';
  insert into public.orders (roblox_id, roblox_name, pass, price, had_pass, ip)
    values (p_roblox_id, p_roblox_name, c.robux_pass, c.robux_price, p_had_pass, i) returning * into o;
  return app.order_json(o);
end $$;
-- p_has_pass: true, false, or null when the inventory is private
create function public.shop_check(p_token text, p_has_pass boolean) returns json
language plpgsql security definer set search_path = '' as $$
declare o public.orders;
begin
  select * into o from public.orders where token = p_token;
  if not found then return json_build_object('ok', false, 'error', 'This order does not exist'); end if;
  if o.status in ('open', 'waiting') then
    perform pg_advisory_xact_lock(hashtext('order' || o.roblox_id));
    if p_has_pass is false then
      return json_build_object('ok', false, 'error', 'Roblox does not show this purchase yet. Buy the pass, wait a minute and check again');
    elsif p_has_pass and o.had_pass is false and not exists (select 1 from public.orders where roblox_id = o.roblox_id and pass = o.pass and status = 'done') then
      perform app.order_key(o.id); -- bought after the order was made, so it is this order
    else
      update public.orders set status = 'waiting' where id = o.id and status = 'open';
    end if;
    select * into o from public.orders where id = o.id;
  end if;
  return app.order_json(o);
end $$;
create function public.shop_order(p_token text) returns json
language sql stable security definer set search_path = '' as $$
  select coalesce((select app.order_json(o) from public.orders o where o.token = p_token), json_build_object('ok', false, 'error', 'This order does not exist'))
$$;
create function public.shop_email(p_token text, p_email text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if trim(p_email) !~ '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$' or length(trim(p_email)) > 254 then raise exception 'This email address does not look right'; end if;
  update public.orders set email = trim(p_email) where token = p_token and status <> 'rejected';
  if not found then raise exception 'This order does not exist'; end if;
end $$;

create function public.admin_orders() returns table (id uuid, roblox_id text, roblox_name text, email text, price int, pass text, had_pass boolean, status text, created_at timestamptz, key text)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform app.require_admin();
  return query select o.id, o.roblox_id, o.roblox_name, o.email, o.price, o.pass, o.had_pass, o.status, o.created_at, k.key
    from public.orders o left join public.access_keys k on k.id = o.key_id
   where o.status <> 'open' order by (o.status = 'waiting') desc, o.created_at desc limit 300;
end $$;
create function public.admin_order_set(p_id uuid, p_paid boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  if p_paid then perform app.order_key(p_id);
  else update public.orders set status = 'rejected' where id = p_id and status = 'waiting'; end if;
end $$;

revoke all on function app.key_end(int), app.order_json(public.orders), app.order_key(uuid) from public, anon, authenticated;
revoke all on function public.shop_start(text, text, boolean, text), public.shop_check(text, boolean) from public, anon, authenticated;
grant execute on function public.shop_start(text, text, boolean, text), public.shop_check(text, boolean) to service_role;
revoke all on function public.shop_order(text), public.shop_email(text, text) from public;
grant execute on function public.shop_order(text), public.shop_email(text, text) to anon, authenticated, service_role;
revoke all on function public.admin_orders(), public.admin_order_set(uuid, boolean) from public, anon;
grant execute on function public.admin_orders(), public.admin_order_set(uuid, boolean) to authenticated;
