-- NEXUS SCRIPTS: tables, permissions and server-side logic.
-- Run once in Supabase (SQL Editor, or `supabase db push`).
-- Rule of thumb: the browser may only READ what row level security allows.
-- Everything sensitive (keys, points, ranks, moderation) happens in functions below.

create extension if not exists pgcrypto with schema extensions;
create schema if not exists app;           -- private helpers, not exposed by the API

create type public.user_role         as enum ('member', 'vip', 'moderator', 'admin');
create type public.script_status     as enum ('draft', 'published');
create type public.submission_status as enum ('pending', 'approved', 'rejected');
create type public.ticket_status     as enum ('open', 'answered', 'closed');

-- ---------------------------------------------------------------- tables
create table public.site_settings (
  id             boolean primary key default true check (id),
  site_url       text not null default '' check (site_url    = '' or site_url    ~ '^https?://'),
  discord_url    text not null default '' check (discord_url = '' or discord_url ~ '^https://'),
  youtube_url    text not null default '' check (youtube_url = '' or youtube_url ~ '^https://'),
  max_devices    int  not null default 2  check (max_devices between 1 and 10),
  streak_for_48h int  not null default 3  check (streak_for_48h between 1 and 60),
  daily_points   int  not null default 10 check (daily_points between 0 and 1000),
  maintenance    boolean not null default false
);
insert into public.site_settings default values;

create table public.profiles (
  id           uuid primary key references auth.users on delete cascade,
  username     text not null check (username ~ '^[A-Za-z0-9_]{3,20}$'),
  avatar_url   text check (avatar_url is null or (avatar_url ~ '^https?://' and length(avatar_url) < 500)),
  bio          text not null default '' check (length(bio) <= 200),
  role         public.user_role not null default 'member',
  points       int  not null default 0,
  streak       int  not null default 0,
  last_daily   date,
  banned       boolean not null default false,
  theme        text not null default 'nexus' check (theme in ('nexus', 'cobalt', 'graphite')),
  compact      boolean not null default false,
  announcements_seen_at timestamptz not null default now(),
  created_at   timestamptz not null default now()
);
create unique index profiles_username_key on public.profiles (lower(username));

