-- A work.ink link can also send people straight to /key?token={TOKEN} (its own destination).
-- The one-time secret is then missing, but work.ink's token still has to prove the visit.
create or replace function public.key_expect(p_token text, p_pass text) returns json
language plpgsql stable security definer set search_path = '' as $$
declare s public.key_sessions; c public.checkpoints;
begin
  select * into s from public.key_sessions where token = p_token;
  if not found or s.pass is null or s.expires_at <= now() then
    return json_build_object('ok', false, 'error', 'This checkpoint was already used or has expired');
  end if;
  select * into c from public.checkpoints where id = s.checkpoint;
  if not found then return json_build_object('ok', false, 'error', 'This checkpoint was removed. Open the next one'); end if;
  if s.pass is distinct from app.device_hash(p_pass) and not (c.provider in ('workink', 'linkvertise') and coalesce(p_pass, '') = '') then
    return json_build_object('ok', false, 'error', 'This checkpoint was already used or has expired');
  end if;
  if s.opened_at > now() - make_interval(secs => (select min_seconds from public.site_settings)) then
    return json_build_object('ok', false, 'error', 'That was too fast. Open the checkpoint again and finish every step');
  end if;
  return json_build_object('ok', true, 'provider', c.provider);
end $$;

-- ---------------------------------------------------------------- linkvertise
-- It adds ?hash= to the target; the publisher's anti-bypass token confirms the hash.
alter table public.checkpoints drop constraint checkpoints_provider_check,
  add constraint checkpoints_provider_check check (provider in ('workink', 'lootlabs', 'linkvertise'));
alter table public.private_config add column linkvertise_token text not null default '';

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
  if s.step >= app.steps_needed(s.hours) then return app.session_finish(p_token); end if;
  return app.session_json(s);
end $$;

drop function public.key_secret();
create function public.key_secret(p_provider text) returns text
language sql stable security definer set search_path = '' as $$
  select case p_provider when 'lootlabs' then lootlabs_token when 'linkvertise' then linkvertise_token else '' end from public.private_config
$$;
drop function public.admin_key_config(text);
create function public.admin_key_config(p_lootlabs text default '', p_linkvertise text default '') returns json
language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  update public.private_config set
    lootlabs_token    = coalesce(nullif(trim(p_lootlabs), ''), lootlabs_token),
    linkvertise_token = coalesce(nullif(trim(p_linkvertise), ''), linkvertise_token)
   where id;
  return (select json_build_object('lootlabs_set', lootlabs_token <> '', 'linkvertise_set', linkvertise_token <> '') from public.private_config);
end $$;
revoke all on function public.key_secret(text), public.admin_key_config(text, text) from public, anon, authenticated;
grant execute on function public.key_secret(text) to service_role;
grant execute on function public.admin_key_config(text, text) to authenticated;
