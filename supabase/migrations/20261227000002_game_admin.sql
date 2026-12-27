-- Admin panel inside the game: who is online, keys, news, giveaways, polls, kicks, bans and closing the loader.
-- The panel is a public file, so every request carries an admin key that is checked here.
create table public.admin_keys (
  id uuid primary key default gen_random_uuid(), name text not null check (length(name) between 1 and 40),
  hash text not null unique, device text, created_at timestamptz not null default now(), last_used_at timestamptz
);
create table public.live_state (id boolean primary key default true check (id), closed boolean not null default false, reason text not null default '', changed_at timestamptz not null default now());
insert into public.live_state default values;
create table public.live_players (
  roblox_id text primary key check (roblox_id ~ '^[1-9][0-9]{0,19}$'), name text not null, display text not null default '', device text not null,
  game text not null default '', premium boolean not null default false, since timestamptz not null default now(), seen_at timestamptz not null default now()
);
create index live_players_seen on public.live_players (seen_at);
create table public.live_events (
  id uuid primary key default gen_random_uuid(), type text not null check (type in ('announcement', 'kick', 'key')),
  who text not null default 'Everyone' check (who in ('Everyone', 'Free', 'Premium')),
  target text, target_device text, -- one player; the device is known when the player was online
  data jsonb not null, created_at timestamptz not null default now(), expires_at timestamptz not null
);
create index live_events_open on public.live_events (expires_at);
create table public.live_bans (
  roblox_id text primary key, name text not null, reason text not null default '', ends_at timestamptz, devices text[] not null default '{}', created_at timestamptz not null default now()
);
create table public.giveaways (
  id uuid primary key default gen_random_uuid(), prize text not null, premium boolean not null, length text not null, winners int not null check (winners between 1 and 20),
  who text not null check (who in ('Everyone', 'Free', 'Premium')), ends_at timestamptz not null, ended boolean not null default false, winner_names text[] not null default '{}', created_at timestamptz not null default now()
);
create table public.giveaway_entries (
  giveaway_id uuid not null references public.giveaways on delete cascade, roblox_id text not null, name text not null, device text not null, ip text not null,
  primary key (giveaway_id, roblox_id), unique (giveaway_id, device)
);
create table public.polls (
  id uuid primary key default gen_random_uuid(), question text not null, options text[] not null check (cardinality(options) between 2 and 5),
  who text not null check (who in ('Everyone', 'Free', 'Premium')), ends_at timestamptz not null, ended boolean not null default false, created_at timestamptz not null default now()
);
create table public.poll_votes (
  poll_id uuid not null references public.polls on delete cascade, roblox_id text not null, device text not null, answer int not null,
  primary key (poll_id, roblox_id), unique (poll_id, device)
);
create table public.admin_log (id bigint generated always as identity primary key, by_name text not null, text text not null, icon text not null, at timestamptz not null default now());
alter table public.access_keys add column note text not null default '';