create table public.scripts (
  id          uuid primary key default gen_random_uuid(),
  slug        text not null unique check (slug ~ '^[a-z0-9][a-z0-9-]{1,48}$'),
  name        text not null check (length(name) between 2 and 60),
  description text not null default '' check (length(description) <= 4000),
  category    text not null default 'game' check (category in ('game', 'universal', 'utility')),
  game_name   text not null default '' check (length(game_name) <= 80),
  place_ids   text[] not null default '{}',
  universe_id text check (universe_id is null or universe_id ~ '^[0-9]{1,20}$'),
  version     text not null default '1.0' check (length(version) between 1 and 20),
  needs_key   boolean not null default true,
  status      public.script_status not null default 'draft',
  author_id   uuid references public.profiles on delete set null,
  author_name text not null default 'NEXUS',
  loads       bigint not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index scripts_place_ids on public.scripts using gin (place_ids);

-- Kept apart from `scripts`, so the public listing can never leak the code.
create table public.script_sources (
  script_id   uuid primary key references public.scripts on delete cascade,
  pc_code     text check (octet_length(pc_code)     <= 524288),
  pc_url      text check (pc_url     ~ '^https://'),
  mobile_code text check (octet_length(mobile_code) <= 524288),
  mobile_url  text check (mobile_url ~ '^https://'),
  check (coalesce(pc_code, pc_url) is not null)
);

create table public.access_keys (
  id           uuid primary key default gen_random_uuid(),
  key          text not null unique,
  user_id      uuid references public.profiles on delete cascade,
  hours        int  not null check (hours in (24, 48)),
  created_by   uuid references public.profiles on delete set null,
  created_at   timestamptz not null default now(),
  expires_at   timestamptz not null,
  revoked_at   timestamptz,
  last_used_at timestamptz
);
create index access_keys_user on public.access_keys (user_id, created_at desc);

create table public.key_devices (
  key_id     uuid references public.access_keys on delete cascade,
  device     text not null,           -- SHA-256 of the device id, never the raw id
  first_seen timestamptz not null default now(),
  primary key (key_id, device)
);

create table public.submissions (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references public.profiles on delete cascade,
  display_name text not null check (length(display_name) between 2 and 60),
  slug         text not null check (slug ~ '^[a-z0-9][a-z0-9-]{1,48}$'),
  version      text not null check (length(version) between 1 and 20),
  description  text not null check (length(description) between 10 and 4000),
  category     text not null check (category in ('game', 'universal', 'utility')),
  game_name    text not null default '' check (length(game_name) <= 80),
  place_id     text check (place_id is null or place_id ~ '^[0-9]{1,20}$'),
  code         text not null check (octet_length(code) between 10 and 524288),
  status       public.submission_status not null default 'pending',
  review_note  text not null default '' check (length(review_note) <= 1000),
  reviewed_by  uuid references public.profiles on delete set null,
  reviewed_at  timestamptz,
  created_at   timestamptz not null default now()
);
create index submissions_status on public.submissions (status, created_at);

create table public.announcements (
  id         uuid primary key default gen_random_uuid(),
  kind       text not null default 'news' check (kind in ('news', 'update')),
  title      text not null check (length(title) between 2 and 120),
  body       text not null default '' check (length(body) <= 4000),
  created_at timestamptz not null default now()
);

create table public.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles on delete cascade,
  title      text not null,
  body       text not null default '',
  read_at    timestamptz,
  created_at timestamptz not null default now()
);
create index notifications_user on public.notifications (user_id, created_at desc);

create table public.activity (
  id         bigint generated always as identity primary key,
  user_id    uuid not null references public.profiles on delete cascade,
  kind       text not null,
  detail     text not null default '',
  created_at timestamptz not null default now()
);
create index activity_user on public.activity (user_id, created_at desc);

create table public.tickets (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles on delete cascade,
  category   text not null check (category in ('script', 'key', 'account', 'other')),
  subject    text not null check (length(subject) between 3 and 120),
  status     public.ticket_status not null default 'open',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.ticket_messages (
  id          uuid primary key default gen_random_uuid(),
  ticket_id   uuid not null references public.tickets on delete cascade,
  author_name text not null,
  from_staff  boolean not null default false,
  body        text not null check (length(body) between 1 and 4000),
  created_at  timestamptz not null default now()
);
create index ticket_messages_ticket on public.ticket_messages (ticket_id, created_at);

-- ---------------------------------------------------------------- helpers
create function app.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles
    where id = auth.uid() and role = 'admin' and not banned)
$$;

create function app.is_staff() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles
    where id = auth.uid() and role in ('admin', 'moderator') and not banned)
$$;

create function app.require_admin() returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if not app.is_admin() then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
end $$;

create function app.require_staff() returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if not app.is_staff() then
    raise exception 'Staff access required' using errcode = '42501';
  end if;
end $$;

-- current profile, locked for the transaction; blocks guests and banned users
create function app.me() returns public.profiles
language plpgsql security definer set search_path = '' as $$
declare p public.profiles;
begin
  select * into p from public.profiles where id = auth.uid() for update;
  if not found then
    raise exception 'Sign in to continue' using errcode = '42501';
  end if;
  if p.banned then
    raise exception 'This account is suspended' using errcode = '42501';
  end if;
  return p;
end $$;

create function app.log(p_user uuid, p_kind text, p_detail text) returns void
language sql security definer set search_path = '' as $$
  insert into public.activity (user_id, kind, detail) values (p_user, p_kind, p_detail)
$$;

create function app.notify(p_user uuid, p_title text, p_body text) returns void
language sql security definer set search_path = '' as $$
  insert into public.notifications (user_id, title, body) values (p_user, p_title, p_body)
