-- More for the admin panel in the game: who joined a giveaway, bars that stay on the screen, scripts, settings, players.
alter table public.giveaway_entries add column if not exists joined_at timestamptz; -- unknown for older entries
alter table public.giveaway_entries alter column joined_at set default now();
-- p_data.user_id comes from the API, which looks the name up on Roblox.
create or replace function public.game_admin(p_key text, p_device text, p_action text, p_data jsonb) returns json
language plpgsql security definer set search_path = '' as $$
declare
  a public.admin_keys; k public.access_keys; l public.live_players; b public.live_bans;
  hw text := app.device_hash(p_device); d jsonb := coalesce(p_data, '{}'::jsonb); r json := 'true'::json;
  usr text := left(trim(coalesce(d ->> 'user', '')), 30); uid text := d ->> 'user_id'; reason text := left(trim(coalesce(d ->> 'reason', '')), 200);
  len text := d ->> 'time'; prem boolean := coalesce(d ->> 'plan', '') = 'Premium'; who text := coalesce(d ->> 'who', 'Everyone');
  title text := left(trim(coalesce(d ->> 'title', '')), 60); body text := left(trim(coalesce(d ->> 'text', '')), 600);
  h int; n int; opts text[]; said text; pic text := 'key'; gv public.giveaways; sc public.scripts; ent record; till timestamptz; find text := '%' || replace(replace(left(trim(coalesce(d ->> 'search', '')), 40), '%', ''), '_', '\_') || '%';
  place text := case when d ->> 'place' in ('bar', 'window') then d ->> 'place' else 'banner' end; link text := left(trim(coalesce(d ->> 'link', '')), 150);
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
    delete from public.live_players where seen_at < now() - interval '60 days';
    delete from public.live_events where expires_at < now() - interval '30 days';
    r := json_build_object('online', (select count(*) from public.live_players where seen_at > now() - interval '90 seconds'),
      'keys', (select count(*) from public.access_keys where revoked_at is null and expires_at > now()),
      'premium', (select count(*) from public.access_keys where premium and revoked_at is null and expires_at > now()),
      'banned', (select count(*) from public.live_bans where ends_at is null or ends_at > now()),
      'closed', (select closed from public.live_state),
      'settings', (select json_build_object('trial_on', x.trial_on, 'shop_open', x.shop_open, 'block_vpn', x.block_vpn) from public.site_settings x),
      'today', json_build_object('players', (select count(*) from public.live_players where seen_at >= date_trunc('day', now())), 'week', (select count(*) from public.live_players where seen_at > now() - interval '7 days'),
        'keys', (select coalesce(sum(x.made), 0) from public.key_days x where x.day = current_date)),
      'games', (select coalesce(json_agg(x), '[]') from (select p.game, count(*) as online from public.live_players p where p.seen_at > now() - interval '90 seconds' group by p.game order by 2 desc, 1 limit 8) x),
      'log', (select coalesce(json_agg(x), '[]') from (select x.by_name || ': ' || x.text as text, app.unix(x.at) as at, x.icon from public.admin_log x order by x.id desc limit 6) x));
  when 'players' then
    select coalesce(json_agg(x), '[]') into r from (select p.name as "user", coalesce(nullif(p.display, ''), p.name) as name, p.roblox_id as "userId", p.game, case when p.premium then 'Premium' else 'Free' end as plan, app.unix(p.since) as since
      from public.live_players p where p.seen_at > now() - interval '90 seconds' order by p.since desc limit 200) x;
  -- everyone from the last 60 days, newest first
  when 'people' then
    select coalesce(json_agg(x), '[]') into r from (select p.name as "user", coalesce(nullif(p.display, ''), p.name) as name, p.roblox_id as "userId", p.game, case when p.premium then 'Premium' else 'Free' end as plan, app.unix(p.seen_at) as seen,
        p.seen_at > now() - interval '90 seconds' as online
      from public.live_players p where p.name ilike find or p.display ilike find order by p.seen_at desc limit 200) x;
  when 'player' then
    select * into l from public.live_players where lower(name) = lower(usr) order by seen_at desc limit 1;
    uid := coalesce(l.roblox_id, (select q.roblox_id from public.key_devices q where lower(q.roblox_name) = lower(usr) order by q.last_seen desc nulls last limit 1));
    if uid is null then raise exception 'Nothing is known about this player yet'; end if;
    r := json_build_object('userId', uid, 'online', coalesce(l.seen_at > now() - interval '90 seconds', false), 'game', l.game, 'seen', app.unix(l.seen_at),
      'country', (select q.country from public.players q where q.roblox_id = uid),
      'executor', (select q.executor from public.key_devices q where q.roblox_id = uid and q.executor is not null order by q.last_seen desc nulls last limit 1),
      'devices', (select count(distinct q.device) from public.key_devices q where q.roblox_id = uid),
      'loads', (select coalesce(sum(q.loads), 0) from public.key_scripts q where exists (select 1 from public.key_devices v where v.key_id = q.key_id and v.device = q.device and v.roblox_id = uid)),
      'joined', (select count(*) from public.giveaway_entries q where q.roblox_id = uid), 'banned', app.live_block(uid, null, false) is not null,
      'keys', (select coalesce(json_agg(x), '[]') from (select q.key, case when q.premium then 'Premium' else 'Free' end as plan, case when q.hours = 0 then to_json('Lifetime'::text) else to_json(app.unix(q.expires_at)) end as ends
        from public.access_keys q where q.roblox_id = uid and q.revoked_at is null and q.expires_at > now() order by q.premium desc, q.expires_at desc limit 5) x));
  when 'scripts' then
    select coalesce(json_agg(x), '[]') into r from (select q.id, q.name, q.game_name as game, q.version, q.loads, q.premium, q.state, app.unix(q.updated_at) as updated, case when q.release_at > now() then app.unix(q.release_at) end as premiere,
        (select count(*) from public.live_players p where p.game = q.name and p.seen_at > now() - interval '90 seconds') as online
      from public.scripts q where q.status = 'published' order by online desc, q.loads desc limit 200) x;
  when 'giveaway.players' then
    select coalesce(json_agg(x), '[]') into r from (select q.name as "user", q.roblox_id as "userId", q.name = any (v.winner_names) as won, app.unix(q.joined_at) as at,
        exists (select 1 from public.live_players p where p.roblox_id = q.roblox_id and p.seen_at > now() - interval '90 seconds') as online
      from public.giveaway_entries q join public.giveaways v on v.id = q.giveaway_id where v.id::text = d ->> 'id' order by won desc, q.joined_at desc nulls last, q.name limit 300) x;
  when 'keys' then
    select coalesce(json_agg(x), '[]') into r from (select q.key, case when q.premium then 'Premium' else 'Free' end as plan, case when q.hours = 0 then to_json('Lifetime'::text) else to_json(app.unix(q.expires_at)) end as ends, q.roblox_name as "user", q.note
      from public.access_keys q where q.revoked_at is null and q.expires_at > now() and (find = '%%' or q.key ilike find or q.roblox_name ilike find or q.note ilike find) order by q.created_at desc limit 200) x;
  when 'news' then
    select coalesce(json_agg(x), '[]') into r from (select e.id, e.data ->> 'title' as title, e.data ->> 'text' as text, e.data ->> 'style' as style, (e.data ->> 'duration')::int as duration, e.who, app.unix(e.created_at) as at,
        coalesce(e.data ->> 'place', 'banner') as place, e.data ->> 'link' as link, (e.data ->> 'endsAt')::bigint as "endsAt", e.expires_at > now() as live
      from public.live_events e where e.type = 'announcement' and e.target is null order by (e.data ->> 'place' = 'bar' and e.expires_at > now()) desc nulls last, e.created_at desc limit 40) x;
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
  when 'keys.everyone' then
    n := 0;
    for ent in select p.roblox_id, p.name from public.live_players p where p.seen_at > now() - interval '90 seconds' and app.live_block(p.roblox_id, p.device, false) is null
      and (who = 'Everyone' or (who = 'Premium') = p.premium) limit 200 loop
      perform app.live_give(ent.roblox_id, ent.name, prem, len, 'A gift for you'); n := n + 1;
    end loop;
    if n = 0 then raise exception 'Nobody is online right now'; end if;
    r := to_json(n); said := case when prem then 'Premium' else 'Free' end || ' key for everyone online (' || n || '), ' || len; pic := 'gift';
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
    if link <> '' and link !~* '^(https?://)?[a-z0-9-]+(\.[a-z0-9-]+)+(/[^\s]*)?$' then raise exception 'This does not look like a link'; end if;
    if place = 'bar' then
      if usr <> '' then raise exception 'A bar is for everyone, not for one player'; end if;
      if (select count(*) from public.live_events q where q.type = 'announcement' and q.data ->> 'place' = 'bar' and q.expires_at > now()) >= 5 then raise exception 'There are 5 bars already. Remove one first'; end if;
      till := case when coalesce(d ->> 'stays', 'Until I remove it') = 'Until I remove it' then 'infinity'::timestamptz else now() + app.live_span(d ->> 'stays') end;
    else till := now() + case when usr = '' then interval '24 hours' else interval '7 days' end; end if;
    insert into public.live_events (type, who, target, data, expires_at) values ('announcement', case when usr = '' then who else 'Everyone' end, case when usr <> '' then uid end,
      jsonb_strip_nulls(jsonb_build_object('title', title, 'text', body, 'style', case when d ->> 'style' in ('Warning', 'Event', 'Update', 'Gift') then d ->> 'style' else 'Info' end,
        'duration', least(60, greatest(5, coalesce((d ->> 'duration')::numeric::int, 12))), 'place', place, 'link', nullif(link, ''),
        'endsAt', case when place = 'bar' and till < 'infinity' and coalesce((d ->> 'countdown')::boolean, false) then app.unix(till) end)), till);
    said := case when usr = '' then case when place = 'bar' then 'Bar on the screen: ' else 'Announcement: ' end || title else 'Message to ' || usr end; pic := 'bell';
  when 'news.edit' then
    if title = '' or body = '' then raise exception 'Write a title and a text'; end if;
    update public.live_events set data = data || jsonb_build_object('title', title, 'text', body) where id::text = d ->> 'id' and type = 'announcement' and data ->> 'place' = 'bar';
    if not found then raise exception 'This bar no longer exists'; end if;
    said := 'Changed a bar: ' || title; pic := 'bell';
  when 'news.delete' then
    delete from public.live_events where id::text = d ->> 'id' and type = 'announcement'; said := 'Deleted an announcement'; pic := 'bell';

  when 'kick' then
    select * into l from public.live_players where lower(name) = lower(usr) and seen_at > now() - interval '90 seconds' limit 1;
    if not found then raise exception 'This player is not online'; end if;
    insert into public.live_events (type, target, target_device, data, expires_at) values ('kick', l.roblox_id, l.device, jsonb_build_object('reason', reason, 'fromGame', coalesce((d ->> 'fromGame')::boolean, false)), now() + interval '2 minutes');
    said := 'Kicked ' || l.name || case when reason <> '' then ': ' || reason else '' end; pic := 'user';
  when 'kick.all' then
    insert into public.live_events (type, target, target_device, data, expires_at)
      select 'kick', p.roblox_id, p.device, jsonb_build_object('reason', reason, 'fromGame', coalesce((d ->> 'fromGame')::boolean, false)), now() + interval '2 minutes'
        from public.live_players p where p.seen_at > now() - interval '90 seconds' and not exists (select 1 from public.admin_keys m where m.device = p.device);
    get diagnostics n = row_count;
    if n = 0 then raise exception 'Nobody is online right now'; end if;
    r := to_json(n); said := 'Kicked everyone (' || n || ')' || case when reason <> '' then ': ' || reason else '' end; pic := 'user';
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
  when 'setting' then
    if d ->> 'name' = 'trial_on' then update public.site_settings set trial_on = (d ->> 'on')::boolean where id;
    elsif d ->> 'name' = 'shop_open' then update public.site_settings set shop_open = (d ->> 'on')::boolean where id;
    elsif d ->> 'name' = 'block_vpn' then update public.site_settings set block_vpn = (d ->> 'on')::boolean where id;
    else raise exception 'Unknown setting'; end if;
    said := case d ->> 'name' when 'trial_on' then 'Premium trial' when 'shop_open' then 'Shop' else 'VPN block' end || case when (d ->> 'on')::boolean then ' on' else ' off' end; pic := 'settings';
  when 'script.state', 'script.update' then
    select * into sc from public.scripts q where q.id::text = d ->> 'id' for update;
    if not found then raise exception 'This script no longer exists'; end if;
    if p_action = 'script.state' then
      update public.scripts set state = d ->> 'state' where id = sc.id; said := sc.name || ' is now ' || (d ->> 'state');
    else
      if trim(coalesce(d ->> 'version', '')) = '' then raise exception 'Write the new version'; end if;
      update public.scripts set version = left(trim(d ->> 'version'), 20), changes = left(regexp_replace(coalesce(d ->> 'changes', ''), '\s*;\s*', chr(10), 'g'), 2000), updated_at = now() where id = sc.id;
      said := 'Update ' || left(trim(d ->> 'version'), 20) || ' of ' || sc.name;
    end if;
    pic := 'code';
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
  when 'giveaway.more' then
    select * into gv from public.giveaways where id::text = d ->> 'id' for update;
    if not found or not gv.ended then raise exception 'This giveaway is still open'; end if;
    select q.* into ent from public.giveaway_entries q where q.giveaway_id = gv.id and q.name <> all (gv.winner_names) and app.live_block(q.roblox_id, q.device, false) is null order by random() limit 1;
    if not found then raise exception 'Nobody else joined'; end if;
    perform app.live_give(ent.roblox_id, ent.name, gv.premium, gv.length, 'You won');
    update public.giveaways set winner_names = winner_names || ent.name where id = gv.id;
    r := to_json(ent.name); said := 'One more winner: ' || ent.name; pic := 'gift';
  when 'giveaway.remove' then
    delete from public.giveaway_entries q using public.giveaways v where v.id = q.giveaway_id and not v.ended and v.id::text = d ->> 'id' and lower(q.name) = lower(usr);
    if not found then raise exception 'This player is not in an open giveaway'; end if;
    said := 'Removed ' || usr || ' from a giveaway'; pic := 'gift';
  when 'giveaway.delete' then
    delete from public.giveaways where id::text = d ->> 'id'; said := 'Deleted a giveaway'; pic := 'gift';
  when 'poll.delete' then
    delete from public.polls where id::text = d ->> 'id'; said := 'Deleted a poll'; pic := 'list';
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

revoke all on function public.game_admin(text, text, text, jsonb) from public, anon, authenticated;
grant execute on function public.game_admin(text, text, text, jsonb) to service_role;
