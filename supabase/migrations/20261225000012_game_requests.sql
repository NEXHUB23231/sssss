-- Players suggest games and vote for the next script. A suggestion is public only after the admin accepts it.
create table public.game_requests (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 2 and 60),
  place_id text not null unique check (place_id ~ '^[1-9][0-9]{0,19}$'),
  status text not null default 'waiting' check (status in ('waiting', 'open', 'planned', 'done', 'rejected')),
  by_voter text not null, created_at timestamptz not null default now()
);
create table public.game_votes (
  request_id uuid not null references public.game_requests on delete cascade,
  voter text not null, created_at timestamptz not null default now(), primary key (request_id, voter)
);
alter table public.game_requests enable row level security;
alter table public.game_votes enable row level security;
revoke all on public.game_requests, public.game_votes from anon, authenticated;
grant all on public.game_requests, public.game_votes to service_role;

-- One vote per network; the address itself is never stored, only a salted hash.
create function app.voter() returns text language sql stable security definer set search_path = '' as $$
  select encode(extensions.digest((select ip_salt from public.private_config) || 'vote' || coalesce(h ->> 'cf-connecting-ip', split_part(h ->> 'x-forwarded-for', ',', 1), 'unknown'), 'sha256'), 'hex')
    from (select coalesce(nullif(current_setting('request.headers', true), ''), '{}')::json as h) x
$$;

create function public.game_requests_list() returns json language sql stable security definer set search_path = '' as $$
  select coalesce(json_agg(json_build_object('id', r.id, 'name', r.name, 'place_id', r.place_id, 'status', r.status, 'created_at', r.created_at,
      'votes', (select count(*) from public.game_votes v where v.request_id = r.id),
      'mine', exists (select 1 from public.game_votes v where v.request_id = r.id and v.voter = me.id))
    order by (select count(*) from public.game_votes v where v.request_id = r.id) desc, r.created_at), '[]')
    from public.game_requests r, (select app.voter() as id) me where r.status in ('open', 'planned', 'done')
$$;

create function public.game_vote(p_id uuid, p_on boolean) returns void language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.game_requests where id = p_id and status = 'open') then raise exception 'Voting for this game is closed'; end if;
  if p_on then insert into public.game_votes (request_id, voter) values (p_id, app.voter()) on conflict do nothing;
  else delete from public.game_votes where request_id = p_id and voter = app.voter(); end if;
end $$;

create function public.game_suggest(p_name text, p_link text) returns text language plpgsql security definer set search_path = '' as $$
declare place text := substring(p_link from '^https://(?:www\.|web\.)?roblox\.com/(?:[a-z]{2}(?:-[a-z]{2})?/)?games/([1-9][0-9]{0,19})(?:[/?#]|$)'); me text := app.voter(); r public.game_requests; n text := trim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'));
begin
  if place is null then raise exception 'Paste the link of the game from roblox.com, like https://www.roblox.com/games/123456'; end if;
  if char_length(n) not between 2 and 60 then raise exception 'The name needs 2 to 60 characters'; end if;
  if exists (select 1 from public.scripts where status = 'published' and place = any(place_ids)) then raise exception 'We already have a script for this game'; end if;
  select * into r from public.game_requests where place_id = place;
  if r.status = 'rejected' then raise exception 'We looked at this game and cannot make a script for it'; end if;
  if r.id is null then
    if (select count(*) from public.game_requests where by_voter = me and created_at > now() - interval '1 day') >= 3 then raise exception 'You can suggest 3 games a day. Come back tomorrow'; end if;
    if (select count(*) from public.game_requests where status = 'waiting') >= 300 then raise exception 'There are too many suggestions to look through right now. Try again later'; end if;
    insert into public.game_requests (name, place_id, by_voter) values (n, place, me) on conflict (place_id) do nothing;
    select * into r from public.game_requests where place_id = place;
  end if;
  if r.status in ('waiting', 'open') then insert into public.game_votes (request_id, voter) values (r.id, me) on conflict do nothing; end if;
  return r.status;
end $$;

create function public.admin_requests() returns table (id uuid, name text, place_id text, status text, created_at timestamptz, votes bigint)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform app.require_admin();
  return query select r.id, r.name, r.place_id, r.status, r.created_at, (select count(*) from public.game_votes v where v.request_id = r.id) from public.game_requests r order by 6 desc, r.created_at;
end $$;
create function public.admin_request_set(p_id uuid, p_name text, p_status text) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  update public.game_requests set name = trim(p_name), status = p_status where id = p_id;
  if not found then raise exception 'This suggestion is gone'; end if;
end $$;
revoke all on function app.voter() from public, anon, authenticated;
revoke all on function public.game_requests_list(), public.game_vote(uuid, boolean), public.game_suggest(text, text), public.admin_requests(), public.admin_request_set(uuid, text, text) from public, anon;
grant execute on function public.game_requests_list(), public.game_vote(uuid, boolean), public.game_suggest(text, text) to anon, authenticated;
grant execute on function public.admin_requests(), public.admin_request_set(uuid, text, text) to authenticated;
