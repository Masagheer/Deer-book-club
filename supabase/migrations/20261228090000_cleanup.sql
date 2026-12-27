-- Keeps the database and the storage buckets clean after something is deleted.
--
--   a club or book is deleted   -> its rows go with it, notifications included
--   someone leaves or is removed-> their unfinished reading and club notices go
--   an account is deleted       -> everything that says who they were goes
--   files                       -> once an hour, files nothing uses are removed
--   every day                   -> old requests, invitations and notices go
--
-- Needs the storage-cleanup edge function (supabase/functions/storage-cleanup).

begin;

create extension if not exists pg_net;

-- ───────────────────── links between tables ─────────────────────

-- A notification about a book or comment goes when the book or comment goes.
delete from public.notifications n
where (n.book_id is not null
       and not exists (select 1 from public.bookclub_books b where b.id = n.book_id))
   or (n.comment_id is not null
       and not exists (select 1 from public.comments c where c.id = n.comment_id));

alter table public.notifications
  add constraint notifications_book_id_fkey foreign key (book_id)
    references public.bookclub_books(id) on delete cascade,
  add constraint notifications_comment_id_fkey foreign key (comment_id)
    references public.comments(id) on delete cascade;
create index if not exists notifications_book_idx on public.notifications (book_id);
create index if not exists notifications_comment_idx on public.notifications (comment_id);

-- Having reviewed a join request must not stop someone deleting their account.
alter table public.bookclub_join_requests
  drop constraint if exists bookclub_join_requests_reviewed_by_fkey;
alter table public.bookclub_join_requests
  add constraint bookclub_join_requests_reviewed_by_fkey foreign key (reviewed_by)
    references auth.users(id) on delete set null;

-- Stickers belong to the club, so they stay when the admin who added them goes.
alter table public.stickers alter column created_by drop not null;
alter table public.stickers drop constraint if exists stickers_created_by_fkey;
alter table public.stickers
  add constraint stickers_created_by_fkey foreign key (created_by)
    references auth.users(id) on delete set null;

-- Left over from an earlier idea: it writes to a table that was never made.
drop function if exists public.queue_bookclub_files();

-- ───────────────────── someone leaves a club ─────────────────────

-- Finished books keep their progress and ratings (the year-end recap needs
-- them), and comments stay until the book is finished.
create or replace function public.cleanup_after_member_left()
returns trigger language plpgsql security definer set search_path to 'public' as $$
begin
  -- the whole club or account is going: the cascades take care of it
  if not exists (select 1 from bookclubs where id = old.bookclub_id)
     or not exists (select 1 from auth.users where id = old.user_id) then
    return old;
  end if;

  delete from bookclub_book_progress p using bookclub_books b
  where b.id = p.bookclub_book_id and b.status = 'reading'
    and p.bookclub_id = old.bookclub_id and p.user_id = old.user_id;

  delete from reading_days d using bookclub_books b
  where b.id = d.book_id and b.status = 'reading'
    and b.bookclub_id = old.bookclub_id and d.user_id = old.user_id;

  -- the time still counts for the reader's own day, just not for the club
  update reading_sessions s set bookclub_id = null, book_id = null
  from bookclub_books b
  where b.id = s.book_id and b.status = 'reading'
    and s.bookclub_id = old.bookclub_id and s.user_id = old.user_id;

  -- votes in a year-end round whose results aren't made yet
  delete from yearend_votes v using yearend_questions q, yearend_rounds r
  where q.id = v.question_id and r.bookclub_id = q.bookclub_id and r.year = q.year
    and r.recap is null and q.bookclub_id = old.bookclub_id and v.user_id = old.user_id;
  delete from yearend_ballots a using yearend_rounds r
  where r.bookclub_id = a.bookclub_id and r.year = a.year
    and r.recap is null and a.bookclub_id = old.bookclub_id and a.user_id = old.user_id;

  delete from bookclub_join_requests
  where bookclub_id = old.bookclub_id and requester_id = old.user_id;
  delete from notifications
  where bookclub_id = old.bookclub_id and recipient_id = old.user_id;

  return old;
end $$;

-- Triggers run in name order. This one has to come before
-- members_recheck_complete, which may finish the book for those who are left.
create or replace trigger members_cleanup after delete on public.bookclub_members
  for each row execute function public.cleanup_after_member_left();

-- ───────────────────── an account is deleted ─────────────────────

