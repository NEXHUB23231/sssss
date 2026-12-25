-- The "I am not a robot" check before the first checkpoint, and the colours of the whole website.
alter table public.site_settings
  add column captcha boolean not null default true,
  add column look text not null default 'navy' check (look in ('navy', 'steel', 'blue'));
alter table public.key_sessions
  add column human boolean not null default false,
  add column captcha_x int,
  add column captcha_tries int not null default 0;

-- Gives a session a new puzzle. x is where the piece belongs; it never leaves the server.
create function public.captcha_new(p_token text, p_x int) returns json
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions;
begin
  select * into s from public.key_sessions where token = p_token for update;
  if not found or (s.key_id is null and s.expires_at <= now()) then return json_build_object('ok', false, 'error', 'This key link expired. Start again'); end if;
  if s.human or s.step > 0 or s.key_id is not null then return json_build_object('ok', true, 'human', true); end if;
  if s.captcha_tries >= 8 then return json_build_object('ok', false, 'error', 'Too many tries. Start over in a few minutes'); end if;
  update public.key_sessions set captcha_x = p_x, captcha_tries = captcha_tries + 1 where token = p_token;
  return json_build_object('ok', true, 'human', false);
end $$;

-- One answer per puzzle.
create function public.captcha_answer(p_token text, p_x numeric) returns boolean
language plpgsql security definer set search_path = '' as $$
declare s public.key_sessions; good boolean;
begin
  select * into s from public.key_sessions where token = p_token for update;
  if not found then return false; end if;
  good := s.human or (s.captcha_x is not null and p_x is not null and abs(p_x - s.captcha_x) <= 4);
  update public.key_sessions set captcha_x = null, human = good where token = p_token;
  return good;
end $$;
create function public.captcha_passed(p_token text) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((select human or step > 0 or key_id is not null from public.key_sessions where token = p_token), true)
$$;
revoke all on function public.captcha_new(text, int), public.captcha_answer(text, numeric), public.captcha_passed(text) from public, anon, authenticated;
grant execute on function public.captcha_new(text, int), public.captcha_answer(text, numeric), public.captcha_passed(text) to service_role;
