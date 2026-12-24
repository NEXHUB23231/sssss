-- No active checkpoint means no key at all. Before this, 24h keys were free in that case.
create or replace function public.key_open(p_token text, p_hours int) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; c public.checkpoints; n int; secret text;
begin
  select * into s from public.key_sessions where token = p_token for update;
  if not found or (s.key_id is null and s.expires_at <= now()) then
    return json_build_object('ok', false, 'error', 'This key link expired. Start again');
  end if;
  if s.key_id is not null then return app.session_json(s); end if;
  select count(*) into n from public.checkpoints where enabled;
  if n = 0 then return json_build_object('ok', false, 'error', 'Keys are not available right now'); end if;
  if s.step = 0 and p_hours in (24, 48) then
    update public.key_sessions set hours = p_hours where token = p_token returning * into s;
  end if;
  if s.step > 0 and s.step >= app.steps_needed(s.hours) then return app.session_finish(p_token); end if;
  select * into c from public.checkpoints where enabled order by position, created_at, id offset s.step % n limit 1;
  secret := encode(extensions.gen_random_bytes(18), 'hex');
  update public.key_sessions set checkpoint = c.id, pass = app.device_hash(secret), opened_at = now() where token = p_token;
  return json_build_object('ok', true, 'provider', c.provider, 'link', c.url, 'pass', secret);
end $$;

-- a revoked key is no longer shown on the key page
create or replace function public.key_status(p_token text) returns json
language plpgsql stable security definer set search_path = '' as $$
declare s public.key_sessions;
begin
  select * into s from public.key_sessions where token = p_token;
  if not found or (s.key_id is null and s.expires_at <= now())
     or exists (select 1 from public.access_keys where id = s.key_id and revoked_at is not null) then
    return json_build_object('ok', false, 'error', 'This key link expired. Start again');
  end if;
  return app.session_json(s);
end $$;
