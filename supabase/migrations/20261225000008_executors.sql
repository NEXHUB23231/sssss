-- When each executor last started one of our scripts, for the public list of supported executors.
create function public.public_executors() returns json
language sql stable security definer set search_path = '' as $$
  select coalesce(json_object_agg(name, last_used), '{}') from (
    select lower(substring(d.executor from '^[A-Za-z]{2,20}')) as name, max(s.last_used) as last_used
      from public.key_devices d join public.key_scripts s on s.key_id = d.key_id and s.device = d.device
     where d.executor ~ '^[A-Za-z]{2,20}' group by 1) x
$$;
revoke all on function public.public_executors() from public;
grant execute on function public.public_executors() to anon, authenticated;
