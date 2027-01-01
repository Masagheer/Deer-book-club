-- Everyone's place in the book, inside the reader.
--
-- Adds one on/off choice per member, "Show friends where I am" (on for
-- everyone, as progress is already visible on the bookclub's page), and two
-- functions: one that lists where the members are, one that saves the choice.
--
-- Drops nothing and changes no existing rows apart from giving them the new
-- column's value.

alter table public.bookclub_members
  add column show_place boolean not null default true;

-- Who is where in a club's book. For its members only, without people I
-- blocked, people who stopped reading it, or people who turned this off.
-- My own row always comes along, so the app knows my choice.
create or replace function public.club_places(p_book uuid)
returns table (
  user_id uuid, username text, avatar_url text,
  progress double precision, finished boolean, show_place boolean)
language sql stable security definer set search_path to ''
as $$
  select m.user_id, f.username, f.avatar_url,
         coalesce(p.progress, 0)::double precision,
         p.finished_at is not null, m.show_place
  from public.bookclub_books b
  join public.bookclub_members m
    on m.bookclub_id = b.bookclub_id and m.status = 'active'
  join public.profiles f on f.id = m.user_id
  left join public.bookclub_book_progress p
    on p.bookclub_book_id = b.id and p.user_id = m.user_id
  where b.id = p_book
    and b.bookclub_id = any ((select public.my_club_ids())::uuid[])
    and (m.user_id = (select auth.uid())
      or (m.show_place and p.dnf_at is null
        and not exists (
          select 1 from public.user_blocks x
          where x.blocker_id = (select auth.uid()) and x.blocked_id = m.user_id)));
$$;
revoke all on function public.club_places(uuid) from public, anon;
grant execute on function public.club_places(uuid) to authenticated, service_role;

-- Members can't edit their own membership row, so this changes only the choice.
create or replace function public.set_show_place(p_club uuid, p_on boolean)
returns void
language sql security definer set search_path to ''
as $$
  update public.bookclub_members set show_place = p_on
  where bookclub_id = p_club and user_id = (select auth.uid())
    and status = 'active';
$$;
revoke all on function public.set_show_place(uuid, boolean) from public, anon;
grant execute on function public.set_show_place(uuid, boolean)
  to authenticated, service_role;
