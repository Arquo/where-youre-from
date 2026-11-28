-- PushPull database setup. Run this once in Supabase → SQL Editor → New query → Run.

create table if not exists public.workout_sets (
  id        uuid primary key default gen_random_uuid(),
  user_id   uuid not null default auth.uid() references auth.users (id) on delete cascade,
  exercise  text not null default 'pushup' check (exercise in ('pushup', 'pullup')),
  reps      integer not null check (reps > 0 and reps <= 10000),
  done_at   timestamptz not null default now()
);

create index if not exists workout_sets_user_ex_done_idx on public.workout_sets (user_id, exercise, done_at desc);

-- Let signed-in users reach this table through the Data API (needed when
-- "Grant API access to new tables automatically" was left off). RLS below still limits them to their own rows.
grant select, insert, delete on public.workout_sets to authenticated;

-- Row Level Security: every signed-in person can only see, add and delete their own sets.
alter table public.workout_sets enable row level security;

drop policy if exists "read own sets" on public.workout_sets;
create policy "read own sets" on public.workout_sets
  for select to authenticated using ((select auth.uid()) = user_id);

drop policy if exists "add own sets" on public.workout_sets;
create policy "add own sets" on public.workout_sets
  for insert to authenticated with check ((select auth.uid()) = user_id);

drop policy if exists "delete own sets" on public.workout_sets;
create policy "delete own sets" on public.workout_sets
  for delete to authenticated using ((select auth.uid()) = user_id);
