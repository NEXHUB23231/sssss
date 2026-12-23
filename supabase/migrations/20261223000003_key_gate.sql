-- Monetized "Get key" flow: the user must pass through a work.ink / lootlabs link
-- before a key is issued. UNFINISHED: until providers.ts has a confirmed completion
-- check, a user can call gate/finish without doing the link.

alter table public.site_settings
  add column key_provider  text not null default 'free' check (key_provider in ('free', 'workink', 'lootlabs')),
  add column lootlabs_tier int  not null default 1 check (lootlabs_tier between 1 and 30),
  add column key_strict     boolean not null default false,   -- require the provider token to validate
  add column key_note       text not null default '' check (length(key_note) <= 300);

-- provider API secrets — readable only by the Edge Function (service_role bypasses RLS)
create table public.private_config (
  id             boolean primary key default true check (id),
  workink_token  text not null default '',
  lootlabs_token text not null default ''
);
insert into public.private_config default values;
alter table public.private_config enable row level security;
revoke all on public.private_config from anon, authenticated;
grant all on public.private_config to service_role;   -- no policy => only service_role sees it

create table public.key_gates (
  id         uuid primary key default gen_random_uuid(),
  token      text not null unique default encode(extensions.gen_random_bytes(18), 'hex'),
  user_id    uuid not null references public.profiles on delete cascade,
  hours      int  not null check (hours in (24, 48)),
  provider   text not null,
  status     text not null default 'pending' check (status in ('pending', 'done')),
  key_id     uuid references public.access_keys on delete set null,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '30 minutes'
);
create index key_gates_user on public.key_gates (user_id, created_at desc);
alter table public.key_gates enable row level security;
revoke all on public.key_gates from anon, authenticated;
grant select on public.key_gates to authenticated;
grant all on public.key_gates to service_role;
create policy "read own gates" on public.key_gates for select using (user_id = auth.uid() or app.is_admin());

-- ---------------------------------------------------------------- shared key logic
create function app.active_key(p_user uuid) returns public.access_keys
language sql stable security definer set search_path = '' as $$
  select * from public.access_keys
   where user_id = p_user and expires_at > now() and revoked_at is null
   order by expires_at desc limit 1
$$;

-- raises if this user may not get a key of p_hours right now
create function app.assert_can_claim(me public.profiles, p_hours int) returns void
language plpgsql stable security definer set search_path = '' as $$
declare k public.access_keys;
begin
  if p_hours not in (24, 48) then raise exception 'Choose a 24h or 48h key'; end if;
  select * into k from public.access_keys where user_id = me.id and expires_at > now()
    order by (revoked_at is null) desc, expires_at desc limit 1;
  if found and k.revoked_at is not null then
    raise exception 'Your last key was revoked. You can get a new one after %',
      to_char(k.expires_at at time zone 'utc', 'YYYY-MM-DD HH24:MI "UTC"');
  end if;
  if p_hours = 48 and not app.can_have_48h(me) then
    raise exception 'A 48h key needs a %-day streak or VIP rank',
      (select streak_for_48h from public.site_settings);
  end if;
end $$;

create function app.do_issue_key(p_user uuid, p_hours int) returns public.access_keys
language plpgsql security definer set search_path = '' as $$
declare k public.access_keys;
begin
  insert into public.access_keys (key, user_id, hours, created_by, expires_at)
  values (app.new_key(p_hours), p_user, p_hours, p_user, now() + make_interval(hours => p_hours))
  returning * into k;
  perform app.log(p_user, 'key', format('Generated a %sh key', p_hours));
  return k;
end $$;

-- claim_key stays the free path, now refusing when a link provider is active
create or replace function public.claim_key(p_hours int) returns public.access_keys
language plpgsql security definer set search_path = '' as $$
declare me public.profiles := app.me(); k public.access_keys;
begin
  if (select key_provider from public.site_settings) <> 'free' then
    raise exception 'Keys are unlocked through the link step';
  end if;
  k := app.active_key(me.id);
  if k.id is not null then return k; end if;
  perform app.assert_can_claim(me, p_hours);
  return app.do_issue_key(me.id, p_hours);
end $$;

