-- What happens after a bookclub finishes a book.
--
--  * When it closes: every member is told, and its comment notifications go.
--  * For 7 days (book_save_window): members can save a copy with all comments.
--  * The day before that ends: a reminder.
--  * After that: the file and the comments of that book, in that bookclub only,
--    are removed. Title, author, cover, dates, pages, genres, ratings, everyone's
--    progress and the discussion numbers for the year-end recap all stay.
--
-- Files are not removed here. The hourly storage cleanup removes files that no
-- row points to any more.

-- ───────────────────── notifications ─────────────────────

alter table public.notifications drop constraint notifications_type_check;
alter table public.notifications add constraint notifications_type_check check (type in (
  'bookclub_join_request', 'bookclub_join_pending', 'bookclub_join_approved',
  'bookclub_join_denied', 'book_comment', 'book_reply', 'book_completed',
  'book_save_reminder', 'bookclub_invite', 'bookclub_book_added', 'profile_updated',
  'app_update', 'bookclub_removed', 'bookclub_member_removed', 'bookclub_member_left',
  'bookclub_left', 'bookclub_promoted', 'bookclub_demoted', 'bookclub_added',
  'bookclub_member_joined', 'yearend_voting_open', 'yearend_premiere'));

-- The date shown to members, on the club's clock.
create or replace function public.book_save_date(p_club uuid, p_at timestamptz)
returns text
language sql stable security definer set search_path to 'public'
as $$
  select to_char((p_at at time zone 'utc') + public.yearend_offset(p_club), 'FMDD Mon YYYY');
$$;

-- ───────────────────── reading ─────────────────────

-- As before, plus: reading further cancels a DNF, as the app promises.
create or replace function public.stamp_progress()
returns trigger
language plpgsql
as $$
begin
  if new.progress >= 0.999 and new.finished_at is null then
    new.finished_at := now();
  end if;
  if tg_op = 'UPDATE' and new.progress > old.progress
     and new.dnf_at is not distinct from old.dnf_at then
    new.dnf_at := null;
  end if;
  return new;
end $$;

-- ───────────────────── closing a book ─────────────────────

create or replace function public.complete_book_internal(p_book uuid)
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare b record; members int; until timestamptz := now() + public.book_save_window();
begin
  select * into b from bookclub_books where id = p_book and status = 'reading' for update;
  if not found then return; end if;

  select count(*) into members from bookclub_members
  where bookclub_id = b.bookclub_id and status = 'active';

  update bookclub_books
  set status = 'completed', completed_at = now(), members_at_close = members,
      cleanup_after = until
  where id = b.id;

  delete from notifications
   where book_id = b.id and type in ('book_comment', 'book_reply');

  insert into notifications (recipient_id, type, title, body, bookclub_id, book_id)
  select m.user_id, 'book_completed', 'Your bookclub finished ' || b.title,
         'Rate it and see how everyone did. To keep the book with all its comments, save a copy to your phone by ' ||
         public.book_save_date(b.bookclub_id, until) ||
         '. After that the shared copy and its comments are deleted.',
         b.bookclub_id, b.id
  from bookclub_members m
  where m.bookclub_id = b.bookclub_id and m.status = 'active';
end $$;

-- ───────────────────── after the save window ─────────────────────

create or replace function public.purge_book(p_book uuid)
returns void
language plpgsql security definer set search_path to 'public'
as $$
begin
  perform 1 from bookclub_books
  where id = p_book and status = 'completed'
    and cleaned_at is null and cleanup_after < now() for update;
  if not found then return; end if;

  -- the recap's numbers, before the comments go
  insert into book_discussion_snapshots (book_id, stats)
  values (p_book, public.book_discussion(p_book)) on conflict do nothing;

  -- cascades to comments and likes
  delete from comment_threads where book_id = p_book;
  delete from notifications where book_id = p_book
    and type in ('book_comment', 'book_reply', 'book_completed', 'book_save_reminder');

  -- page_count and genres stay: the recap counts pages and genres with them
  update bookclub_books
  set epub_path = null, description = null, required_type = null,
      required_start = null, required_end = null, audiobook_url = null,
      admin_note = null, chapter_count = null, cleaned_at = now()
  where id = p_book;
end $$;

-- Runs once a day. Each book's last-but-one run before its deadline falls 24 to
-- 48 hours ahead of it, so everyone gets exactly one reminder.
create or replace function public.finished_books_tick()
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare r record;
begin
  insert into notifications (recipient_id, type, title, body, bookclub_id, book_id)
  select m.user_id, 'book_save_reminder', 'Last chance to save ' || b.title,
         'The shared copy and all its comments are deleted after ' ||
         public.book_save_date(b.bookclub_id, b.cleanup_after) ||
         '. If you already saved a copy to your phone, you are all set.',
         b.bookclub_id, b.id
  from bookclub_books b
  join bookclub_members m on m.bookclub_id = b.bookclub_id and m.status = 'active'
  where b.status = 'completed' and b.cleaned_at is null
    and b.cleanup_after > now() + interval '24 hours'
    and b.cleanup_after <= now() + interval '48 hours';

  -- an hour's grace for a copy that is still being saved
  for r in select id from bookclub_books
           where status = 'completed' and cleaned_at is null
             and cleanup_after < now() - interval '1 hour'
  loop
    begin
      perform public.purge_book(r.id);
    exception when others then
      raise warning 'purge_book % failed: %', r.id, sqlerrm;
    end;
  end loop;
end $$;

-- 3 PM UTC is 6 PM in Bahrain: a time people see a reminder.
select cron.schedule('finished-books', '0 15 * * *', 'select public.finished_books_tick()');

-- ───────────────────── who may do what ─────────────────────

-- Only complete_book (which checks for an admin) and the triggers may close a
-- book. Until now anyone could call this directly for any bookclub.
revoke execute on function public.complete_book_internal(uuid) from public, anon, authenticated;
revoke execute on function public.purge_book(uuid) from public, anon, authenticated;
revoke execute on function public.finished_books_tick() from public, anon, authenticated;
revoke execute on function public.book_save_date(uuid, timestamptz) from public, anon, authenticated;

-- The stats views showed every bookclub's results to everyone. Now they follow
-- the same rules as the tables: members see their own bookclubs.
alter view public.book_member_results set (security_invoker = on);
alter view public.book_stats set (security_invoker = on);
alter view public.member_stats set (security_invoker = on);
revoke all on public.book_member_results, public.book_stats, public.member_stats from anon;
