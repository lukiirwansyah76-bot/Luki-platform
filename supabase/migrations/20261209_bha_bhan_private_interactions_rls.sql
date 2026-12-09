-- BHA-BHAN security hardening: interactions must never reveal private-video activity.
-- Safe, additive migration. Does not drop user data or alter the luki_videos table.
-- Review the target project before running in Supabase SQL Editor.

begin;

alter table public.luki_video_likes enable row level security;
alter table public.luki_video_comments enable row level security;

drop policy if exists "Public can read LUKI video likes" on public.luki_video_likes;
drop policy if exists "Public can read BHA-BHAN likes on public videos" on public.luki_video_likes;
create policy "Public can read BHA-BHAN likes on public videos"
on public.luki_video_likes
for select to anon, authenticated
using (
  exists (
    select 1
    from public.luki_videos v
    where v.id = video_id
      and (v.visibility = 'public' or v.user_id = (select auth.uid()))
  )
);

drop policy if exists "Public can read LUKI video comments" on public.luki_video_comments;
drop policy if exists "Public can read BHA-BHAN comments on public videos" on public.luki_video_comments;
create policy "Public can read BHA-BHAN comments on public videos"
on public.luki_video_comments
for select to anon, authenticated
using (
  exists (
    select 1
    from public.luki_videos v
    where v.id = video_id
      and (v.visibility = 'public' or v.user_id = (select auth.uid()))
  )
);

-- Keep inserts restricted to authenticated users interacting with public videos.
drop policy if exists "Authenticated users like as themselves" on public.luki_video_likes;
create policy "Authenticated users like as themselves"
on public.luki_video_likes
for insert to authenticated
with check (
  user_id = (select auth.uid())
  and exists (
    select 1 from public.luki_videos v
    where v.id = video_id and v.visibility = 'public'
  )
);

drop policy if exists "Authenticated users comment on public LUKI videos" on public.luki_video_comments;
create policy "Authenticated users comment on public BHA-BHAN videos"
on public.luki_video_comments
for insert to authenticated
with check (
  user_id = (select auth.uid())
  and char_length(trim(body)) between 1 and 2000
  and exists (
    select 1 from public.luki_videos v
    where v.id = video_id and v.visibility = 'public'
  )
);

-- A user may remove their own like; a video owner may moderate comments on their video.
drop policy if exists "Users remove own LUKI video likes" on public.luki_video_likes;
create policy "Users remove own BHA-BHAN likes"
on public.luki_video_likes
for delete to authenticated
using (user_id = (select auth.uid()));

drop policy if exists "Users delete own LUKI video comments" on public.luki_video_comments;
create policy "Users delete own BHA-BHAN comments"
on public.luki_video_comments
for delete to authenticated
using (
  user_id = (select auth.uid())
  or exists (
    select 1 from public.luki_videos v
    where v.id = video_id and v.user_id = (select auth.uid())
  )
);

commit;
