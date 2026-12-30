-- Closes two privacy gaps.
--
--  * Looking up a profile gave any signed-in user that person's email address.
--    Now only your own profile comes with an email.
--  * Any signed-in user could download or upload the book files of any bookclub.
--    Now only a club's active members can download them, and only its owner and
--    admins can upload them. Files are stored as <bookclub id>/<book id>/book.epub.

-- ───────────────────── emails ─────────────────────

-- The email column stays, so app versions already installed keep working.
create or replace function public.get_public_profile(p_user_id uuid)
returns table(username text, avatar_url text, bio text,
              created_at timestamptz, goodreads_url text, email text)
language sql stable security definer set search_path to ''
as $$
  select p.username::text, p.avatar_url::text, p.bio::text,
         p.created_at, p.goodreads_url::text,
         case when p.id = (select auth.uid()) then u.email::text end
  from public.profiles p
  left join auth.users u on u.id = p.id
  where p.id = p_user_id
    and (select auth.uid()) is not null;
$$;

-- ───────────────────── book files ─────────────────────

drop policy if exists "authenticated can read epubs" on storage.objects;
drop policy if exists "members read bookclub epubs" on storage.objects;
create policy "members read bookclub epubs" on storage.objects
for select to authenticated
using (
  bucket_id = 'bookclub-epubs'
  and (storage.foldername(name))[1] = any ((select public.my_club_ids())::text[])
);

drop policy if exists "Authenticated users can upload bookclub EPUBs" on storage.objects;
drop policy if exists "admins upload bookclub epubs" on storage.objects;
create policy "admins upload bookclub epubs" on storage.objects
for insert to authenticated
with check (
  bucket_id = 'bookclub-epubs'
  and exists (
    select 1 from public.bookclub_members m
    where m.bookclub_id::text = (storage.foldername(objects.name))[1]
      and m.user_id = (select auth.uid())
      and m.status = 'active'
      and m.role in ('owner', 'admin')
  )
);
