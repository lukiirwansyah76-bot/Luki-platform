-- LUKI PLATFORM: persistent likes and comments for luki_videos
-- Run once in Supabase SQL Editor. Separate from the existing profiles schema.

create table if not exists public.luki_video_likes (
  id uuid primary key default gen_random_uuid(),
  video_id uuid not null references public.luki_videos(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint luki_video_likes_unique unique (video_id, user_id)
);

create table if not exists public.luki_video_comments (
  id uuid primary key default gen_random_uuid(),
  video_id uuid not null references public.luki_videos(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  body text not null check (char_length(trim(body)) between 1 and 2000),
  created_at timestamptz not null default now()
);

create index if not exists luki_video_likes_video_idx
  on public.luki_video_likes(video_id);
create index if not exists luki_video_comments_video_idx
  on public.luki_video_comments(video_id, created_at desc);

alter table public.luki_video_likes enable row level security;
alter table public.luki_video_comments enable row level security;

drop policy if exists "Public can read LUKI video likes" on public.luki_video_likes;
create policy "Public can read LUKI video likes"
on public.luki_video_likes for select to anon, authenticated using (true);

drop policy if exists "Authenticated users like as themselves" on public.luki_video_likes;
create policy "Authenticated users like as themselves"
on public.luki_video_likes for insert to authenticated
with check (
  user_id = auth.uid()
  and exists (select 1 from public.luki_videos v
              where v.id = video_id and v.visibility = 'public')
);

drop policy if exists "Users remove own LUKI video likes" on public.luki_video_likes;
create policy "Users remove own LUKI video likes"
on public.luki_video_likes for delete to authenticated
using (user_id = auth.uid());

drop policy if exists "Public can read LUKI video comments" on public.luki_video_comments;
create policy "Public can read LUKI video comments"
on public.luki_video_comments for select to anon, authenticated using (true);

drop policy if exists "Authenticated users comment on public LUKI videos" on public.luki_video_comments;
create policy "Authenticated users comment on public LUKI videos"
on public.luki_video_comments for insert to authenticated
with check (
  user_id = auth.uid()
  and exists (select 1 from public.luki_videos v
              where v.id = video_id and v.visibility = 'public')
);

drop policy if exists "Users delete own LUKI video comments" on public.luki_video_comments;
create policy "Users delete own LUKI video comments"
on public.luki_video_comments for delete to authenticated
using (
  user_id = auth.uid()
  or exists (select 1 from public.luki_videos v
             where v.id = video_id and v.user_id = auth.uid())
);

-- Pastikan Data API memiliki hak SQL; RLS tetap membatasi baris yang boleh diakses.
grant usage on schema public to anon, authenticated;
grant select, insert, delete on table public.luki_video_likes to authenticated;
grant select on table public.luki_video_likes to anon;
grant select, insert, delete on table public.luki_video_comments to authenticated;
grant select on table public.luki_video_comments to anon;
