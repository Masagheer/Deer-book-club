-- Every member reads their own copy of the club's book.
--
--  * Whoever adds a book uploads their EPUB and a link to where others can get
--    the same book. Only they can download that file again.
--  * The other members add their own EPUB. It is checked on their phone and
--    stays there; it is never uploaded.
--  * To check it, and to put comments in the right place in every copy, the
--    server keeps landmarks of the club's text (hashes, not the text).
--  * One switch for the whole app turns this off: then the club's file is
--    shared with every member again. Only the people in app_admins can use it.
--  * Books that were added before this keep their shared file.
--
-- Runs after 20261230210000_privacy_gaps.sql, whose read rule it replaces.

-- ───────────────────── the switch ─────────────────────

-- Who runs the app. Filled by hand; nobody can read or change it from the app.
-- 20261230210000_app_usage.sql makes the same table and function.
create table if not exists public.app_admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table public.app_admins enable row level security;
revoke all on public.app_admins from anon, authenticated;

create table public.app_settings (
  id boolean primary key default true check (id), -- there is only one row
  own_copies boolean not null default true,
  updated_at timestamptz not null default now()
);
insert into public.app_settings default values;
alter table public.app_settings enable row level security;
revoke all on public.app_settings from anon, authenticated;

create or replace function public.is_app_admin()
returns boolean language sql stable security definer set search_path to ''
as $$
  select exists (select 1 from public.app_admins where user_id = (select auth.uid()));
$$;

create function public.own_copies_on()
returns boolean language sql stable security definer set search_path to ''
as $$
  select coalesce((select own_copies from public.app_settings), true);
$$;

-- What it is set to, and whether I may change it.
create function public.own_copies_setting()
returns json language sql stable security definer set search_path to ''
as $$
  select json_build_object('on', public.own_copies_on(),
                           'can_change', public.is_app_admin());
$$;

create function public.set_own_copies(p_on boolean)
returns void language plpgsql security definer set search_path to ''
as $$
begin
  if not public.is_app_admin() then raise exception 'not allowed'; end if;
  update public.app_settings set own_copies = p_on, updated_at = now() where id;
end $$;

-- ───────────────────── books ─────────────────────

alter table public.bookclub_books
  add column copy_url text
    check (copy_url ~* '^https?://[^[:space:]]+$' and length(copy_url) <= 500),
  add column shared_file boolean not null default false;

comment on column public.bookclub_books.copy_url is
  'Where members can get the same book';
comment on column public.bookclub_books.shared_file is
  'Added before own copies: its file stays shared with the club';

update public.bookclub_books set shared_file = true where epub_path is not null;

-- Only this file decides which books keep a shared file, never the app.
create function public.guard_shared_file()
returns trigger language plpgsql set search_path to ''
as $$
begin
  if auth.uid() is not null then
    new.shared_file := case when tg_op = 'UPDATE' then old.shared_file else false end;
  end if;
  return new;
end $$;
create trigger books_guard_shared_file
  before insert or update of shared_file on public.bookclub_books
  for each row execute function public.guard_shared_file();

-- Kept apart from bookclub_books: it is about 60 KB and rarely needed.
create table public.book_text_maps (
  book_id uuid primary key references public.bookclub_books(id) on delete cascade,
  map jsonb not null check (pg_column_size(map) < 1000000)
);
alter table public.book_text_maps enable row level security;
revoke all on public.book_text_maps from anon, authenticated;
grant select, insert on public.book_text_maps to authenticated;

create policy "members read text maps" on public.book_text_maps
  for select to authenticated
  using (exists (
    select 1 from public.bookclub_books b
    where b.id = book_text_maps.book_id
      and b.bookclub_id = any ((select public.my_club_ids())::uuid[])));
create policy "admins add text maps" on public.book_text_maps
  for insert to authenticated
  with check (exists (
    select 1 from public.bookclub_books b
    join public.bookclub_members m on m.bookclub_id = b.bookclub_id
    where b.id = book_text_maps.book_id
      and m.user_id = (select auth.uid()) and m.status = 'active'
      and m.role in ('owner', 'admin')));

-- Adds the club's next book with its landmarks, both or neither. Runs with the
-- caller's own rights, so the rules above and on bookclub_books decide.
create function public.add_club_book(
  p_id uuid, p_club uuid, p_title text, p_author text, p_cover_url text,
  p_epub_path text, p_chapters integer, p_copy_url text, p_map jsonb)
