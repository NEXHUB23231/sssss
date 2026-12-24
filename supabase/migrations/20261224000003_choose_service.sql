-- Visitors choose a service (work.ink, lootlabs, Linkvertise). Each one has its own number of checkpoints.
-- This replaces site_settings.checkpoints_24 and checkpoints_48.
create table public.checkpoint_services (
  provider text primary key check (provider in ('workink', 'lootlabs', 'linkvertise')),
  steps_24 int not null default 1 check (steps_24 between 1 and 10),
  steps_48 int not null default 2 check (steps_48 between 1 and 10)
);
insert into public.checkpoint_services
  select p, s.checkpoints_24, case p when 'lootlabs' then 5 else s.checkpoints_48 end from public.site_settings s, unnest(array['workink', 'lootlabs', 'linkvertise']) p;
alter table public.checkpoint_services enable row level security;
revoke all on public.checkpoint_services from anon, authenticated;
grant all on public.checkpoint_services to service_role;
grant select, update on public.checkpoint_services to authenticated;
create policy "admin checkpoint services" on public.checkpoint_services for all using (app.is_admin()) with check (app.is_admin());

alter table public.key_sessions add column provider text, add column opened uuid[] not null default '{}';

-- links that can really be used: switched on, and the service has its token
create function app.live_checkpoints() returns setof public.checkpoints
language sql stable security definer set search_path = '' as $$
  select c.* from public.checkpoints c, public.private_config p
   where c.enabled and case c.provider when 'lootlabs' then p.lootlabs_token <> '' when 'linkvertise' then p.linkvertise_token <> '' else true end
$$;
create function app.steps_needed(p_hours int, p_provider text) returns int
language sql stable security definer set search_path = '' as $$
  select case when p_hours = 48 then steps_48 else steps_24 end from public.checkpoint_services where provider = p_provider
$$;
revoke all on function app.live_checkpoints(), app.steps_needed(int, text) from public;

create or replace function app.session_json(s public.key_sessions) returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object('ok', true, 'step', s.step, 'total', app.steps_needed(s.hours, s.provider), 'hours', s.hours,
    'service', s.provider, 'device', s.device is not null, 'key', k.key, 'expires_at', k.expires_at)
    from (select 1) x left join public.access_keys k on k.id = s.key_id
$$;

create or replace function public.key_plans() returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object('ok', true, 'services', coalesce(json_agg(json_build_object('id', v.provider, 'steps_24', v.steps_24, 'steps_48', v.steps_48) order by l.first), '[]'))
    from public.checkpoint_services v
    join (select provider, min(position) as first from app.live_checkpoints() group by provider) l using (provider)
$$;

drop function public.key_open(text, int);
create function public.key_open(p_token text, p_hours int, p_provider text default '') returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; c public.checkpoints; secret text;
begin
  select * into s from public.key_sessions where token = p_token for update;
  if not found or (s.key_id is null and s.expires_at <= now()) then
    return json_build_object('ok', false, 'error', 'This key link expired. Start again');
  end if;
  if s.key_id is not null then return app.session_json(s); end if;
  if s.step > 0 and s.step >= app.steps_needed(s.hours, s.provider) then return app.session_finish(p_token); end if;
  -- the service and the length are fixed after the first checkpoint. Links opened least come first
  select l.* into c from app.live_checkpoints() l
   where l.provider = case when s.step > 0 then s.provider else coalesce(nullif(p_provider, ''), l.provider) end
   order by (select count(*) from unnest(s.opened) o where o = l.id), l.position, l.created_at, l.id limit 1;
  if not found then
    return json_build_object('ok', false, 'error', case when exists (select 1 from app.live_checkpoints())
      then 'That service is not available. Start over and choose another one' else 'Keys are not available right now' end);
  end if;
  secret := encode(extensions.gen_random_bytes(18), 'hex');
  update public.key_sessions set checkpoint = c.id, provider = c.provider, pass = app.device_hash(secret), opened_at = now(),
    hours = case when step = 0 and p_hours in (24, 48) then p_hours else hours end,
    opened = (array_append(opened, c.id))[greatest(1, cardinality(opened) - 48):] where token = p_token;
  return json_build_object('ok', true, 'provider', c.provider, 'link', c.url, 'pass', secret);
end $$;
revoke all on function public.key_open(text, int, text) from public, anon, authenticated;
grant execute on function public.key_open(text, int, text) to service_role;

create or replace function public.key_pass(p_token text, p_pass text, p_proof text, p_link_id text) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; c public.checkpoints; e json; n int;
begin
  perform 1 from public.key_sessions where token = p_token for update;
  e := public.key_expect(p_token, p_pass);
  if not (e ->> 'ok')::boolean then return e; end if;
  select * into s from public.key_sessions where token = p_token;
  select * into c from public.checkpoints where id = s.checkpoint for update;
  if c.provider in ('workink', 'linkvertise') then
    if coalesce(p_proof, '') = '' or (c.provider = 'workink' and coalesce(p_link_id, '') = '') then
      return json_build_object('ok', false, 'error', 'This checkpoint was not confirmed. Open it again and finish every step');
    end if;
    if c.provider = 'workink' and c.link_id is null then
      update public.checkpoints set link_id = p_link_id where id = c.id;
    elsif c.provider = 'workink' and c.link_id <> p_link_id then
      return json_build_object('ok', false, 'error', 'That token belongs to a different link');
    end if;
    insert into public.used_proofs (proof) values (app.device_hash(p_proof)) on conflict do nothing;
    get diagnostics n = row_count;
    if n = 0 then return json_build_object('ok', false, 'error', 'This checkpoint was already used'); end if;
  end if;
  update public.key_sessions set step = step + 1, pass = null, checkpoint = null where token = p_token returning * into s;
  if s.step >= app.steps_needed(s.hours, s.provider) then return app.session_finish(p_token); end if;
  return app.session_json(s);
end $$;
drop function app.steps_needed(int);
