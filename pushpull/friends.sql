-- PushPull profiles + friends. Run this once in Supabase → SQL Editor → New query → Run.
-- Safe to run again.

-- ---------- Profiles ----------
create table if not exists public.profiles (
  id           uuid primary key references auth.users (id) on delete cascade,
  username     text not null unique check (username ~ '^[a-z0-9_]{3,20}$'),
  nickname     text check (char_length(nickname) <= 40),
  bio          text check (char_length(bio) <= 160),
  avatar_color text not null default 'orange'
               check (avatar_color in ('orange', 'blue', 'green', 'purple', 'pink', 'yellow')),
  created_at   timestamptz not null default now()
);

alter table public.profiles enable row level security;
grant select, insert, update on public.profiles to authenticated;

-- Signed-in people can look up profiles (needed to find friends by username). Emails are never stored here.
drop policy if exists "read profiles" on public.profiles;
create policy "read profiles" on public.profiles
  for select to authenticated using (true);

drop policy if exists "create own profile" on public.profiles;
create policy "create own profile" on public.profiles
  for insert to authenticated with check ((select auth.uid()) = id);

drop policy if exists "edit own profile" on public.profiles;
create policy "edit own profile" on public.profiles
  for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- ---------- Friendships ----------
create table if not exists public.friendships (
  id          uuid primary key default gen_random_uuid(),
  requester   uuid not null default auth.uid() references auth.users (id) on delete cascade,
  addressee   uuid not null references auth.users (id) on delete cascade,
  status      text not null default 'pending' check (status in ('pending', 'accepted')),
  created_at  timestamptz not null default now(),
  check (requester <> addressee)
);

-- Only one friendship row per pair of people, whichever way round.
create unique index if not exists friendships_pair_idx
  on public.friendships (least(requester, addressee), greatest(requester, addressee));

alter table public.friendships enable row level security;
grant select, insert, delete on public.friendships to authenticated;
-- Only the status column can change (pending → accepted), so nobody can rewrite who a friendship is between.
revoke update on public.friendships from authenticated;
grant update (status) on public.friendships to authenticated;

drop policy if exists "see own friendships" on public.friendships;
create policy "see own friendships" on public.friendships
  for select to authenticated using ((select auth.uid()) in (requester, addressee));

drop policy if exists "send friend requests" on public.friendships;
create policy "send friend requests" on public.friendships
  for insert to authenticated with check ((select auth.uid()) = requester and status = 'pending');

drop policy if exists "accept requests sent to me" on public.friendships;
create policy "accept requests sent to me" on public.friendships
  for update to authenticated
  using ((select auth.uid()) = addressee)
  with check ((select auth.uid()) = addressee and status = 'accepted');

drop policy if exists "remove own friendships" on public.friendships;
create policy "remove own friendships" on public.friendships
  for delete to authenticated using ((select auth.uid()) in (requester, addressee));

-- ---------- Friends can see each other's sets ----------
create or replace function public.is_friend(other uuid)
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.friendships f
    where f.status = 'accepted'
      and ((f.requester = auth.uid() and f.addressee = other)
        or (f.addressee = auth.uid() and f.requester = other))
  );
$$;
revoke execute on function public.is_friend(uuid) from public, anon;
grant execute on function public.is_friend(uuid) to authenticated;

-- Adds to the existing "read own sets" rule: you can also read sets of accepted friends (read only).
drop policy if exists "friends read sets" on public.workout_sets;
create policy "friends read sets" on public.workout_sets
  for select to authenticated using (public.is_friend(user_id));
