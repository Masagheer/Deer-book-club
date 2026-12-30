-- The owner and admins can drop the current book for the whole bookclub (DNF).
--
--  * A dropped book stays on the Past books shelf, marked DNF, but never counts
--    as completed: not in the club's number, the statistics or the year-end vote.
--  * Its file and comments follow the same rules as a finished book: members can
--    save a copy for 7 days, then they are removed.
--  * When every member pressed DNF themselves and nobody finished, the book is
--    dropped too. Until now that counted as a finished book.
--  * Admins can change the current book's title and cover, like the owner.

alter table public.bookclub_books drop constraint bookclub_books_status_check;
alter table public.bookclub_books add constraint bookclub_books_status_check
  check (status in ('reading', 'completed', 'dropped'));

-- ───────────────────── dropping ─────────────────────

create or replace function public.drop_book_internal(p_book uuid)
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
  set status = 'dropped', completed_at = now(), members_at_close = members,
      cleanup_after = until
  where id = b.id;

  delete from notifications
   where book_id = b.id and type in ('book_comment', 'book_reply');

  insert into notifications (recipient_id, type, title, body, bookclub_id, book_id)
  select m.user_id, 'book_completed', 'Your bookclub dropped ' || b.title,
         'It doesn''t count as a finished book. To keep it with all its comments, save a copy to your phone by ' ||
         public.book_save_date(b.bookclub_id, until) ||
         '. After that the shared copy and its comments are deleted.',
         b.bookclub_id, b.id
  from bookclub_members m
  where m.bookclub_id = b.bookclub_id and m.status = 'active';
end $$;

create or replace function public.drop_book(p_book uuid)
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare club uuid;
begin
  select bookclub_id into club from bookclub_books where id = p_book;
  if club is null or not public.is_bookclub_admin(club) then
    raise exception 'not allowed';
  end if;
  perform public.drop_book_internal(p_book);
end $$;

revoke execute on function public.drop_book_internal(uuid) from public, anon, authenticated;
revoke execute on function public.drop_book(uuid) from public, anon;
grant execute on function public.drop_book(uuid) to authenticated;

-- As before, but a book that nobody finished is dropped instead of completed.
create or replace function public.try_complete_book(p_book uuid)
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare club uuid; pending int;
begin
  select bookclub_id into club from bookclub_books where id = p_book and status = 'reading';
  if club is null then return; end if;
  if not exists (select 1 from bookclubs where id = club) then return; end if;

  select count(*) into pending
  from bookclub_members m
  left join bookclub_book_progress p
    on p.bookclub_book_id = p_book and p.user_id = m.user_id
  where m.bookclub_id = club and m.status = 'active'
    and p.finished_at is null and p.dnf_at is null;
  if pending > 0 then return; end if;

  if exists (select 1 from bookclub_book_progress
             where bookclub_book_id = p_book and finished_at is not null) then
    perform public.complete_book_internal(p_book);
  elsif exists (select 1 from bookclub_book_progress
                where bookclub_book_id = p_book and dnf_at is not null) then
    perform public.drop_book_internal(p_book);
  end if;
end $$;

-- ───────────────────── a dropped book is closed too ─────────────────────

create or replace function public.freeze_progress()
returns trigger
language plpgsql security definer set search_path to 'public'
as $$
begin
  if exists (select 1 from bookclub_books
             where id = new.bookclub_book_id and status <> 'reading') then
    if tg_op = 'UPDATE' then return old; else return null; end if;
  end if;
  return new;
end $$;

-- These functions are long and only one condition changes in each, so they are
-- edited where they are. Stops if the text is not what this was written for.
do $$
declare
  f record; src text; changed text;
begin
  for f in select * from (values
    ('public.purge_book(uuid)',
     'status = ''completed''', 'status in (''completed'', ''dropped'')'),
    ('public.finished_books_tick()',
     'status = ''completed''', 'status in (''completed'', ''dropped'')'),
    ('public.export_book_comments(uuid)',
     'st <> ''completed''', 'st not in (''completed'', ''dropped'')'),
    ('public.get_bookclub_card(uuid)',
     'k.status <> ''reading''', 'k.status = ''completed''')
  ) as t(fn, old_text, new_text)
  loop
    src := pg_get_functiondef(f.fn::regprocedure);
    changed := replace(src, f.old_text, f.new_text);
    if changed = src then raise exception '% has changed, update this file', f.fn; end if;
    execute changed;
  end loop;
end $$;

-- ───────────────────── admins can edit the book ─────────────────────

drop policy "Bookclub owners can update books" on public.bookclub_books;
create policy "Owners and admins can update bookclub books" on public.bookclub_books
  for update to authenticated
  using (exists (
    select 1 from public.bookclub_members m
    where m.bookclub_id = bookclub_books.bookclub_id
      and m.user_id = (select auth.uid()) and m.status = 'active'
      and m.role in ('owner', 'admin')))
  with check (exists (
    select 1 from public.bookclub_members m
    where m.bookclub_id = bookclub_books.bookclub_id
      and m.user_id = (select auth.uid()) and m.status = 'active'
      and m.role in ('owner', 'admin')));
