-- =====================================================================
--  NIT KKR CLUBS — database schema
--  Run in Supabase (safe to re-run):  Dashboard → SQL Editor → New query → paste → Run
--  Then run seed.sql (sample clubs & events), then create admins (see README).
-- =====================================================================

-- ---------- 1. Tables ------------------------------------------------

-- One row per signed-up user (created automatically by a trigger below).
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  role        text not null default 'student' check (role in ('student', 'admin')),
  name        text not null default '',
  roll        text unique,                 -- students only, e.g. 21CS045
  admin_id    text unique,                 -- admins only, e.g. codingclub_admin
  created_at  timestamptz not null default now()
);

create table if not exists public.clubs (
  id          text primary key,            -- short id, e.g. c1
  name        text not null,
  category    text not null check (category in ('Tech', 'Cultural')),
  hue         int  not null default 12,    -- colour used for generated posters
  bio         text not null default '',
  logo_url    text,
  banner_url  text,
  created_at  timestamptz not null default now()
);

-- Which admin manages which club.
create table if not exists public.club_admins (
  user_id  uuid not null references public.profiles(id) on delete cascade,
  club_id  text not null references public.clubs(id)    on delete cascade,
  primary key (user_id, club_id)
);

-- Events AND inductions live in one table (type column).
create table if not exists public.events (
  id           uuid primary key default gen_random_uuid(),
  club_id      text not null references public.clubs(id) on delete cascade,
  title        text not null check (char_length(title) between 1 and 80),
  type         text not null default 'event' check (type in ('event', 'induction')),
  starts_at    timestamptz not null,
  venue        text not null default '' check (char_length(venue) <= 60),
  description  text not null default '' check (char_length(description) <= 600),
  poster_url   text,
  created_by   uuid references public.profiles(id) on delete set null default auth.uid(),
  created_at   timestamptz not null default now()
);
create index if not exists events_starts_at_idx on public.events (starts_at);
create index if not exists events_club_idx      on public.events (club_id);

create table if not exists public.registrations (
  user_id     uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  event_id    uuid not null references public.events(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (user_id, event_id)          -- a student can register only once
);
create index if not exists registrations_event_idx on public.registrations (event_id);

create table if not exists public.follows (
  user_id     uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  club_id     text not null references public.clubs(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (user_id, club_id)
);

create table if not exists public.posts (
  id          uuid primary key default gen_random_uuid(),
  club_id     text not null references public.clubs(id) on delete cascade,
  image_url   text,
  caption     text not null default '' check (char_length(caption) <= 200),
  created_at  timestamptz not null default now()
);
create index if not exists posts_club_idx on public.posts (club_id);


-- ---------- 2. Helper functions ---------------------------------------

-- TRUE if the logged-in user is an admin of the given club.
-- SECURITY DEFINER so it can read club_admins without hitting RLS loops.
create or replace function public.is_club_admin(p_club text)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from club_admins ca join profiles p on p.id = ca.user_id
    where ca.user_id = auth.uid() and ca.club_id = p_club and p.role = 'admin'
  );
$$;

-- Follower counts per club (without exposing WHO follows).
create or replace function public.club_follower_counts()
returns table (club_id text, followers bigint)
language sql stable security definer set search_path = public as $$
  select club_id, count(*) from follows group by club_id;
$$;

-- Registration counts per event (without exposing WHO registered).
create or replace function public.event_registration_counts()
returns table (event_id uuid, registrations bigint)
language sql stable security definer set search_path = public as $$
  select event_id, count(*) from registrations group by event_id;
$$;

-- Every new sign-up gets a STUDENT profile. Nobody can make themselves admin.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, role, name, roll)
  values (
    new.id,
    'student',
    left(coalesce(new.raw_user_meta_data ->> 'name', ''), 80),
    nullif(upper(trim(new.raw_user_meta_data ->> 'roll')), '')
  );
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Promote an existing account to club admin. Run ONLY from the SQL Editor.
--   select public.make_admin('codingclub_admin@nitkkr.ac.in', 'codingclub_admin', 'Coding Club Admin', 'c1');
create or replace function public.make_admin(p_email text, p_admin_id text, p_name text, p_club text)
returns text language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  select id into v_id from auth.users where lower(email) = lower(p_email);
  if v_id is null then raise exception 'No auth user with email %. Create it first in Authentication → Users.', p_email; end if;
  update profiles set role = 'admin', admin_id = p_admin_id, name = p_name, roll = null where id = v_id;
  insert into club_admins (user_id, club_id) values (v_id, p_club) on conflict do nothing;
  return 'OK: ' || p_admin_id || ' now manages club ' || p_club;
end $$;


-- ---------- 3. Permissions (who may touch which columns) ---------------

revoke all on public.profiles, public.clubs, public.club_admins, public.events,
              public.registrations, public.follows, public.posts from anon, authenticated;

grant select on public.clubs, public.events, public.posts to anon, authenticated;
grant select on public.profiles, public.club_admins, public.registrations, public.follows to authenticated;

grant update (name) on public.profiles to authenticated;
grant update (bio, category, logo_url, banner_url) on public.clubs to authenticated;
grant insert (club_id, title, type, starts_at, venue, description, poster_url) on public.events to authenticated;
grant update (title, type, starts_at, venue, description, poster_url) on public.events to authenticated;
grant delete on public.events to authenticated;
grant insert (event_id), delete on public.registrations to authenticated;
grant insert (club_id),  delete on public.follows to authenticated;
grant insert (club_id, image_url, caption), delete on public.posts to authenticated;

