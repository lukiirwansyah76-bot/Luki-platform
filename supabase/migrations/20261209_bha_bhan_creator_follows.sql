-- BHA-BHAN: persistent creator follows.
-- Apply manually in the Supabase SQL Editor after reviewing the target project.
-- This migration is additive and does not modify or delete existing profile/video data.

begin;

create table if not exists public.bha_creator_follows (
  follower_id uuid not null references auth.users(id) on delete cascade,
  following_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint bha_creator_follows_pk primary key (follower_id, following_id),
  constraint bha_creator_follows_no_self check (follower_id <> following_id)
);

create index if not exists bha_creator_follows_following_idx
  on public.bha_creator_follows (following_id, created_at desc);

create index if not exists bha_creator_follows_follower_idx
  on public.bha_creator_follows (follower_id, created_at desc);

alter table public.bha_creator_follows enable row level security;

drop policy if exists "Authenticated can read creator follows" on public.bha_creator_follows;
create policy "Authenticated can read creator follows"
  on public.bha_creator_follows
  for select to authenticated
  using (true);

drop policy if exists "Users follow as themselves" on public.bha_creator_follows;
create policy "Users follow as themselves"
  on public.bha_creator_follows
  for insert to authenticated
  with check (
    follower_id = (select auth.uid())
    and following_id <> (select auth.uid())
  );

drop policy if exists "Users unfollow as themselves" on public.bha_creator_follows;
create policy "Users unfollow as themselves"
  on public.bha_creator_follows
  for delete to authenticated
  using (follower_id = (select auth.uid()));

grant usage on schema public to authenticated;
grant select, insert, delete on public.bha_creator_follows to authenticated;

commit;
