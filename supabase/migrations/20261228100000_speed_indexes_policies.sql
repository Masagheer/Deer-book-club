-- Makes reading and deleting faster. No data and no permissions change.
--
-- 1. Indexes on columns that point at another table. Without one, deleting a
--    club, a book or a user has to read every row of these tables.
-- 2. The same access rules, written so Postgres looks up "which clubs am I in"
--    once per query instead of once per row.

-- ---------------------------------------------------------------- 1. indexes

create index if not exists acorn_ledger_club_idx on public.acorn_ledger (bookclub_id);
create index if not exists book_ratings_club_idx on public.book_ratings (bookclub_id);
create index if not exists book_ratings_user_idx on public.book_ratings (user_id);
create index if not exists progress_user_idx on public.bookclub_book_progress (user_id);
create index if not exists progress_club_idx on public.bookclub_book_progress (bookclub_id);
create index if not exists invitations_invitee_idx on public.bookclub_invitations (invitee_id);
create index if not exists invitations_inviter_idx on public.bookclub_invitations (inviter_id);
create index if not exists join_requests_requester_idx on public.bookclub_join_requests (requester_id);
create index if not exists join_requests_reviewer_idx on public.bookclub_join_requests (reviewed_by);
create index if not exists bookclubs_owner_idx on public.bookclubs (owner_id);
create index if not exists comment_likes_user_idx on public.comment_likes (user_id);
create index if not exists comment_threads_club_idx on public.comment_threads (bookclub_id);
create index if not exists comment_threads_creator_idx on public.comment_threads (created_by);
create index if not exists comments_parent_idx on public.comments (parent_id);
create index if not exists comments_user_idx on public.comments (user_id);
create index if not exists notifications_club_idx on public.notifications (bookclub_id);
create index if not exists notifications_invite_idx on public.notifications (invite_id);
create index if not exists notifications_join_request_idx on public.notifications (join_request_id);
create index if not exists notifications_sender_idx on public.notifications (sender_id);
create index if not exists notifications_thread_idx on public.notifications (thread_id);
create index if not exists reading_days_user_idx on public.reading_days (user_id);
create index if not exists stickers_creator_idx on public.stickers (created_by);
create index if not exists user_reading_days_club_idx on public.user_reading_days (bookclub_id);

-- ----------------------------------------------------------- 2. access rules

-- The clubs the signed-in reader is an active member of.
create or replace function public.my_club_ids()
returns uuid[]
language sql stable security definer
set search_path to 'public'
as $$
  select coalesce(array_agg(m.bookclub_id), '{}')
  from public.bookclub_members m
  where m.user_id = auth.uid() and m.status = 'active';
$$;
revoke all on function public.my_club_ids() from public, anon;
grant execute on function public.my_club_ids() to authenticated, service_role;

-- reading: "is this row from one of my clubs?"
alter policy "Members can view bookclub members" on public.bookclub_members
  using (bookclub_id = any ((select public.my_club_ids())::uuid[]));
alter policy "members read ratings" on public.book_ratings
  using (bookclub_id = any ((select public.my_club_ids())::uuid[]));
alter policy "members read progress" on public.bookclub_book_progress
  using (bookclub_id = any ((select public.my_club_ids())::uuid[]));
alter policy "members read threads" on public.comment_threads
  using (bookclub_id = any ((select public.my_club_ids())::uuid[]));
alter policy "members read stickers" on public.stickers
  using (bookclub_id = any ((select public.my_club_ids())::uuid[]));
alter policy "members read comments" on public.comments
  using (exists (
    select 1 from public.comment_threads t
    where t.id = comments.thread_id
      and t.bookclub_id = any ((select public.my_club_ids())::uuid[])));
alter policy "members read likes" on public.comment_likes
  using (exists (
    select 1 from public.comments c
    join public.comment_threads t on t.id = c.thread_id
    where c.id = comment_likes.comment_id
      and t.bookclub_id = any ((select public.my_club_ids())::uuid[])));

alter policy "Members can view their bookclubs" on public.bookclubs
  using (owner_id = (select auth.uid())
         or id = any ((select public.my_club_ids())::uuid[]));

-- "is this row mine?": look up who is signed in once, not for every row
alter policy "read own acorns" on public.acorn_ledger
  using (user_id = (select auth.uid()));
alter policy "read own reading days" on public.user_reading_days
  using (user_id = (select auth.uid()));
alter policy "own books: select" on public.user_books
  using (user_id = (select auth.uid()));
alter policy "own books: update" on public.user_books
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
alter policy "own books: delete" on public.user_books
  using (user_id = (select auth.uid()));
alter policy "edit own rating" on public.book_ratings
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
alter policy "members can update own progress" on public.bookclub_book_progress
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
alter policy "authors delete comments" on public.comments
  using (user_id = (select auth.uid()));
alter policy "members unlike" on public.comment_likes
  using (user_id = (select auth.uid()));

-- Rules that were fully covered by another rule on the same table. Postgres
-- ran both for every row.
drop policy if exists "members can view progress" on public.bookclub_book_progress;
drop policy if exists "members can insert own progress" on public.bookclub_book_progress;
drop policy if exists "update own progress" on public.bookclub_book_progress;
drop policy if exists "Users can view their own profile" on public.profiles;