$$;

-- NEXUS-24-XXXXX-XXXXX-XXXXX-XXXXX : 100 random bits, no look-alike letters
create function app.new_key(p_hours int) returns text
language plpgsql volatile security definer set search_path = '' as $$
declare
  letters constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  bytes bytea := extensions.gen_random_bytes(20);
  k text := 'NEXUS-' || p_hours;
begin
  for i in 0..19 loop
    if i % 5 = 0 then k := k || '-'; end if;
    k := k || substr(letters, (get_byte(bytes, i) & 31) + 1, 1);
  end loop;
  return k;
end $$;

create function app.key_state(k public.access_keys) returns text
language sql stable set search_path = '' as $$
  select case when k.revoked_at is not null then 'revoked'
              when k.expires_at <= now()    then 'expired'
              else 'active' end
$$;

-- a profile for each new account
create function app.on_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  base text := left(regexp_replace(coalesce(new.raw_user_meta_data ->> 'username', ''), '[^A-Za-z0-9_]', '', 'g'), 20);
  name text;
begin
  if length(base) < 3 then base := 'user'; end if;
  name := base;
  if name = 'user' or exists (select 1 from public.profiles where lower(username) = lower(name)) then
    name := left(base, 13) || '_' || encode(extensions.gen_random_bytes(3), 'hex');
  end if;
  insert into public.profiles (id, username) values (new.id, name);
  perform app.log(new.id, 'account', 'Account created');
  return new;
end $$;
create trigger nexus_on_new_user after insert on auth.users
  for each row execute function app.on_new_user();

-- ---------------------------------------------------------------- public
create function public.public_stats() returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object(
    'scripts', (select count(*) from public.scripts where status = 'published'),
    'games',   (select count(distinct lower(game_name)) from public.scripts where status = 'published' and game_name <> ''),
    'users',   (select count(*) from public.profiles))
$$;

create function public.username_available(p_username text) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_username ~ '^[A-Za-z0-9_]{3,20}$'
     and not exists (select 1 from public.profiles where lower(username) = lower(p_username))
$$;

-- ---------------------------------------------------------------- account
create function public.update_profile(p_username text, p_bio text) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles := app.me();
begin
  if p_username !~ '^[A-Za-z0-9_]{3,20}$' then
    raise exception 'Username must be 3-20 letters, numbers or underscores';
  end if;
  update public.profiles set username = p_username, bio = left(coalesce(p_bio, ''), 200) where id = me.id;
  perform app.log(me.id, 'profile', 'Profile updated');
exception when unique_violation then
  raise exception 'That username is taken';
end $$;

create function public.claim_daily() returns json
language plpgsql security definer set search_path = '' as $$
declare
  me public.profiles := app.me();
  gain int := (select daily_points from public.site_settings);
  today date := (now() at time zone 'utc')::date;
begin
  if me.last_daily = today then
    raise exception 'Already claimed today. Come back tomorrow';
  end if;
  update public.profiles
     set points = points + gain,
         streak = case when last_daily = today - 1 then streak + 1 else 1 end,
         last_daily = today
   where id = me.id returning * into me;
  perform app.log(me.id, 'points', format('Daily reward: +%s points, streak %s', gain, me.streak));
  return json_build_object('points', me.points, 'streak', me.streak, 'gain', gain);
end $$;

create function public.my_sessions() returns table
  (id uuid, created_at timestamptz, last_active timestamptz, user_agent text, is_current boolean)
language sql stable security definer set search_path = '' as $$
  select s.id, s.created_at, greatest(s.updated_at, s.refreshed_at at time zone 'utc'), s.user_agent,
         s.id::text = (auth.jwt() ->> 'session_id')
    from auth.sessions s
   where s.user_id = auth.uid() and (s.not_after is null or s.not_after > now())
   order by 5 desc, 3 desc
$$;

