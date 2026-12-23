-- The first account that registers becomes the owner (admin), so you can open the
-- admin panel just by signing in — no SQL step. Everyone after is a normal member.
create or replace function app.on_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  base text := left(regexp_replace(coalesce(new.raw_user_meta_data ->> 'username', ''), '[^A-Za-z0-9_]', '', 'g'), 20);
  name text;
  first_user boolean := not exists (select 1 from public.profiles);
begin
  if length(base) < 3 then base := 'user'; end if;
  name := base;
  if name = 'user' or exists (select 1 from public.profiles where lower(username) = lower(name)) then
    name := left(base, 13) || '_' || encode(extensions.gen_random_bytes(3), 'hex');
  end if;
  insert into public.profiles (id, username, role)
  values (new.id, name, (case when first_user then 'admin' else 'member' end)::public.user_role);
  perform app.log(new.id, 'account', case when first_user then 'Owner account created' else 'Account created' end);
  return new;
end $$;