returns public.bookclub_books
language plpgsql security invoker set search_path to ''
as $$
declare b public.bookclub_books;
begin
  if p_map is null then raise exception 'text map missing'; end if;
  if p_copy_url is null and public.own_copies_on() then
    raise exception 'link missing';
  end if;
  insert into public.bookclub_books
    (id, bookclub_id, title, author, cover_url, epub_path, chapter_count, copy_url)
  values (p_id, p_club, p_title, p_author, p_cover_url, p_epub_path, p_chapters, p_copy_url)
  returning * into b;
  insert into public.book_text_maps (book_id, map) values (p_id, p_map);
  return b;
end $$;

-- ───────────────────── who may download the club's file ─────────────────────

create function public.can_read_book_file(p_path text, p_uploader text)
returns boolean language sql stable security definer set search_path to ''
as $$
  select exists (
    select 1 from public.bookclub_books b
    where b.epub_path = p_path
      and b.bookclub_id = any (public.my_club_ids())
      and (b.shared_file
           or not public.own_copies_on()
           or p_uploader = (select auth.uid())::text));
$$;
create index bookclub_books_epub_path_idx on public.bookclub_books (epub_path)
  where epub_path is not null;

drop policy if exists "authenticated can read epubs" on storage.objects;
drop policy if exists "members read bookclub epubs" on storage.objects;
create policy "readers of the club's own file" on storage.objects
  for select to authenticated
  using (bucket_id = 'bookclub-epubs'
         and public.can_read_book_file(name, owner_id));

-- What the app needs to know before opening a book:
--   access  club = the club's file, own = needs their own copy, none = no file
create function public.my_book_copy(p_book uuid)
returns json language sql stable security definer set search_path to ''
as $$
  select json_build_object(
    'access', case
      when b.epub_path is null then 'none'
      when public.can_read_book_file(b.epub_path, f.owner_id) then 'club'
      else 'own' end,
    'own_copies', public.own_copies_on() and not b.shared_file,
    'can_check', exists (select 1 from public.book_text_maps t where t.book_id = b.id),
    'copy_url', b.copy_url)
  from public.bookclub_books b
  left join storage.objects f
    on f.bucket_id = 'bookclub-epubs' and f.name = b.epub_path
  where b.id = p_book and b.bookclub_id = any (public.my_club_ids());
$$;

-- ───────────────────── when a finished book is cleaned up ─────────────────────

-- One change in a long function, made where it is. Stops if the text is not
-- what this was written for.
do $$
declare src text; changed text;
begin
  src := pg_get_functiondef('public.purge_book(uuid)'::regprocedure);
  changed := replace(src, 'set epub_path = null,', 'set epub_path = null, copy_url = null,');
  changed := replace(changed, 'delete from comment_threads where book_id = p_book;',
    'delete from comment_threads where book_id = p_book;
  delete from book_text_maps where book_id = p_book;');
  if changed not like '%copy_url = null%' or changed not like '%book_text_maps%' then
    raise exception 'purge_book has changed, update this file';
  end if;
  execute changed;
end $$;

-- ───────────────────── who may call what ─────────────────────

revoke all on function public.is_app_admin() from public, anon;
revoke all on function public.own_copies_on() from public, anon;
revoke all on function public.own_copies_setting() from public, anon;
revoke all on function public.set_own_copies(boolean) from public, anon;
revoke all on function public.guard_shared_file() from public, anon, authenticated;
revoke all on function public.add_club_book(uuid, uuid, text, text, text, text, integer, text, jsonb) from public, anon;
revoke all on function public.can_read_book_file(text, text) from public, anon;
revoke all on function public.my_book_copy(uuid) from public, anon;
grant execute on function public.is_app_admin() to authenticated;
grant execute on function public.own_copies_on() to authenticated;
grant execute on function public.own_copies_setting() to authenticated;
grant execute on function public.set_own_copies(boolean) to authenticated;
grant execute on function public.add_club_book(uuid, uuid, text, text, text, text, integer, text, jsonb) to authenticated;
grant execute on function public.can_read_book_file(text, text) to authenticated;
grant execute on function public.my_book_copy(uuid) to authenticated;

-- After applying: insert into public.app_admins values ('<the owner''s user id>');