do $$ declare t text; begin
  foreach t in array array['admin_keys', 'live_state', 'live_players', 'live_events', 'live_bans', 'giveaways', 'giveaway_entries', 'polls', 'poll_votes', 'admin_log'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
  end loop;
end $$;

-- ------------------------------------------------------------------ helpers
create function app.live_hours(p text) returns int language plpgsql immutable set search_path = '' as $$
declare h int := case p when '24 hours' then 24 when '48 hours' then 48 when '1 week' then 168 when '1 month' then 720 when '3 months' then 2160 when 'Lifetime' then 0 end;
begin
  if h is null then raise exception 'Choose how long the key works'; end if;
  return h;
end $$;
create function app.live_span(p text) returns interval language plpgsql immutable set search_path = '' as $$
declare i interval := case p when '10 minutes' then interval '10 minutes' when '1 hour' then interval '1 hour' when '6 hours' then interval '6 hours'
  when '24 hours' then interval '24 hours' when '3 days' then interval '3 days' when '1 week' then interval '7 days' when '1 month' then interval '30 days' end;
begin
  if i is null then raise exception 'Choose how long it lasts'; end if;
  return i;
end $$;
create function app.unix(p timestamptz) returns bigint language sql immutable set search_path = '' as $$ select floor(extract(epoch from p))::bigint $$;

-- why this player may not use the loader, or null
create function app.live_block(p_roblox_id text, p_device text, p_closed boolean) returns jsonb
language sql stable security definer set search_path = '' as $$
  select x.j from (
    select 1 as n, jsonb_build_object('id', 'ban-' || b.roblox_id || '-' || app.unix(b.created_at), 'type', 'ban', 'reason', b.reason, 'until', app.unix(b.ends_at)) as j
      from public.live_bans b where (b.roblox_id = p_roblox_id or p_device = any (b.devices)) and (b.ends_at is null or b.ends_at > now())
    union all
    select 2, jsonb_build_object('id', 'closed-' || app.unix(s.changed_at), 'type', 'closed', 'reason', s.reason) from public.live_state s where s.closed and p_closed
  ) x order by x.n limit 1
$$;

-- A new key for a player. Premium time is added to the Premium key the player already has.
create function app.live_give(p_roblox_id text, p_name text, p_premium boolean, p_length text, p_title text) returns public.access_keys
language plpgsql security definer set search_path = '' as $$
declare k public.access_keys; h int := app.live_hours(p_length); d text; more boolean := false;
begin
  select device into d from public.live_players where roblox_id = p_roblox_id;
  if p_premium then
    select * into k from public.access_keys where premium and roblox_id = p_roblox_id and method <> 'trial' and revoked_at is null and expires_at > now() order by expires_at desc limit 1 for update;
    more := found;
    if more and k.hours > 0 then
      update public.access_keys set hours = case when h = 0 then 0 else hours end, plan = case when h = 0 then 'Lifetime' else plan end,
        expires_at = case when h = 0 then app.key_end(0) else expires_at + make_interval(hours => h) end, renewals = renewals + 1, renewed_at = now() where id = k.id returning * into k;
    end if;
  end if;
  if not more then
    insert into public.access_keys (key, hours, expires_at, method, roblox_id, roblox_name, premium, plan)
      values (case when p_premium then app.new_premium_key() else app.new_key(h) end, h, app.key_end(h), 'admin', p_roblox_id, p_name, p_premium, case when p_premium then p_length else '' end) returning * into k;
    -- the loader then opens as Premium by itself
    if p_premium and d is not null then insert into public.key_devices (key_id, device) values (k.id, d); end if;
  end if;
  insert into public.live_events (type, target, target_device, data, expires_at) values ('key', p_roblox_id, d, jsonb_build_object('title', p_title, 'key', k.key, 'plan', p_length,
    'text', case when more then p_length || ' was added to your Premium key.' when p_premium and d is not null then 'Premium is on for this device. Run the loader again.'
                 when p_premium then 'Copy it and paste it in the loader: Settings, Premium key.' else 'Copy it and paste it in the loader.' end), now() + interval '30 days');
  return k;
end $$;

create function app.giveaway_finish(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare g public.giveaways; e record; names text[] := '{}';
begin
  select * into g from public.giveaways where id = p_id and not ended for update skip locked;
  if not found then return; end if;
  for e in select x.* from public.giveaway_entries x where x.giveaway_id = g.id and app.live_block(x.roblox_id, x.device, false) is null order by random() limit g.winners loop
    perform app.live_give(e.roblox_id, e.name, g.premium, g.length, 'You won');
    names := names || e.name;
  end loop;
  update public.giveaways set ended = true, winner_names = names, ends_at = least(ends_at, now()) where id = g.id;
end $$;
create function app.live_tick() returns void language plpgsql security definer set search_path = '' as $$
declare g uuid;
begin
  for g in select id from public.giveaways where not ended and ends_at <= now() loop perform app.giveaway_finish(g); end loop;
  update public.polls set ended = true where not ended and ends_at <= now();
end $$;

-- ------------------------------------------------------------------ players
create function public.loader_gate(p_device text, p_roblox_id text, p_closed boolean) returns jsonb
language sql stable security definer set search_path = '' as $$ select app.live_block(p_roblox_id, app.device_hash(p_device), p_closed) $$;

-- Every open loader calls this about twice a minute: it says who is online and brings news back.
create function public.live(p_device text, p_id text, p_name text, p_display text default '', p_game text default '') returns json
language plpgsql security definer set search_path = '' as $$
declare d text := app.device_hash(left(p_device, 200)); b jsonb; prem boolean;
begin
  if d is null or p_id !~ '^[1-9][0-9]{0,19}$' or p_name !~ '^[A-Za-z0-9_]{1,30}$' then return '[]'::json; end if;
  b := app.live_block(p_id, d, true);
  if b is not null then
    delete from public.live_players where roblox_id = p_id and device = d;
    return json_build_array(b);
  end if;
  prem := public.device_premium(left(p_device, 200), p_id) is not null;
  -- somebody else cannot take over a player who is online
  insert into public.live_players as x (roblox_id, name, display, device, game, premium) values (p_id, p_name, left(coalesce(p_display, ''), 40), d, left(coalesce(p_game, ''), 80), prem)
    on conflict (roblox_id) do update set name = excluded.name, display = excluded.display, device = excluded.device, game = excluded.game, premium = excluded.premium, seen_at = now(),
      since = case when x.seen_at < now() - interval '3 minutes' then now() else x.since end
     where x.device = excluded.device or x.seen_at < now() - interval '3 minutes';
  if not found then return '[]'::json; end if;
  if exists (select 1 from public.giveaways where not ended and ends_at <= now()) or exists (select 1 from public.polls where not ended and ends_at <= now()) then perform app.live_tick(); end if;
  return (select coalesce(json_agg(e.j order by e.at), '[]'::json) from (
    select v.data || jsonb_build_object('id', v.id, 'type', v.type) as j, v.created_at as at from public.live_events v
     where v.expires_at > now() and (v.target = p_id and coalesce(v.target_device, d) = d or v.target is null and (v.who = 'Everyone' or (v.who = 'Premium') = prem))
    union all
    select jsonb_build_object('id', g.id, 'type', 'giveaway', 'prize', g.prize, 'winners', g.winners, 'endsAt', app.unix(g.ends_at),
        'joined', (select count(*) from public.giveaway_entries n where n.giveaway_id = g.id)), g.created_at
      from public.giveaways g where not g.ended and (g.who = 'Everyone' or (g.who = 'Premium') = prem) and not exists (select 1 from public.giveaway_entries n where n.giveaway_id = g.id and (n.roblox_id = p_id or n.device = d))
    union all
    select jsonb_build_object('id', p.id, 'type', 'poll', 'question', p.question, 'options', p.options), p.created_at
      from public.polls p where not p.ended and (p.who = 'Everyone' or (p.who = 'Premium') = prem) and not exists (select 1 from public.poll_votes n where n.poll_id = p.id and (n.roblox_id = p_id or n.device = d))
  ) e);
end $$;

create function app.poll_result(p_id uuid) returns json language sql stable security definer set search_path = '' as $$
  select json_agg((select count(*) from public.poll_votes v where v.poll_id = p.id and v.answer = o.n) order by o.n) from public.polls p, generate_series(1, cardinality(p.options)) o(n) where p.id = p_id
$$;
create function public.live_vote(p_device text, p_id text, p_poll text, p_answer int) returns json
language plpgsql security definer set search_path = '' as $$
declare d text := app.device_hash(p_device); p public.polls; l public.live_players;
begin
  select * into l from public.live_players where roblox_id = p_id and device = d and seen_at > now() - interval '5 minutes';
  if not found then return json_build_object('ok', false, 'error', 'Run the loader again to vote.'); end if;
  select * into p from public.polls where id::text = p_poll;
  if not found or p.ended or p.ends_at <= now() then return json_build_object('ok', false, 'error', 'This poll has ended.'); end if;
  if p.who <> 'Everyone' and (p.who = 'Premium') <> l.premium then return json_build_object('ok', false, 'error', 'This poll is not for you.'); end if;
  if p_answer is null or p_answer not between 1 and cardinality(p.options) then return json_build_object('ok', false, 'error', 'Pick one of the answers.'); end if;
  insert into public.poll_votes values (p.id, p_id, d, p_answer) on conflict do nothing;
  if not found then return json_build_object('ok', false, 'error', 'You already voted.'); end if;
  return json_build_object('ok', true, 'votes', app.poll_result(p.id));
end $$;
create function public.live_join(p_device text, p_id text, p_giveaway text, p_ip text) returns json
language plpgsql security definer set search_path = '' as $$
declare d text := app.device_hash(p_device); g public.giveaways; l public.live_players;
  i text := encode(extensions.digest((select ip_salt from public.private_config) || coalesce(p_ip, ''), 'sha256'), 'hex');
begin
  select * into l from public.live_players where roblox_id = p_id and device = d and seen_at > now() - interval '5 minutes';
  if not found then return json_build_object('ok', false, 'error', 'Run the loader again to join.'); end if;
  select * into g from public.giveaways where id::text = p_giveaway for update;
  if not found or g.ended or g.ends_at <= now() then return json_build_object('ok', false, 'error', 'It has ended.'); end if;
  if g.who <> 'Everyone' and (g.who = 'Premium') <> l.premium then return json_build_object('ok', false, 'error', 'This giveaway is not for you.'); end if;
  if (select count(*) from public.giveaway_entries where giveaway_id = g.id and ip = i) >= 2 then return json_build_object('ok', false, 'error', 'Your network already joined twice.'); end if;
  insert into public.giveaway_entries values (g.id, p_id, l.name, d, i) on conflict do nothing;
  if not found then return json_build_object('ok', false, 'error', 'You are already in.'); end if;
  return json_build_object('ok', true, 'joined', (select count(*) from public.giveaway_entries where giveaway_id = g.id));
end $$;

-- ------------------------------------------------------------------ the panel
-- p_data.user_id comes from the API, which looks the name up on Roblox.
create function public.game_admin(p_key text, p_device text, p_action text, p_data jsonb) returns json
language plpgsql security definer set search_path = '' as $$
declare
  a public.admin_keys; k public.access_keys; l public.live_players; b public.live_bans;
  hw text := app.device_hash(p_device); d jsonb := coalesce(p_data, '{}'::jsonb); r json := 'true'::json;
  usr text := left(trim(coalesce(d ->> 'user', '')), 30); uid text := d ->> 'user_id'; reason text := left(trim(coalesce(d ->> 'reason', '')), 200);
  len text := d ->> 'time'; prem boolean := coalesce(d ->> 'plan', '') = 'Premium'; who text := coalesce(d ->> 'who', 'Everyone');
  title text := left(trim(coalesce(d ->> 'title', '')), 60); body text := left(trim(coalesce(d ->> 'text', '')), 300);
  h int; n int; opts text[]; said text; pic text := 'key';
begin
  select * into a from public.admin_keys where hash = encode(extensions.digest(upper(trim(coalesce(p_key, ''))), 'sha256'), 'hex') for update;
  if not found then return json_build_object('ok', false, 'denied', true, 'error', 'Wrong admin key.'); end if;
  if hw is null then return json_build_object('ok', false, 'denied', true, 'error', 'Your device was not recognised.'); end if;
  if a.device is not null and a.device <> hw then return json_build_object('ok', false, 'denied', true, 'error', 'This admin key is locked to another device.'); end if;
  update public.admin_keys set device = hw, last_used_at = now() where id = a.id;
  if who not in ('Everyone', 'Free', 'Premium') then raise exception 'Choose who it is for'; end if;

  case p_action
  when 'login' then r := json_build_object('name', a.name); said := 'Opened the panel'; pic := 'user';
  when 'overview' then
    perform app.live_tick();
    delete from public.live_players where seen_at < now() - interval '2 days';
    delete from public.live_events where expires_at < now() - interval '30 days';
    r := json_build_object('online', (select count(*) from public.live_players where seen_at > now() - interval '90 seconds'),
      'keys', (select count(*) from public.access_keys where revoked_at is null and expires_at > now()),
      'premium', (select count(*) from public.access_keys where premium and revoked_at is null and expires_at > now()),
      'banned', (select count(*) from public.live_bans where ends_at is null or ends_at > now()),
      'closed', (select closed from public.live_state),
      'log', (select coalesce(json_agg(x), '[]') from (select x.by_name || ': ' || x.text as text, app.unix(x.at) as at, x.icon from public.admin_log x order by x.id desc limit 6) x));
  when 'players' then
    select coalesce(json_agg(x), '[]') into r from (select p.name as "user", coalesce(nullif(p.display, ''), p.name) as name, p.roblox_id as "userId", p.game, case when p.premium then 'Premium' else 'Free' end as plan, app.unix(p.since) as since
      from public.live_players p where p.seen_at > now() - interval '90 seconds' order by p.since desc limit 200) x;
  when 'keys' then
    select coalesce(json_agg(x), '[]') into r from (select q.key, case when q.premium then 'Premium' else 'Free' end as plan, case when q.hours = 0 then to_json('Lifetime'::text) else to_json(app.unix(q.expires_at)) end as ends, q.roblox_name as "user", q.note
      from public.access_keys q where q.revoked_at is null and q.expires_at > now() order by q.created_at desc limit 200) x;
  when 'news' then
    select coalesce(json_agg(x), '[]') into r from (select e.id, e.data ->> 'title' as title, e.data ->> 'text' as text, e.data ->> 'style' as style, (e.data ->> 'duration')::int as duration, e.who, app.unix(e.created_at) as at
      from public.live_events e where e.type = 'announcement' and e.target is null order by e.created_at desc limit 40) x;
  when 'bans' then
    select coalesce(json_agg(x), '[]') into r from (select q.name as "user", q.roblox_id as "userId", q.reason, case when q.ends_at is null then to_json('Forever'::text) else to_json(app.unix(q.ends_at)) end as ends
      from public.live_bans q where q.ends_at is null or q.ends_at > now() order by q.created_at desc limit 200) x;
  when 'giveaways' then
    perform app.live_tick();
    select coalesce(json_agg(x), '[]') into r from (select g.id, g.prize, g.winners, app.unix(g.ends_at) as "endsAt", g.ended, g.winner_names as "winnerNames", (select count(*) from public.giveaway_entries e where e.giveaway_id = g.id) as joined
      from public.giveaways g order by g.ended, g.created_at desc limit 40) x;
  when 'polls' then
    perform app.live_tick();
    select coalesce(json_agg(x), '[]') into r from (select p.id, p.question, p.options, app.poll_result(p.id) as votes, app.unix(p.ends_at) as "endsAt", p.ended from public.polls p order by p.ended, p.created_at desc limit 5) x;
  when 'log' then
    select coalesce(json_agg(x), '[]') into r from (select x.by_name || ': ' || x.text as text, app.unix(x.at) as at, x.icon from public.admin_log x order by x.id desc limit 60) x;

  when 'keys.create' then
    n := (d ->> 'amount')::numeric::int; h := app.live_hours(len);
    if n is null or n not between 1 and 50 then raise exception 'Make between 1 and 50 keys at a time'; end if;
    with made as (insert into public.access_keys (key, hours, expires_at, premium, plan, note)
      select case when prem then app.new_premium_key() else app.new_key(h) end, h, app.key_end(h), prem, case when prem then len else '' end, left(trim(coalesce(d ->> 'note', '')), 80) from generate_series(1, n) returning key)
      select json_agg(key) into r from made;
    said := n || ' x ' || case when prem then 'Premium' else 'Free' end || ' key, ' || len;
  when 'keys.give' then
    if uid is null then raise exception 'There is no Roblox account with that username'; end if;
    if app.live_block(uid, null, false) is not null then raise exception 'This player is banned'; end if;
    k := app.live_give(uid, usr, prem, len, 'You got a key');
    r := json_build_object('key', k.key); said := case when prem then 'Premium' else 'Free' end || ' key for ' || usr || ', ' || len; pic := 'gift';
  when 'keys.extend', 'keys.reset', 'keys.delete' then
    select * into k from public.access_keys where key = d ->> 'key' and revoked_at is null for update;
    if not found then raise exception 'This key no longer exists'; end if;
    if p_action = 'keys.extend' then
      h := app.live_hours(len);
      if k.hours > 0 then
        update public.access_keys set hours = case when h = 0 then 0 else hours end, plan = case when h = 0 and premium then 'Lifetime' else plan end, renewals = renewals + 1, renewed_at = now(),
          expires_at = case when h = 0 then app.key_end(0) else greatest(expires_at, now()) + make_interval(hours => h) end where id = k.id;
      end if;
      said := 'Added ' || len || ' to a key';
    elsif p_action = 'keys.reset' then
      if k.method = 'trial' then raise exception 'A trial key stays on its first device'; end if;
      delete from public.key_devices where key_id = k.id; said := 'Reset the PC of a key';
    else delete from public.access_keys where id = k.id; said := 'Deleted a key'; end if;
    said := said || coalesce(' of ' || k.roblox_name, '');

  when 'announce' then
    if title = '' or body = '' then raise exception 'Write a title and a text'; end if;
    if usr <> '' and uid is null then raise exception 'There is no Roblox account with that username'; end if;
    insert into public.live_events (type, who, target, data, expires_at) values ('announcement', case when usr = '' then who else 'Everyone' end, case when usr <> '' then uid end,
      jsonb_build_object('title', title, 'text', body, 'style', case when d ->> 'style' in ('Warning', 'Event') then d ->> 'style' else 'Info' end, 'duration', least(60, greatest(5, coalesce((d ->> 'duration')::numeric::int, 12)))),
      now() + case when usr = '' then interval '24 hours' else interval '7 days' end);
    said := case when usr = '' then 'Announcement: ' || title else 'Message to ' || usr end; pic := 'bell';
  when 'news.delete' then
    delete from public.live_events where id::text = d ->> 'id' and type = 'announcement'; said := 'Deleted an announcement'; pic := 'bell';

  when 'kick' then
    select * into l from public.live_players where lower(name) = lower(usr) and seen_at > now() - interval '90 seconds' limit 1;
    if not found then raise exception 'This player is not online'; end if;
    insert into public.live_events (type, target, target_device, data, expires_at) values ('kick', l.roblox_id, l.device, jsonb_build_object('reason', reason, 'fromGame', coalesce((d ->> 'fromGame')::boolean, false)), now() + interval '2 minutes');
    said := 'Kicked ' || l.name || case when reason <> '' then ': ' || reason else '' end; pic := 'user';
  when 'ban' then
    if uid is null then raise exception 'There is no Roblox account with that username'; end if;
    select * into b from public.live_bans where roblox_id = uid;
    if found and (b.ends_at is null or b.ends_at > now()) then raise exception 'This player is already banned'; end if;
    -- the devices too, so another account does not help. The admins' own devices are left out
    insert into public.live_bans (roblox_id, name, reason, ends_at, devices) values (uid, usr, reason, case when len = 'Forever' then null else now() + app.live_span(len) end,
      array(select x.device from (select device from public.live_players where roblox_id = uid union select device from public.key_devices where roblox_id = uid) x
        where x.device is not null and not exists (select 1 from public.admin_keys m where m.device = x.device)))
      on conflict (roblox_id) do update set name = excluded.name, reason = excluded.reason, ends_at = excluded.ends_at, devices = excluded.devices, created_at = now();
    said := 'Banned ' || usr || ', ' || len || case when reason <> '' then ': ' || reason else '' end; pic := 'lock';
  when 'unban' then
    delete from public.live_bans where lower(name) = lower(usr);
    if not found then raise exception 'This player is not banned'; end if;
    said := 'Unbanned ' || usr; pic := 'lock';
  when 'loader.close' then
    update public.live_state set closed = coalesce((d ->> 'closed')::boolean, false), reason = left(trim(coalesce(d ->> 'reason', '')), 200), changed_at = now();
    said := case when (d ->> 'closed')::boolean then 'Closed the loader' else 'Opened the loader' end; pic := 'shield';

  when 'giveaway.start' then
    perform app.live_hours(len);
    insert into public.giveaways (prize, premium, length, winners, who, ends_at) values (case when prem then 'Premium key, ' else 'Free key, ' end || len, prem, len, (d ->> 'winners')::numeric::int, who, now() + app.live_span(d ->> 'endsIn'));
    said := 'Giveaway: ' || case when prem then 'Premium key, ' else 'Free key, ' end || len; pic := 'gift';
  when 'giveaway.end' then
    perform app.giveaway_finish(id) from public.giveaways where id::text = d ->> 'id';
    said := 'Ended a giveaway'; pic := 'gift';
  when 'poll.start' then
    select array_agg(left(trim(x), 60)) into opts from jsonb_array_elements_text(d -> 'options') x where trim(x) <> '';
    if left(trim(coalesce(d ->> 'question', '')), 160) = '' or coalesce(cardinality(opts), 0) not between 2 and 5 then raise exception 'Write a question and at least two answers'; end if;
    insert into public.polls (question, options, who, ends_at) values (left(trim(d ->> 'question'), 160), opts, who, now() + app.live_span(d ->> 'endsIn'));
    said := 'Poll: ' || left(trim(d ->> 'question'), 80); pic := 'list';
  when 'poll.end' then
    update public.polls set ended = true, ends_at = least(ends_at, now()) where id::text = d ->> 'id'; said := 'Ended a poll'; pic := 'list';
  else raise exception 'Unknown action';
  end case;
  if said is not null then insert into public.admin_log (by_name, text, icon) values (a.name, said, pic); end if;
  return json_build_object('ok', true, 'answer', r);
exception when raise_exception or check_violation or invalid_text_representation or not_null_violation then
  return json_build_object('ok', false, 'error', case when sqlstate = 'P0001' then sqlerrm else 'Something in this form is wrong' end);
end $$;

-- ------------------------------------------------------------------ Admin > Game panel on the website
create function public.admin_game_keys() returns table (id uuid, name text, locked boolean, created_at timestamptz, last_used_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform app.require_admin();
  return query select k.id, k.name, k.device is not null, k.created_at, k.last_used_at from public.admin_keys k order by k.created_at;
end $$;
-- the key is shown once; only its hash is kept
create function public.admin_game_key_add(p_name text) returns text
language plpgsql security definer set search_path = '' as $$
declare k text := 'NEXUS-ADMIN' || substr(app.new_key(24), 9) || substr(app.new_key(24), 9);
begin
  perform app.require_admin();
  if (select count(*) from public.admin_keys) >= 20 then raise exception 'There can be 20 admin keys at most'; end if;
  insert into public.admin_keys (name, hash) values (left(trim(p_name), 40), encode(extensions.digest(k, 'sha256'), 'hex'));
  return k;
end $$;
create function public.admin_game_key_set(p_id uuid, p_action text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  if p_action = 'reset' then update public.admin_keys set device = null where id = p_id;
  elsif p_action = 'delete' then delete from public.admin_keys where id = p_id;
  else raise exception 'Unknown action'; end if;
end $$;

revoke all on function app.live_hours(text), app.live_span(text), app.unix(timestamptz), app.live_block(text, text, boolean), app.live_give(text, text, boolean, text, text),
  app.giveaway_finish(uuid), app.live_tick(), app.poll_result(uuid) from public, anon, authenticated;
revoke all on function public.loader_gate(text, text, boolean), public.live_vote(text, text, text, int), public.live_join(text, text, text, text), public.game_admin(text, text, text, jsonb), public.live(text, text, text, text, text) from public, anon, authenticated;
grant execute on function public.loader_gate(text, text, boolean), public.live_vote(text, text, text, int), public.live_join(text, text, text, text), public.game_admin(text, text, text, jsonb) to service_role;
grant execute on function public.live(text, text, text, text, text) to anon, service_role; -- players' loaders call it directly
revoke all on function public.admin_game_keys(), public.admin_game_key_add(text), public.admin_game_key_set(uuid, text) from public, anon;
grant execute on function public.admin_game_keys(), public.admin_game_key_add(text), public.admin_game_key_set(uuid, text) to authenticated;
