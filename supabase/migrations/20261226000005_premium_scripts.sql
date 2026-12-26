-- Scripts only a Premium key can start.
alter table public.scripts add column premium boolean not null default false;

create function public.admin_script_premium(p_id uuid, p_on boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  update public.scripts set premium = coalesce(p_on, false) where id = p_id;
  if not found then raise exception 'Script not found'; end if;
end $$;
revoke all on function public.admin_script_premium(uuid, boolean) from public, anon, authenticated;
grant execute on function public.admin_script_premium(uuid, boolean) to authenticated;

-- a game can have a free and a Premium script: every loader finds its own one first
drop function public.loader_find(text, text, text);
create function public.loader_find(p_place text, p_universe text, p_slug text, p_premium boolean default false) returns json
language sql stable security definer set search_path = '' as $$
  select (json_build_object('slug', s.slug, 'name', s.name, 'version', s.version, 'needs_key', s.needs_key or s.premium, 'premium', s.premium,
      'state', s.state, 'changes', s.changes, 'updated', floor(extract(epoch from s.updated_at)))::jsonb
    || case when app.script_closed(s) is null then '{}'::jsonb
       else jsonb_build_object('ok', false, 'error', app.script_closed(s),
         'kind', case when s.release_at > now() then 'premiere' else 'offline' end,
         'about', left(s.description, 600),
         'opens_in', greatest(0, ceil(extract(epoch from s.release_at - now())))) end)::json
    from public.scripts s
   where s.status = 'published'
     and case when coalesce(p_slug, '') <> '' then s.slug = p_slug
              else p_place = any (s.place_ids) or (p_universe <> '0' and s.universe_id = p_universe) end
   order by (app.script_closed(s) is null) desc, (s.premium = p_premium) desc, (p_place = any (s.place_ids)) desc, s.updated_at desc limit 1
$$;
revoke all on function public.loader_find(text, text, text, boolean) from public, anon, authenticated;
grant execute on function public.loader_find(text, text, text, boolean) to service_role;

create or replace function public.loader_script(p_slug text, p_key text, p_device text, p_mobile boolean) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.scripts; src public.script_sources; c json;
begin
  select * into s from public.scripts where slug = p_slug and status = 'published';
  if not found then return json_build_object('ok', false, 'error', 'Script not found'); end if;
  if app.script_closed(s) is not null then return json_build_object('ok', false, 'error', app.script_closed(s)); end if;
  if s.needs_key or s.premium then
    c := public.loader_check(p_key, p_device);
    if not (c ->> 'ok')::boolean then return c; end if;
    if s.premium and not coalesce((c ->> 'premium')::boolean, false) then
      return json_build_object('ok', false, 'error', 'This script is only for Premium. Get Premium on our website');
    end if;
  end if;
  select * into src from public.script_sources where script_id = s.id;
  update public.scripts set loads = loads + 1 where id = s.id;
  if p_mobile and coalesce(src.mobile_code, src.mobile_url) is not null then
    return json_build_object('ok', true, 'code', src.mobile_code, 'url', src.mobile_url);
  end if;
  return json_build_object('ok', true, 'code', src.pc_code, 'url', src.pc_url);
end $$;
