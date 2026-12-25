-- Script status (working, updating, offline), premieres and the time of the last use.
alter table public.scripts
  add column state text not null default 'working' check (state in ('working', 'updating', 'offline')),
  add column release_at timestamptz,
  add column last_used_at timestamptz;

create function app.script_used() returns trigger language plpgsql set search_path = '' as $$
begin new.last_used_at := now(); return new; end $$;
create trigger script_used before update of loads on public.scripts for each row execute function app.script_used();

-- Why a script cannot be started right now; null when it can.
create function app.script_closed(s public.scripts) returns text
language sql stable set search_path = '' as $$
  select case
    when s.release_at > now() then s.name || ' premieres in ' || case
      when s.release_at - now() >= interval '1 day'  then ceil(extract(epoch from s.release_at - now()) / 86400) || ' days'
      when s.release_at - now() >= interval '1 hour' then ceil(extract(epoch from s.release_at - now()) / 3600) || ' hours'
      else ceil(extract(epoch from s.release_at - now()) / 60) || ' min' end
    when s.state = 'offline' then s.name || ' is offline right now. Try again later' end
$$;

create or replace function public.loader_find(p_place text, p_universe text, p_slug text) returns json
language sql stable security definer set search_path = '' as $$
  select case when app.script_closed(s) is not null then json_build_object('ok', false, 'error', app.script_closed(s))
    else json_build_object('slug', s.slug, 'name', s.name, 'version', s.version, 'needs_key', s.needs_key) end
    from public.scripts s
   where s.status = 'published'
     and case when coalesce(p_slug, '') <> '' then s.slug = p_slug
              else p_place = any (s.place_ids) or (p_universe <> '0' and s.universe_id = p_universe) end
   order by (app.script_closed(s) is null) desc, (p_place = any (s.place_ids)) desc, s.updated_at desc limit 1
$$;

create or replace function public.loader_script(p_slug text, p_key text, p_device text, p_mobile boolean) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.scripts; src public.script_sources; c json;
begin
  select * into s from public.scripts where slug = p_slug and status = 'published';
  if not found then return json_build_object('ok', false, 'error', 'Script not found'); end if;
  if app.script_closed(s) is not null then return json_build_object('ok', false, 'error', app.script_closed(s)); end if;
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

-- Status and premiere are saved on their own, so they do not count as a new version of the script.
create function public.admin_script_state(p_id uuid, p_state text, p_release_at timestamptz) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  if p_state is null or p_state not in ('working', 'updating', 'offline') then raise exception 'Unknown status'; end if;
  -- back from an update: it shows as updated just now
  update public.scripts set updated_at = case when state = 'updating' and p_state = 'working' then now() else updated_at end,
    state = p_state, release_at = p_release_at where id = p_id;
  if not found then raise exception 'Script not found'; end if;
end $$;
revoke all on function public.admin_script_state(uuid, text, timestamptz) from public, anon, authenticated;
grant execute on function public.admin_script_state(uuid, text, timestamptz) to authenticated;
