-- The chat after a chapter. Its messages are comments in a conversation with
-- an empty quote and no length (start_char = end_char), at the last character
-- of the chapter. This table remembers who opened that chat, so that it can
-- show "Noor finished the chapter and joined".

create table public.chapter_joins (
  book_id uuid not null references public.bookclub_books (id) on delete cascade,
  at_char integer not null check (at_char >= 0), -- the chapter's last character
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (book_id, at_char, user_id)
);
create index chapter_joins_user_idx on public.chapter_joins (user_id);

alter table public.chapter_joins enable row level security;
revoke all on public.chapter_joins from anon, authenticated;
grant select on public.chapter_joins to authenticated;
grant insert (book_id, at_char, user_id) on public.chapter_joins to authenticated;

create policy "members read chapter joins" on public.chapter_joins
  for select to authenticated using (
    exists (
      select 1 from public.bookclub_books b
      where b.id = book_id
        and b.bookclub_id = any ((select public.my_club_ids())::uuid[]))
    and user_id <> all ((select public.my_blocked_ids())::uuid[]));

create policy "members join chapter chats" on public.chapter_joins
  for insert to authenticated with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.bookclub_books b
      where b.id = book_id
        and b.bookclub_id = any ((select public.my_club_ids())::uuid[])));

alter publication supabase_realtime add table public.chapter_joins;

-- As before, and the joins go with the comments.
create or replace function public.purge_book(p_book uuid)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  perform 1 from bookclub_books
  where id = p_book and status in ('completed', 'dropped')
    and cleaned_at is null and cleanup_after < now() for update;
  if not found then return; end if;

  -- the recap's numbers, before the comments go
  insert into book_discussion_snapshots (book_id, stats)
  values (p_book, public.book_discussion(p_book)) on conflict do nothing;

  -- cascades to comments and likes
  delete from comment_threads where book_id = p_book;
  delete from chapter_joins where book_id = p_book;
  delete from book_text_maps where book_id = p_book;
  delete from notifications where book_id = p_book
    and type in ('book_comment', 'book_reply', 'book_completed', 'book_save_reminder');

  -- page_count and genres stay: the recap counts pages and genres with them
  update bookclub_books
  set epub_path = null, copy_url = null, description = null, required_type = null,
      required_start = null, required_end = null, audiobook_url = null,
      admin_note = null, chapter_count = null, cleaned_at = now()
  where id = p_book;
end $function$;
