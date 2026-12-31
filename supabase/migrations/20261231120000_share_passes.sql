-- A few accounts, picked by whoever runs the app, may share any document with
-- the bookclubs they run. Members read it right away, without a copy of their
-- own.
--
--  * A pass is turned on and off per account, with an end date or without.
--  * It works where the account may add books: as the owner or an admin.
--  * When a pass ends, nothing new can be shared with it. What was shared
--    stays with the club until the book is finished, like every shared file.
--  * Everyone else still shares free books only, after confirming it.
--
-- Runs after 20261230230000_share_free_books.sql. Drops nothing.

create table public.share_passes (
  user_id uuid primary key references auth.users(id) on delete cascade,
  ends_at timestamptz, -- null = until it is turned off
  given_by uuid references auth.users(id) on delete set null,
  given_at timestamptz not null default now()
);
alter table public.share_passes enable row level security;
revoke all on public.share_passes from anon, authenticated;

alter table public.bookclub_books
  add column shared_with_pass boolean not null default false;
comment on column public.bookclub_books.shared_with_pass is
  'shared_by used their pass, so nobody confirmed that the book is free to share';

-- As before, plus shared_with_pass.
create or replace function public.guard_shared_file()
returns trigger language plpgsql set search_path to ''
as $$
begin
  if current_user in ('authenticated', 'anon') then
    if tg_op = 'UPDATE' then
      new.shared_file := old.shared_file;
      new.shared_by := old.shared_by;
      new.shared_at := old.shared_at;
      new.shared_with_pass := old.shared_with_pass;
    else
      new.shared_file := false;
      new.shared_by := null;
      new.shared_at := null;
      new.shared_with_pass := false;
    end if;
  end if;
  return new;
end $$;
create trigger books_guard_shared_with_pass
  before update of shared_with_pass on public.bookclub_books
  for each row execute function public.guard_shared_file();

-- As before, plus: this way there is no pass involved.
create or replace function public.set_book_shared(p_book uuid, p_on boolean)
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
      shared_at = case when p_on then now() end,
      shared_with_pass = false
  where id = p_book;
end $$;

-- ───────────────────── using a pass ─────────────────────

create function public.my_share_pass()
returns json language sql stable security definer set search_path to ''
as $$
  select json_build_object('on', p.user_id is not null, 'ends_at', p.ends_at)
  from (select 1) one
  left join public.share_passes p
    on p.user_id = (select auth.uid()) and (p.ends_at is null or p.ends_at > now());
$$;

create function public.share_with_pass(p_book uuid)
returns void language plpgsql security definer set search_path to ''
as $$
begin
  if not (public.my_share_pass() ->> 'on')::boolean then
    raise exception 'no share pass';
  end if;
  perform public.set_book_shared(p_book, true); -- checks who runs the club
  update public.bookclub_books set shared_with_pass = true where id = p_book;
end $$;

-- add_club_book for someone with a pass: the book and its file, or neither.
create function public.add_club_document(
  p_id uuid, p_club uuid, p_title text, p_author text, p_cover_url text,
  p_epub_path text, p_chapters integer, p_map jsonb)
returns public.bookclub_books
language plpgsql security invoker set search_path to ''
as $$
declare b public.bookclub_books;
begin
  perform public.add_club_book(p_id, p_club, p_title, p_author, p_cover_url,
                               p_epub_path, p_chapters, null, p_map, true);
  perform public.share_with_pass(p_id);
  select * into b from public.bookclub_books where id = p_id;
  return b;
end $$;

-- ───────────────────── giving passes ─────────────────────

-- Without a search: everyone who has a pass, also one that ended.
-- runs = in how many bookclubs they can add books.
create function public.share_pass_people(p_query text default '')
returns table (id uuid, username text, avatar_url text,
               has_pass boolean, ends_at timestamptz, runs integer)
language plpgsql stable security definer set search_path to ''
as $$
declare
  v_q text := btrim(ltrim(btrim(coalesce(p_query, '')), '@'));
  v_like text := replace(replace(replace(v_q, '\', '\\'), '%', '\%'), '_', '\_');
begin
  if not public.is_app_admin() then raise exception 'not allowed'; end if;
  return query
  select p.id, p.username::text, p.avatar_url::text, s.user_id is not null, s.ends_at,
    (select count(*)::int from public.bookclub_members m
     where m.user_id = p.id and m.status = 'active' and m.role in ('owner', 'admin'))
  from public.profiles p
  left join public.share_passes s on s.user_id = p.id
  where case when v_q = '' then s.user_id is not null
             else p.username ilike '%' || v_like || '%' end
  order by case when v_q <> '' and p.username ilike v_like || '%' then 0 else 1 end,
           p.username
  limit case when v_q = '' then 200 else 20 end;
end $$;

-- p_ends_at null = until it is turned off.
create function public.set_share_pass(
  p_user uuid, p_on boolean, p_ends_at timestamptz default null)
returns void language plpgsql security definer set search_path to ''
as $$
begin
  if not public.is_app_admin() then raise exception 'not allowed'; end if;
  if not p_on then
    delete from public.share_passes where user_id = p_user;
    return;
  end if;
  if p_ends_at <= now() then raise exception 'end date has passed'; end if;
  insert into public.share_passes (user_id, ends_at, given_by)
  values (p_user, p_ends_at, auth.uid())
  on conflict (user_id) do update
    set ends_at = excluded.ends_at, given_by = excluded.given_by, given_at = now();
end $$;

revoke all on function public.my_share_pass() from public, anon;
revoke all on function public.share_with_pass(uuid) from public, anon;
revoke all on function public.add_club_document(uuid, uuid, text, text, text, text, integer, jsonb) from public, anon;
revoke all on function public.share_pass_people(text) from public, anon;
revoke all on function public.set_share_pass(uuid, boolean, timestamptz) from public, anon;
grant execute on function public.my_share_pass() to authenticated;
grant execute on function public.share_with_pass(uuid) to authenticated;
grant execute on function public.add_club_document(uuid, uuid, text, text, text, text, integer, jsonb) to authenticated;
grant execute on function public.share_pass_people(text) to authenticated;
grant execute on function public.set_share_pass(uuid, boolean, timestamptz) to authenticated;
