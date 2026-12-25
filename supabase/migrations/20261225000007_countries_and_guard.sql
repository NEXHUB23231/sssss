-- Players by country, and the VPN / ad blocker block on the key page.
create table public.players (
  roblox_id text primary key check (roblox_id ~ '^[1-9][0-9]{0,19}$'),
  country   text not null check (country ~ '^[A-Z]{2}$'),
  last_seen timestamptz not null default now()
);
alter table public.players enable row level security;
revoke all on public.players from anon, authenticated;
grant all on public.players to service_role;

create function public.player_seen(p_roblox_id text, p_country text) returns boolean
language sql security definer set search_path = '' as $$
  insert into public.players (roblox_id, country) values (p_roblox_id, p_country)
  on conflict (roblox_id) do update set country = excluded.country, last_seen = now() returning true
$$;

create function public.admin_countries() returns json
language plpgsql stable security definer set search_path = '' as $$
begin
  perform app.require_staff();
  return (select coalesce(json_agg(t), '[]') from
    (select country, count(*)::int n from public.players group by country order by n desc, country) t);
end $$;

-- answers of the VPN check, kept for a day under a salted hash of the address
create table public.ip_checks (
  ip         text primary key,
  vpn        boolean not null,
  checked_at timestamptz not null default now()
);
alter table public.ip_checks enable row level security;
revoke all on public.ip_checks from anon, authenticated;
grant all on public.ip_checks to service_role;
alter table public.private_config add column proxycheck_key text not null default '';
alter table public.site_settings
  add column block_vpn boolean not null default true,
  add column block_adblock boolean not null default true;

create function app.ip_hash(p_ip text) returns text language sql stable security definer set search_path = '' as $$
  select encode(extensions.digest((select ip_salt from public.private_config) || coalesce(p_ip, ''), 'sha256'), 'hex')
$$;
create function public.ip_check(p_ip text) returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object('key', (select proxycheck_key from public.private_config), 'vpn',
    (select vpn from public.ip_checks where ip = app.ip_hash(p_ip) and checked_at > now() - interval '1 day'))
$$;
create function public.ip_save(p_ip text, p_vpn boolean) returns boolean
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.ip_checks where checked_at < now() - interval '2 days';
  insert into public.ip_checks (ip, vpn) values (app.ip_hash(p_ip), p_vpn)
    on conflict (ip) do update set vpn = excluded.vpn, checked_at = now();
  return true;
end $$;

-- saves the proxycheck.io key when one is given; answers whether one is saved
create function public.admin_vpn_key(p_key text) returns boolean
language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  if coalesce(trim(p_key), '') <> '' then update public.private_config set proxycheck_key = trim(p_key) where id; end if;
  return (select proxycheck_key <> '' from public.private_config);
end $$;

revoke all on function public.player_seen(text, text), public.ip_check(text), public.ip_save(text, boolean), public.admin_countries(), public.admin_vpn_key(text) from public, anon, authenticated;
grant execute on function public.player_seen(text, text), public.ip_check(text), public.ip_save(text, boolean) to service_role;
grant execute on function public.admin_countries(), public.admin_vpn_key(text) to authenticated;
