-- The tabs on a person's profile follow their bookclubs by themselves.
--
--  * Read: also the books they finished with their bookclubs, not only the
--    ones from Goodreads.
--  * Reading: also a club's current book they haven't opened yet.
--  * Bookclubs: members, their role, and the book the club is reading.
--
-- App versions already installed keep working: the names of the functions and
-- the columns they knew are the same, the new columns come after them.
-- Books and clubs of a private bookclub are only shown to its members (and in
-- "Read" to the person themselves, who may have left the club since).

begin;

-- "The Shining " and "the shining" are the same book, and so are
-- "A Sorceress Comes to Call" and "Sorceress Comes to Call".
create or replace function public.book_match_key(p_title text, p_author text)
returns text
language sql immutable set search_path to ''
as $$
  select regexp_replace(lower(btrim(coalesce(p_title, ''))), '^(the|an|a)\s+', '')
         || '|' || lower(btrim(coalesce(p_author, '')));
$$;

drop function public.get_profile_read_books(uuid);
create function public.get_profile_read_books(p_user_id uuid)
returns table(title text, author text, cover_url text, rating numeric,
              date_read date, pages integer, club_names text)
language sql stable security definer set search_path to 'public'
as $$
  with books as (
    select b.title, b.author, nullif(b.cover_url, '') as cover_url, b.rating,
           b.date_read, b.pages, null::text as club, b.imported_at as added,
           0 as from_club
    from user_books b
    where b.user_id = p_user_id and b.status = 'read'
    union all
    select b.title, b.author, nullif(b.cover_url, ''), r.stars::numeric,
           case when b.source = 'app' then
             ((p.finished_at at time zone 'utc')
               + make_interval(mins => coalesce(me.tz_offset_minutes, 0)))::date
           end,
           b.page_count, c.name, coalesce(p.finished_at, b.completed_at), 1
    from bookclub_books b
    join bookclubs c on c.id = b.bookclub_id
    left join profiles me on me.id = p_user_id
    left join bookclub_book_progress p
      on p.bookclub_book_id = b.id and p.user_id = p_user_id
    left join book_ratings r on r.book_id = b.id and r.user_id = p_user_id
    where (select auth.uid()) is not null
      and (
        (p.finished_at is not null and p.dnf_at is null)
        -- a past book added by hand has no reading progress: the people who
        -- rated it read it
        or (b.source = 'imported' and b.status = 'completed' and r.stars is not null)
      )
      and (p_user_id = (select auth.uid()) or not c.is_private
           or c.id = any ((select public.my_club_ids())::uuid[]))
  )
  -- read with two clubs, or also on Goodreads: one book
  select (array_agg(x.title order by x.from_club, x.added desc))[1],
         (array_agg(x.author order by x.from_club, x.added desc))[1],
         (array_agg(x.cover_url order by x.from_club, x.added desc)
            filter (where x.cover_url is not null))[1],
         (array_agg(x.rating order by x.from_club, x.added desc)
            filter (where x.rating is not null))[1],
         max(x.date_read),
         (array_agg(x.pages order by x.from_club, x.added desc)
            filter (where x.pages is not null))[1],
         string_agg(distinct x.club, ', ')
  from books x
  group by public.book_match_key(x.title, x.author)
  order by max(x.date_read) desc nulls last, max(x.added) desc;
$$;

create or replace function public.get_profile_reading_books(p_user_id uuid)
returns table(book_id uuid, title text, author text, cover_url text,
              progress double precision, bookclub_id uuid, bookclub_name text)
language sql stable security definer set search_path to 'public'
as $$
  select b.id, b.title, b.author, b.cover_url,
         coalesce(p.progress, 0)::double precision, c.id, c.name
  from bookclub_members m
  join bookclubs c on c.id = m.bookclub_id
  join bookclub_books b on b.bookclub_id = c.id and b.status = 'reading'
  left join bookclub_book_progress p
    on p.bookclub_book_id = b.id and p.user_id = p_user_id
  where (select auth.uid()) is not null
    and m.user_id = p_user_id and m.status = 'active'
    and p.finished_at is null and p.dnf_at is null
    and (not c.is_private or c.id = any ((select public.my_club_ids())::uuid[]))
  order by p.updated_at desc nulls last, b.created_at desc;
$$;

drop function public.get_public_profile_bookclubs(uuid);
create function public.get_public_profile_bookclubs(p_user_id uuid)
returns table(id uuid, name text, image_url text, member_count integer, role text,
              book_title text, book_cover_url text,
              book_progress double precision, book_finished boolean)
language sql stable security definer set search_path to 'public'
as $$
  select c.id, c.name::text, c.image_url::text,
         (select count(*)::int from bookclub_members a
          where a.bookclub_id = c.id and a.status = 'active'),
         m.role, b.title, b.cover_url,
         -- nothing for someone who stopped reading it
         case when b.id is not null and p.dnf_at is null
              then coalesce(p.progress, 0) end::double precision,
         p.finished_at is not null and p.dnf_at is null
  from bookclub_members m
  join bookclubs c on c.id = m.bookclub_id
  left join lateral (
    select x.id, x.title, x.cover_url from bookclub_books x
    where x.bookclub_id = c.id and x.status = 'reading'
    order by x.created_at desc limit 1
  ) b on true
  left join bookclub_book_progress p
    on p.bookclub_book_id = b.id and p.user_id = p_user_id
  where (select auth.uid()) is not null
    and m.user_id = p_user_id and m.status = 'active'
    and (not c.is_private or c.id = any ((select public.my_club_ids())::uuid[]))
  order by (b.id is null), p.updated_at desc nulls last, m.joined_at desc;
$$;

revoke execute on function public.book_match_key(text, text) from public, anon, authenticated;
revoke execute on function public.get_profile_read_books(uuid) from public, anon;
revoke execute on function public.get_profile_reading_books(uuid) from public, anon;
revoke execute on function public.get_public_profile_bookclubs(uuid) from public, anon;
grant execute on function public.book_match_key(text, text) to service_role;
grant execute on function public.get_profile_read_books(uuid) to authenticated, service_role;
grant execute on function public.get_profile_reading_books(uuid) to authenticated, service_role;
grant execute on function public.get_public_profile_bookclubs(uuid) to authenticated, service_role;

commit;
