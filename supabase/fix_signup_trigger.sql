-- LUKI PLATFORM: harden signup profile trigger against duplicate usernames.
-- Safe to run in Supabase SQL Editor. Existing profiles and users are preserved.

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  generated_username text;
  display_label text;
  inserted_rows integer;
begin
  generated_username :=
    coalesce(
      nullif(
        regexp_replace(
          lower(coalesce(new.raw_user_meta_data->>'username','')),
          '[^a-z0-9_]', '', 'g'
        ), ''
      ),
      'user_' || substr(replace(new.id::text, '-', ''), 1, 12)
    );

  display_label := coalesce(
    nullif(new.raw_user_meta_data->>'display_name', ''),
    nullif(new.raw_user_meta_data->>'name', ''),
    'LUKI Creator'
  );

  -- First try the requested username. Ignore any unique-key collision.
  insert into public.profiles(user_id, username, display_name)
  values (new.id, generated_username, display_label)
  on conflict do nothing;

  get diagnostics inserted_rows = row_count;

  -- If username was already taken, retry with a stable user-specific username.
  -- If this user already has a profile, the user_id conflict is safely ignored.
  if inserted_rows = 0 then
    insert into public.profiles(user_id, username, display_name)
    values (
      new.id,
      'user_' || substr(replace(new.id::text, '-', ''), 1, 20),
      display_label
    )
    on conflict (user_id) do nothing;
  end if;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;

create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();