revoke execute on function public.make_admin(text, text, text, text) from public, anon, authenticated;
revoke execute on function public.handle_new_user() from public, anon, authenticated;
grant execute on function public.is_club_admin(text), public.club_follower_counts(),
                 public.event_registration_counts() to anon, authenticated;


-- ---------- 4. Row Level Security (the real access rules) --------------

alter table public.profiles      enable row level security;
alter table public.clubs         enable row level security;
alter table public.club_admins   enable row level security;
alter table public.events        enable row level security;
alter table public.registrations enable row level security;
alter table public.follows       enable row level security;
alter table public.posts         enable row level security;

-- profiles: you see yourself; club admins also see students registered for their events
drop policy if exists "profiles: read own" on public.profiles;
create policy "profiles: read own" on public.profiles
  for select to authenticated using (id = auth.uid());
drop policy if exists "profiles: admins read their registrants" on public.profiles;
create policy "profiles: admins read their registrants" on public.profiles
  for select to authenticated using (exists (
    select 1 from public.registrations r join public.events e on e.id = r.event_id
    where r.user_id = profiles.id and public.is_club_admin(e.club_id)));
drop policy if exists "profiles: update own name" on public.profiles;
create policy "profiles: update own name" on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- clubs: everyone reads; only that club's admin edits
drop policy if exists "clubs: public read" on public.clubs;
create policy "clubs: public read" on public.clubs for select using (true);
drop policy if exists "clubs: admin edits own club" on public.clubs;
create policy "clubs: admin edits own club" on public.clubs
  for update to authenticated using (public.is_club_admin(id)) with check (public.is_club_admin(id));

-- club_admins: you can see your own assignments
drop policy if exists "club_admins: read own" on public.club_admins;
create policy "club_admins: read own" on public.club_admins
  for select to authenticated using (user_id = auth.uid());

-- events: everyone reads; only that club's admin creates / edits / deletes
drop policy if exists "events: public read" on public.events;
create policy "events: public read" on public.events for select using (true);
drop policy if exists "events: admin creates" on public.events;
create policy "events: admin creates" on public.events
  for insert to authenticated with check (public.is_club_admin(club_id));
drop policy if exists "events: admin edits" on public.events;
create policy "events: admin edits" on public.events
  for update to authenticated using (public.is_club_admin(club_id)) with check (public.is_club_admin(club_id));
drop policy if exists "events: admin deletes" on public.events;
create policy "events: admin deletes" on public.events
  for delete to authenticated using (public.is_club_admin(club_id));

-- registrations: students register themselves for upcoming events only
drop policy if exists "registrations: read own or as club admin" on public.registrations;
create policy "registrations: read own or as club admin" on public.registrations
  for select to authenticated using (
    user_id = auth.uid()
    or exists (select 1 from public.events e where e.id = event_id and public.is_club_admin(e.club_id)));
drop policy if exists "registrations: register self for upcoming event" on public.registrations;
create policy "registrations: register self for upcoming event" on public.registrations
  for insert to authenticated with check (
    user_id = auth.uid()
    and exists (select 1 from public.events e where e.id = event_id and e.starts_at > now()));
drop policy if exists "registrations: cancel own" on public.registrations;
create policy "registrations: cancel own" on public.registrations
  for delete to authenticated using (user_id = auth.uid());

-- follows: your own only
drop policy if exists "follows: read own" on public.follows;
create policy "follows: read own"   on public.follows for select to authenticated using (user_id = auth.uid());
drop policy if exists "follows: follow" on public.follows;
create policy "follows: follow"     on public.follows for insert to authenticated with check (user_id = auth.uid());
drop policy if exists "follows: unfollow" on public.follows;
create policy "follows: unfollow"   on public.follows for delete to authenticated using (user_id = auth.uid());

-- posts: everyone reads; only that club's admin posts / deletes
drop policy if exists "posts: public read" on public.posts;
create policy "posts: public read" on public.posts for select using (true);
drop policy if exists "posts: admin creates" on public.posts;
create policy "posts: admin creates" on public.posts
  for insert to authenticated with check (public.is_club_admin(club_id));
drop policy if exists "posts: admin deletes" on public.posts;
create policy "posts: admin deletes" on public.posts
  for delete to authenticated using (public.is_club_admin(club_id));


-- ---------- 5. Image storage (posters, logos, banners, posts) ---------
-- Public bucket "media". Files are stored as  <club_id>/<random>.jpg
-- Only that club's admin can upload or delete inside its folder.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('media', 'media', true, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

drop policy if exists "media: club admins upload to own folder" on storage.objects;
create policy "media: club admins upload to own folder" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'media' and public.is_club_admin((storage.foldername(name))[1]));
drop policy if exists "media: club admins delete own files" on storage.objects;
create policy "media: club admins delete own files" on storage.objects
  for delete to authenticated
  using (bucket_id = 'media' and public.is_club_admin((storage.foldername(name))[1]));


-- ---------- 6. Live updates -------------------------------------------
-- New / edited events and posts appear instantly for everyone who has the app open.
do $$ begin
  alter publication supabase_realtime add table public.events, public.posts;
exception when others then raise notice 'Realtime not changed (%). Enable it under Database → Publications if needed.', sqlerrm;
end $$;