create function public.mark_notifications_read() returns void
language sql security definer set search_path = '' as $$
  update public.notifications set read_at = now() where user_id = auth.uid() and read_at is null;
  update public.profiles set announcements_seen_at = now() where id = auth.uid();
$$;

-- ---------------------------------------------------------------- keys
create function app.can_have_48h(p public.profiles) returns boolean
language sql stable security definer set search_path = '' as $$
  select p.role <> 'member'
      or (p.streak >= (select streak_for_48h from public.site_settings)
          and p.last_daily >= (now() at time zone 'utc')::date - 1)
$$;

create function public.key_eligibility() returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object('can_48h', app.can_have_48h(p), 'streak', p.streak,
           'needed', (select streak_for_48h from public.site_settings))
    from public.profiles p where p.id = auth.uid()
$$;

create function public.claim_key(p_hours int) returns public.access_keys
language plpgsql security definer set search_path = '' as $$
declare
  me public.profiles := app.me();   -- the row lock also stops double claims
  k  public.access_keys;
begin
  if p_hours is null or p_hours not in (24, 48) then raise exception 'Choose a 24h or 48h key'; end if;
  select * into k from public.access_keys
   where user_id = me.id and expires_at > now()
   order by (revoked_at is null) desc, expires_at desc limit 1;
  if found then
    if k.revoked_at is null then return k; end if;
    raise exception 'Your last key was revoked. You can get a new one after %',
      to_char(k.expires_at at time zone 'utc', 'YYYY-MM-DD HH24:MI "UTC"');
  end if;
  if p_hours = 48 and not app.can_have_48h(me) then
    raise exception 'A 48h key needs a %-day streak or VIP rank',
      (select streak_for_48h from public.site_settings);
  end if;
  insert into public.access_keys (key, user_id, hours, created_by, expires_at)
  values (app.new_key(p_hours), me.id, p_hours, me.id, now() + make_interval(hours => p_hours))
  returning * into k;
  perform app.log(me.id, 'key', format('Generated a %sh key', p_hours));
  return k;
end $$;

-- status of a key; a free key handed out by an admin gets attached to the account
create function public.check_key(p_key text) returns json
language plpgsql security definer set search_path = '' as $$
declare
  me public.profiles := app.me();
  k  public.access_keys;
  attached boolean := false;
begin
  select * into k from public.access_keys where key = upper(trim(p_key)) for update;
  -- someone else's key looks the same as a missing one
  if not found or (k.user_id is not null and k.user_id <> me.id) then
    return json_build_object('state', 'unknown');
  end if;
  if k.user_id is null and app.key_state(k) = 'active' then
    update public.access_keys set user_id = me.id where id = k.id;
    perform app.log(me.id, 'key', 'Added a key to the account');
    attached := true;
  end if;
  return json_build_object('state', app.key_state(k), 'hours', k.hours,
    'expires_at', k.expires_at, 'attached', attached);
end $$;