-- Runs just before the user goes. The cascades already remove their profile,
-- books, streaks, progress, votes, likes and memberships; this does the rest.
create or replace function public.cleanup_before_user_deleted()
returns trigger language plpgsql security definer set search_path to 'public' as $$
begin
  delete from bookclubs where owner_id = old.id;

  -- A comment that others replied to becomes an empty shell, so their replies
  -- stay. The rest are deleted.
  with shells as (
    update comments c
    set user_id = null, body = 'This comment was deleted', media_url = null, media_type = null
    where c.user_id = old.id
      and exists (select 1 from comments r
                  where r.parent_id = c.id and r.user_id is distinct from old.id)
    returning c.id)
  delete from comment_likes l using shells where l.comment_id = shells.id;
  delete from comments where user_id = old.id;

  -- these carry their username and what they wrote
  delete from notifications where sender_id = old.id;

  -- the stars stay in the club's average, without a name or a review
  update book_ratings set review_text = null, review_url = null where user_id = old.id;

  -- comments of theirs that were quoted in saved results
  update book_discussion_snapshots
  set stats = jsonb_set(stats #- array['members', old.id::text], '{top}',
    (select coalesce(jsonb_agg(c order by n), '[]')
     from jsonb_array_elements(stats->'top') with ordinality as t(c, n)
     where c->>'user' is distinct from old.id::text))
  where stats->'members' ? old.id::text;

  update yearend_rounds
  set recap = jsonb_set(recap, '{books}',
    (select jsonb_agg(jsonb_set(b, '{top_comments}',
        (select coalesce(jsonb_agg(c order by m), '[]')
         from jsonb_array_elements(b->'top_comments') with ordinality as u(c, m)
         where c->>'user' is distinct from old.id::text)) order by n)
     from jsonb_array_elements(recap->'books') with ordinality as t(b, n)))
  where recap @> jsonb_build_object('books', jsonb_build_array(
    jsonb_build_object('top_comments', jsonb_build_array(
      jsonb_build_object('user', old.id)))));

  return old;
end $$;

create or replace trigger before_auth_user_deleted before delete on auth.users
  for each row execute function public.cleanup_before_user_deleted();

-- ───────────────────── files ─────────────────────

-- Files that no row points to. Files younger than an hour are left alone,
-- because the app uploads a file first and saves its link after that.
--
-- IMPORTANT: when a new column stores a link or path to one of these buckets,
-- add it to "used". Otherwise its files are removed.
create or replace function public.unused_files(p_limit integer default 1000)
returns table (bucket text, path text)
language sql stable security definer set search_path to '' as $$
  with used (bucket, path) as (
    select 'avatars', substring(avatar_url from '/avatars/([^?]+)') from public.profiles
    union all
    select 'bookclub-images', substring(image_url from '/bookclub-images/([^?]+)')
    from public.bookclubs
    union all
    select 'bookclub-book-covers', substring(cover_url from '/bookclub-book-covers/([^?]+)')
    from public.bookclub_books
    union all
    select 'bookclub-epubs', epub_path from public.bookclub_books
    union all
    select 'bookclub-stickers', s.path from public.stickers s
    union all
    select 'comment-media', substring(media_url from '/comment-media/([^?]+)')
    from public.comments
  )
  select o.bucket_id, o.name
  from storage.objects o
  where o.bucket_id in ('avatars', 'bookclub-images', 'bookclub-book-covers',
                        'bookclub-epubs', 'bookclub-stickers', 'comment-media')
    and greatest(o.created_at, o.updated_at) < now() - interval '1 hour'
    and o.name not like '%.emptyFolderPlaceholder' -- made by the dashboard
    and not exists (select 1 from used u where u.bucket = o.bucket_id and u.path = o.name)
  limit p_limit;
$$;

-- ───────────────────── every day ─────────────────────

create or replace function public.daily_cleanup()
returns void language plpgsql security definer set search_path to 'public' as $$
begin
  -- both take their notifications with them
  delete from bookclub_join_requests where created_at < now() - interval '30 days';
  delete from bookclub_invitations
  where status = 'pending' and created_at < now() - interval '90 days';

  delete from notifications
  where created_at < now() - interval '30 days'
    and (type <> 'bookclub_invite' or created_at < now() - interval '90 days');

  -- the log of these jobs grows by hundreds of lines a day
  delete from cron.job_run_details where end_time < now() - interval '14 days';
end $$;

revoke all on function public.cleanup_after_member_left() from public, anon, authenticated;
revoke all on function public.cleanup_before_user_deleted() from public, anon, authenticated;
revoke all on function public.unused_files(integer) from public, anon, authenticated;
revoke all on function public.daily_cleanup() from public, anon, authenticated;
grant execute on function public.unused_files(integer) to service_role;

-- ───────────────────── schedule ─────────────────────

-- One daily job instead of three that overlapped.
select cron.unschedule(jobid) from cron.job
where command ilike '%delete from public.bookclub_join_requests%'
   or command ilike '%delete from public.notifications%';

select cron.schedule('daily-cleanup', '0 3 * * *', 'select public.daily_cleanup()');

-- Files can only be removed through the Storage API, so this calls the edge
-- function, and only when there is something to remove.
select cron.schedule('storage-cleanup', '20 * * * *', $job$
  select net.http_post(
    url := 'https://jilzlknrrtipfxkxijqg.supabase.co/functions/v1/storage-cleanup')
  where exists (select 1 from public.unused_files(1))
$job$);

commit;
