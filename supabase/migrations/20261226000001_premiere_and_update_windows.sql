-- What the loader's premiere and update windows show: why a script is closed, when it opens, what is new.
alter table public.scripts add column changes text not null default '' check (length(changes) <= 2000);

create or replace function public.loader_find(p_place text, p_universe text, p_slug text) returns json
language sql stable security definer set search_path = '' as $$
  select (json_build_object('slug', s.slug, 'name', s.name, 'version', s.version, 'needs_key', s.needs_key,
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
   order by (app.script_closed(s) is null) desc, (p_place = any (s.place_ids)) desc, s.updated_at desc limit 1
$$;

create function public.admin_script_changes(p_id uuid, p_changes text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform app.require_admin();
  update public.scripts set changes = trim(coalesce(p_changes, '')) where id = p_id;
  if not found then raise exception 'Script not found'; end if;
end $$;
revoke all on function public.admin_script_changes(uuid, text) from public, anon, authenticated;
grant execute on function public.admin_script_changes(uuid, text) to authenticated;