-- ---------------------------------------------------------------- submissions
create function public.submit_script(p jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare me public.profiles := app.me(); new_id uuid;
begin
  if (select count(*) from public.submissions where user_id = me.id and status = 'pending') >= 5 then
    raise exception 'You already have 5 scripts waiting for review';
  end if;
  if octet_length(p ->> 'code') > 524288 then raise exception 'The code is larger than 512 KB'; end if;
  if exists (select 1 from public.scripts where slug = p ->> 'slug' and author_id is distinct from me.id) then
    raise exception 'That Script ID is taken';
  end if;
  insert into public.submissions (user_id, display_name, slug, version, description, category, game_name, place_id, code)
  values (me.id, trim(p ->> 'display_name'), p ->> 'slug', trim(p ->> 'version'), trim(p ->> 'description'),
          p ->> 'category', trim(coalesce(p ->> 'game_name', '')), nullif(p ->> 'place_id', ''), p ->> 'code')
  returning id into new_id;
  perform app.log(me.id, 'submission', 'Submitted ' || trim(p ->> 'display_name'));
  return new_id;
end $$;

create function public.review_submission(p_id uuid, p_approve boolean, p_note text) returns void
language plpgsql security definer set search_path = '' as $$
declare s public.submissions; sid uuid; author text;
begin
  perform app.require_staff();
  select * into s from public.submissions where id = p_id and status = 'pending' for update;
  if not found then raise exception 'This submission was already reviewed'; end if;
  if p_approve then
    select username into author from public.profiles where id = s.user_id;
    insert into public.scripts as t (slug, name, description, category, game_name, place_ids, version, status, author_id, author_name)
    values (s.slug, s.display_name, s.description, s.category, s.game_name,
            case when s.place_id is null then '{}'::text[] else array[s.place_id] end,
            s.version, 'published', s.user_id, author)
    on conflict (slug) do update set name = excluded.name, description = excluded.description,
       category = excluded.category, game_name = excluded.game_name, place_ids = excluded.place_ids,
       version = excluded.version, status = 'published', updated_at = now()
     where t.author_id = s.user_id
    returning id into sid;
    if sid is null then raise exception 'That Script ID now belongs to someone else'; end if;
    insert into public.script_sources (script_id, pc_code) values (sid, s.code)
    on conflict (script_id) do update set pc_code = excluded.pc_code, pc_url = null, mobile_code = null, mobile_url = null;
    update public.profiles set points = points + 50 where id = s.user_id;
  end if;
  update public.submissions
     set status = case when p_approve then 'approved' else 'rejected' end::public.submission_status,
         review_note = left(coalesce(p_note, ''), 1000), reviewed_by = auth.uid(), reviewed_at = now()
   where id = p_id;
  perform app.notify(s.user_id,
    s.display_name || case when p_approve then ' is live' else ' was not approved' end,
    case when coalesce(p_note, '') <> '' then p_note
         when p_approve then 'Your script is in the library. You earned 50 points.'
         else 'Update the script and submit it again.' end);
end $$;

-- ---------------------------------------------------------------- support
create function public.create_ticket(p_category text, p_subject text, p_body text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare me public.profiles := app.me(); tid uuid;
begin
  if (select count(*) from public.tickets where user_id = me.id and status <> 'closed') >= 5 then
    raise exception 'You already have 5 open tickets';
  end if;
  insert into public.tickets (user_id, category, subject) values (me.id, p_category, trim(p_subject)) returning id into tid;
  insert into public.ticket_messages (ticket_id, author_name, body) values (tid, me.username, trim(p_body));
  perform app.log(me.id, 'support', 'Opened ticket: ' || trim(p_subject));
  return tid;
end $$;

create function public.reply_ticket(p_id uuid, p_body text) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles := app.me(); t public.tickets; staff boolean;
begin
  select * into t from public.tickets where id = p_id for update;
  if not found or (t.user_id <> me.id and not app.is_staff()) then raise exception 'Ticket not found'; end if;
  if t.status = 'closed' then raise exception 'This ticket is closed'; end if;
  staff := t.user_id <> me.id;
  insert into public.ticket_messages (ticket_id, author_name, from_staff, body) values (p_id, me.username, staff, trim(p_body));
  update public.tickets set updated_at = now(),
    status = case when staff then 'answered' else 'open' end::public.ticket_status where id = p_id;
  if staff then perform app.notify(t.user_id, 'Support replied', t.subject); end if;
end $$;

create function public.close_ticket(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare me public.profiles := app.me();
begin
  update public.tickets set status = 'closed', updated_at = now()
   where id = p_id and (user_id = me.id or app.is_staff());
  if not found then raise exception 'Ticket not found'; end if;
end $$;

-- ---------------------------------------------------------------- admin
create function public.admin_save_script(p jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare sid uuid := nullif(p ->> 'id', '')::uuid; places text[];
begin
  perform app.require_admin();
  select coalesce(array_agg(distinct x), '{}') into places
    from jsonb_array_elements_text(coalesce(p -> 'place_ids', '[]')) x;
  if exists (select 1 from unnest(places) x where x !~ '^[0-9]{1,20}$') then
    raise exception 'Place IDs can only contain digits';
  end if;
  if sid is null then
    insert into public.scripts (slug, name) values (p ->> 'slug', trim(p ->> 'name')) returning id into sid;
  end if;
  update public.scripts set
    slug = p ->> 'slug', name = trim(p ->> 'name'), description = coalesce(p ->> 'description', ''),
    category = p ->> 'category', game_name = trim(coalesce(p ->> 'game_name', '')), place_ids = places,
    universe_id = nullif(p ->> 'universe_id', ''), version = p ->> 'version',
    needs_key = (p ->> 'needs_key')::boolean, status = (p ->> 'status')::public.script_status, updated_at = now()
  where id = sid;
  if not found then raise exception 'Script not found'; end if;
  insert into public.script_sources (script_id, pc_code, pc_url, mobile_code, mobile_url)
  values (sid, nullif(p ->> 'pc_code', ''), nullif(p ->> 'pc_url', ''), nullif(p ->> 'mobile_code', ''), nullif(p ->> 'mobile_url', ''))
  on conflict (script_id) do update set pc_code = excluded.pc_code, pc_url = excluded.pc_url,
    mobile_code = excluded.mobile_code, mobile_url = excluded.mobile_url;
  return sid;
exception
  when unique_violation then raise exception 'That Script ID is taken';
  when check_violation then raise exception 'Check the form: the ID, a link (https only) or the PC code is missing or invalid';
end $$;

create function public.admin_users(p_search text) returns table
  (id uuid, username text, email text, role public.user_role, points int, banned boolean, created_at timestamptz, last_sign_in timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform app.require_admin();
  return query
    select p.id, p.username, u.email::text, p.role, p.points, p.banned, p.created_at, u.last_sign_in_at
      from public.profiles p join auth.users u on u.id = p.id
     where coalesce(p_search, '') = ''
        or strpos(lower(p.username), lower(p_search)) > 0 or strpos(lower(u.email), lower(p_search)) > 0
     order by p.created_at desc limit 100;
end $$;

create function public.admin_update_user(p_id uuid, p_role public.user_role, p_banned boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare old public.profiles;
begin
  perform app.require_admin();
  if p_id = auth.uid() then raise exception 'You cannot change your own rank or access'; end if;
  select * into old from public.profiles where id = p_id for update;
  if not found then raise exception 'User not found'; end if;
  update public.profiles set role = p_role, banned = p_banned where id = p_id;
  if old.role <> p_role then perform app.notify(p_id, 'Your rank changed', 'New rank: ' || p_role); end if;
end $$;

create function public.admin_create_keys(p_hours int, p_count int, p_username text) returns setof public.access_keys
language plpgsql security definer set search_path = '' as $$
declare target uuid;
begin
  perform app.require_admin();
  if p_count not between 1 and 50 then raise exception 'Generate between 1 and 50 keys at a time'; end if;
  if coalesce(p_username, '') <> '' then
    select id into target from public.profiles where lower(username) = lower(trim(p_username));
    if target is null then raise exception 'No user named %', p_username; end if;
    perform app.notify(target, 'You received a key', format('A %sh key is waiting in your account.', p_hours));
  end if;
  return query insert into public.access_keys (key, user_id, hours, created_by, expires_at)
    select app.new_key(p_hours), target, p_hours, auth.uid(), now() + make_interval(hours => p_hours)
      from generate_series(1, p_count) returning *;
end $$;

create function public.admin_revoke_key(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare k public.access_keys;
begin
  perform app.require_admin();
  update public.access_keys set revoked_at = now() where id = p_id and revoked_at is null returning * into k;
  if not found then raise exception 'This key is already revoked'; end if;
  if k.user_id is not null then
    perform app.notify(k.user_id, 'Your key was revoked', 'Open a support ticket if you think this is a mistake.');
  end if;
end $$;

create function public.admin_stats() returns json
language plpgsql stable security definer set search_path = '' as $$
begin
  perform app.require_staff();
  return json_build_object(
    'users',       (select count(*) from public.profiles),
    'users_week',  (select count(*) from public.profiles where created_at > now() - interval '7 days'),
    'active_keys', (select count(*) from public.access_keys where revoked_at is null and expires_at > now()),
    'loads',       (select coalesce(sum(loads), 0) from public.scripts),
    'pending',     (select count(*) from public.submissions where status = 'pending'),
    'tickets',     (select count(*) from public.tickets where status = 'open'),
    'keys_by_day', (select json_agg(json_build_object('day', d::date, 'n',
                      (select count(*) from public.access_keys k where (k.created_at at time zone 'utc')::date = d::date)) order by d)
                    from generate_series((now() at time zone 'utc')::date - 13, (now() at time zone 'utc')::date, interval '1 day') d),
    'top_scripts', (select coalesce(json_agg(t), '[]') from
                      (select name, loads from public.scripts where loads > 0 order by loads desc limit 5) t));
end $$;

-- ---------------------------------------------------------------- loader API
-- Only the Edge Function (service_role) can call these.
create function public.loader_find(p_place text, p_universe text, p_slug text) returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object('slug', s.slug, 'name', s.name, 'version', s.version, 'needs_key', s.needs_key)
    from public.scripts s
   where s.status = 'published'
     and case when coalesce(p_slug, '') <> '' then s.slug = p_slug
              else p_place = any (s.place_ids) or (p_universe <> '0' and s.universe_id = p_universe) end
   order by (p_place = any (s.place_ids)) desc, s.updated_at desc limit 1
$$;

create function public.loader_check(p_key text, p_device text) returns json
language plpgsql security definer set search_path = '' as $$
declare
  k public.access_keys;
  d text := encode(extensions.digest(p_device, 'sha256'), 'hex');
begin
  if coalesce(p_device, '') = '' then return json_build_object('ok', false, 'error', 'Device not recognised'); end if;
  select * into k from public.access_keys where key = upper(trim(p_key)) for update;
  if not found then return json_build_object('ok', false, 'error', 'Invalid key'); end if;
  if app.key_state(k) <> 'active' then return json_build_object('ok', false, 'error', 'This key is ' || app.key_state(k)); end if;
  if exists (select 1 from public.profiles where id = k.user_id and banned) then
    return json_build_object('ok', false, 'error', 'This account is suspended');
  end if;
  if not exists (select 1 from public.key_devices where key_id = k.id and device = d) then
    if (select count(*) from public.key_devices where key_id = k.id) >= (select max_devices from public.site_settings) then
      return json_build_object('ok', false, 'error', 'This key is already used on the maximum number of devices');
    end if;
    insert into public.key_devices (key_id, device) values (k.id, d);
    if k.user_id is not null then perform app.log(k.user_id, 'key', 'Key used on a new device'); end if;
  end if;
  update public.access_keys set last_used_at = now() where id = k.id;
  return json_build_object('ok', true, 'expires_at', k.expires_at,
    'seconds_left', floor(extract(epoch from k.expires_at - now())));
end $$;

create function public.loader_script(p_slug text, p_key text, p_device text, p_mobile boolean) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.scripts; src public.script_sources; c json;
begin
  select * into s from public.scripts where slug = p_slug and status = 'published';
  if not found then return json_build_object('ok', false, 'error', 'Script not found'); end if;
  if s.needs_key then
    c := public.loader_check(p_key, p_device);
    if not (c ->> 'ok')::boolean then return c; end if;
  end if;
  select * into src from public.script_sources where script_id = s.id;
  update public.scripts set loads = loads + 1 where id = s.id;
  if p_mobile and coalesce(src.mobile_code, src.mobile_url) is not null then
    return json_build_object('ok', true, 'code', src.mobile_code, 'url', src.mobile_url);
  end if;
  return json_build_object('ok', true, 'code', src.pc_code, 'url', src.pc_url);
end $$;

-- ---------------------------------------------------------------- permissions
do $$
declare t text; f record;
begin
  foreach t in array array['site_settings','profiles','scripts','script_sources','access_keys','key_devices',
    'submissions','announcements','notifications','activity','tickets','ticket_messages'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;

  -- functions: closed by default, opened one by one below
  for f in select p.oid::regprocedure as sig, p.proname from pg_proc p
           where p.pronamespace = 'public'::regnamespace and p.proname in (
             'public_stats','username_available','update_profile','claim_daily','my_sessions','mark_notifications_read',
             'key_eligibility','claim_key','check_key','submit_script','review_submission','create_ticket','reply_ticket',
             'close_ticket','admin_save_script','admin_users','admin_update_user','admin_create_keys','admin_revoke_key',
             'admin_stats','loader_find','loader_check','loader_script') loop
    execute format('revoke all on function %s from public, anon, authenticated', f.sig);
    if f.proname like 'loader\_%' then
      execute format('grant execute on function %s to service_role', f.sig);
    elsif f.proname in ('public_stats', 'username_available') then
      execute format('grant execute on function %s to anon, authenticated', f.sig);
    else
      execute format('grant execute on function %s to authenticated', f.sig);
    end if;
  end loop;
end $$;

revoke all on all functions in schema app from public, anon, authenticated;
grant usage on schema app to anon, authenticated;
grant execute on function app.is_admin(), app.is_staff() to anon, authenticated;

grant select on public.site_settings, public.scripts, public.announcements to anon, authenticated;
grant select on public.profiles, public.script_sources, public.access_keys, public.submissions,
  public.notifications, public.activity, public.tickets, public.ticket_messages to authenticated;
grant update (avatar_url, theme, compact) on public.profiles to authenticated;
grant delete on public.scripts to authenticated;
grant update on public.site_settings to authenticated;
grant insert, update, delete on public.announcements to authenticated;

create policy "read settings"      on public.site_settings  for select using (true);
create policy "admin settings"     on public.site_settings  for update using (app.is_admin()) with check (app.is_admin());
create policy "read own profile"   on public.profiles       for select using (id = auth.uid() or app.is_staff());
create policy "edit own profile"   on public.profiles       for update using (id = auth.uid()) with check (id = auth.uid());
create policy "read scripts"       on public.scripts        for select using (status = 'published' or app.is_admin());
create policy "admin delete"       on public.scripts        for delete using (app.is_admin());
create policy "admin read sources" on public.script_sources for select using (app.is_admin());
create policy "read own keys"      on public.access_keys    for select using (user_id = auth.uid() or app.is_admin());
create policy "read submissions"   on public.submissions    for select using (user_id = auth.uid() or app.is_staff());
create policy "read announcements" on public.announcements  for select using (true);
create policy "admin announce"     on public.announcements  for all    using (app.is_admin()) with check (app.is_admin());
create policy "read own notifs"    on public.notifications  for select using (user_id = auth.uid());
create policy "read own activity"  on public.activity       for select using (user_id = auth.uid());
create policy "read tickets"       on public.tickets        for select using (user_id = auth.uid() or app.is_staff());
create policy "read messages"      on public.ticket_messages for select using (
  exists (select 1 from public.tickets t where t.id = ticket_id and (t.user_id = auth.uid() or app.is_staff())));

-- ---------------------------------------------------------------- avatars
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 2097152, array['image/png', 'image/jpeg', 'image/webp'])
on conflict (id) do nothing;
create policy "nexus avatar read"   on storage.objects for select to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "nexus avatar insert" on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "nexus avatar update" on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