-- ---------------------------------------------------------------- gate flow
create function public.start_key_gate(p_hours int) returns json
language plpgsql security definer set search_path = '' as $$
declare me public.profiles := app.me(); prov text; g public.key_gates; ak public.access_keys;
begin
  select key_provider into prov from public.site_settings;
  if prov = 'free' then raise exception 'The link step is turned off right now'; end if;
  ak := app.active_key(me.id);
  if ak.id is not null then raise exception 'You already have an active key'; end if;
  perform app.assert_can_claim(me, p_hours);
  if (select count(*) from public.key_gates where user_id = me.id and created_at > now() - interval '10 minutes') >= 8 then
    raise exception 'Too many attempts. Wait a few minutes and try again';
  end if;
  insert into public.key_gates (user_id, hours, provider) values (me.id, p_hours, prov) returning * into g;
  return json_build_object('token', g.token, 'provider', prov);
end $$;

-- issues the key once the link is completed; only the Edge Function (service_role) may call it
create function public.issue_key_for_gate(p_token text) returns json
language plpgsql security definer set search_path = '' as $$
declare g public.key_gates; me public.profiles; k public.access_keys;
begin
  select * into g from public.key_gates where token = p_token for update;
  if not found then return json_build_object('ok', false, 'error', 'Unknown unlock link'); end if;
  if g.status = 'done' and g.key_id is not null then
    select * into k from public.access_keys where id = g.key_id;
    if found then return json_build_object('ok', true); end if;
  end if;
  if g.expires_at <= now() then return json_build_object('ok', false, 'error', 'This unlock expired — start again'); end if;
  select * into me from public.profiles where id = g.user_id;
  if me.banned then return json_build_object('ok', false, 'error', 'This account is suspended'); end if;
  k := app.active_key(me.id);
  if k.id is null then
    begin
      perform app.assert_can_claim(me, g.hours);
    exception when others then
      return json_build_object('ok', false, 'error', SQLERRM);
    end;
    k := app.do_issue_key(me.id, g.hours);
  end if;
  update public.key_gates set status = 'done', key_id = k.id where id = g.id;
  return json_build_object('ok', true);
end $$;

-- ---------------------------------------------------------------- admin config
create function public.admin_set_key_provider(p_provider text, p_tier int, p_strict boolean, p_note text, p_workink text, p_lootlabs text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  if p_provider not in ('free', 'workink', 'lootlabs') then raise exception 'Unknown provider'; end if;
  update public.site_settings set key_provider = p_provider,
    lootlabs_tier = coalesce(p_tier, lootlabs_tier), key_strict = coalesce(p_strict, key_strict),
    key_note = left(coalesce(p_note, ''), 300)
   where id;
  -- empty string keeps the stored secret; a value replaces it
  update public.private_config set
    workink_token  = case when coalesce(p_workink, '')  = '' then workink_token  else p_workink  end,
    lootlabs_token = case when coalesce(p_lootlabs, '') = '' then lootlabs_token else p_lootlabs end
   where id;
end $$;

create function public.admin_key_config() returns json
language plpgsql stable security definer set search_path = '' as $$
declare s public.site_settings; c public.private_config;
begin
  perform app.require_admin();
  select * into s from public.site_settings;
  select * into c from public.private_config;
  return json_build_object('provider', s.key_provider, 'tier', s.lootlabs_tier, 'strict', s.key_strict,
    'note', s.key_note, 'workink_set', c.workink_token <> '', 'lootlabs_set', c.lootlabs_token <> '');
end $$;

-- ---------------------------------------------------------------- permissions
do $$
declare f record;
begin
  for f in select p.oid::regprocedure as sig, p.proname from pg_proc p
           where p.pronamespace = 'public'::regnamespace
             and p.proname in ('start_key_gate', 'issue_key_for_gate', 'admin_set_key_provider', 'admin_key_config') loop
    execute format('revoke all on function %s from public, anon, authenticated', f.sig);
    if f.proname = 'issue_key_for_gate' then
      execute format('grant execute on function %s to service_role', f.sig);
    else
      execute format('grant execute on function %s to authenticated', f.sig);
    end if;
  end loop;
end $$;

revoke all on all functions in schema app from public, anon, authenticated;
grant execute on function app.is_admin(), app.is_staff() to anon, authenticated;
