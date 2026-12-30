-- A bookclub may share its file when the book is free to share.
--
--  * Own copies stay the normal way. Whoever adds the book, the owner or an
--    admin, can share their file with the club instead, after confirming that
--    they are allowed to. Who confirmed it, and when, is kept with the book.
--  * They can change it later, both ways.
--  * The switch for the whole app stays above this: when it is off, every file
--    is shared.
--
-- Safe for the app version before this one: it can keep adding books.

alter table public.bookclub_books
  add column shared_by uuid references auth.users(id) on delete set null,
  add column shared_at timestamptz;

comment on column public.bookclub_books.shared_file is
  'The club''s file is shared with every member: someone confirmed that is allowed (shared_by), or the book is from before own copies';

-- Only the function below changes these, never the app directly.
create or replace function public.guard_shared_file()
returns trigger language plpgsql set search_path to ''
as $$
begin
  if current_user in ('authenticated', 'anon') then
    if tg_op = 'UPDATE' then
      new.shared_file := old.shared_file;
      new.shared_by := old.shared_by;
      new.shared_at := old.shared_at;
    else
      new.shared_file := false;
      new.shared_by := null;
      new.shared_at := null;
    end if;
  end if;
  return new;
end $$;
drop trigger books_guard_shared_file on public.bookclub_books;
create trigger books_guard_shared_file
  before insert or update of shared_file, shared_by, shared_at on public.bookclub_books
  for each row execute function public.guard_shared_file();

-- p_on = true means: I confirm that this book may be shared.
create function public.set_book_shared(p_book uuid, p_on boolean)
returns void language plpgsql security definer set search_path to ''
as $$
declare b public.bookclub_books;
begin
  select * into b from public.bookclub_books where id = p_book for update;
  if not found or not coalesce(public.is_bookclub_admin(b.bookclub_id), false) then
    raise exception 'not allowed';
  end if;
  if b.epub_path is null then raise exception 'no file'; end if;
  -- members' own copies could never be checked, so nobody could read it
  if not p_on and not exists (
    select 1 from public.book_text_maps where book_id = p_book) then
    raise exception 'text map missing';
  end if;
  update public.bookclub_books
  set shared_file = p_on,
      shared_by = case when p_on then auth.uid() end,
      shared_at = case when p_on then now() end
  where id = p_book;
end $$;

-- As before, plus p_shared. The default keeps the older app working.
drop function public.add_club_book(uuid, uuid, text, text, text, text, integer, text, jsonb);
create function public.add_club_book(
  p_id uuid, p_club uuid, p_title text, p_author text, p_cover_url text,
  p_epub_path text, p_chapters integer, p_copy_url text, p_map jsonb,
  p_shared boolean default false)
returns public.bookclub_books
language plpgsql security invoker set search_path to ''
as $$
declare b public.bookclub_books;
begin
  if p_map is null then raise exception 'text map missing'; end if;
  if p_copy_url is null and not p_shared and public.own_copies_on() then
    raise exception 'link missing';
  end if;
  insert into public.bookclub_books
    (id, bookclub_id, title, author, cover_url, epub_path, chapter_count, copy_url)
  values (p_id, p_club, p_title, p_author, p_cover_url, p_epub_path, p_chapters, p_copy_url)
  returning * into b;
  insert into public.book_text_maps (book_id, map) values (p_id, p_map);
  if p_shared then
    perform public.set_book_shared(p_id, true);
    select * into b from public.bookclub_books where id = p_id;
  end if;
  return b;
end $$;

-- As before, plus: is the file shared because of this book, and is the switch on?
create or replace function public.my_book_copy(p_book uuid)
returns json language sql stable security definer set search_path to ''
as $$
  select json_build_object(
    'access', case
      when b.epub_path is null then 'none'
      when public.can_read_book_file(b.epub_path, f.owner_id) then 'club'
      else 'own' end,
    'own_copies', public.own_copies_on() and not b.shared_file,
    'shared', public.own_copies_on() and b.shared_file,
    'can_check', exists (select 1 from public.book_text_maps t where t.book_id = b.id),
    'copy_url', b.copy_url)
  from public.bookclub_books b
  left join storage.objects f
    on f.bucket_id = 'bookclub-epubs' and f.name = b.epub_path
  where b.id = p_book and b.bookclub_id = any (public.my_club_ids());
$$;

revoke all on function public.set_book_shared(uuid, boolean) from public, anon;
revoke all on function public.add_club_book(uuid, uuid, text, text, text, text, integer, text, jsonb, boolean) from public, anon;
grant execute on function public.set_book_shared(uuid, boolean) to authenticated;
grant execute on function public.add_club_book(uuid, uuid, text, text, text, text, integer, text, jsonb, boolean) to authenticated;
