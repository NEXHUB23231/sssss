-- A global announcement is shown on the home page and inside the loader, until ends_at when it is set.
alter table public.announcements
  add column global boolean not null default false,
  add column ends_at timestamptz;
