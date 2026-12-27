-- Bookclub onboarding: private/public clubs, open or approval-required
-- membership, discovery details, adding members directly by username.
--
-- Safe for the app version that is already on phones: it only adds columns and
-- functions, and existing clubs stay public + approval required, as they
-- behave today.

begin;

-- ───────────────────────── columns ─────────────────────────

-- bookclubs.is_private already exists (default false).
alter table public.bookclubs
  add column if not exists approval_required boolean not null default true,
  add column if not exists interests text[] not null default '{}',
  add column if not exists language text,
  add column if not exists country text; -- null = worldwide

alter table public.bookclubs
  drop constraint if exists bookclubs_interests_len,
  drop constraint if exists bookclubs_language_fmt,
  drop constraint if exists bookclubs_country_fmt;
alter table public.bookclubs
  add constraint bookclubs_interests_len check (cardinality(interests) <= 12),
  add constraint bookclubs_language_fmt check (language is null or language ~ '^[a-z]{2,3}$'),
  add constraint bookclubs_country_fmt check (country is null or country ~ '^[A-Z]{2}$');

create index if not exists bookclubs_interests_gin
  on public.bookclubs using gin (interests);
create index if not exists bookclub_members_user_idx
  on public.bookclub_members (user_id);

-- "Say hi to the owner" note sent with a join request.
alter table public.bookclub_join_requests
  add column if not exists message text;
alter table public.bookclub_join_requests
  drop constraint if exists bookclub_join_requests_message_len;
alter table public.bookclub_join_requests
  add constraint bookclub_join_requests_message_len
  check (message is null or char_length(message) <= 200);

-- Two new notification types.
alter table public.notifications drop constraint if exists notifications_type_check;
alter table public.notifications add constraint notifications_type_check check (type = any (array[
  'bookclub_join_request', 'bookclub_join_pending', 'bookclub_join_approved',
  'bookclub_join_denied', 'book_comment', 'book_reply', 'book_completed',
  'bookclub_invite', 'bookclub_book_added', 'profile_updated', 'app_update',
  'bookclub_removed', 'bookclub_member_removed', 'bookclub_member_left',
  'bookclub_left', 'bookclub_promoted', 'bookclub_demoted',
  'bookclub_added', 'bookclub_member_joined'
]));

-- ───────────────── private clubs are really private ─────────────────

-- Members still see their own clubs through "Members can view their bookclubs".
-- People with a share link go through get_bookclub_card().
drop policy if exists "Authenticated users can search bookclubs" on public.bookclubs;
create policy "Authenticated users can search bookclubs"
  on public.bookclubs for select to authenticated
  using (not is_private);

-- A club's books follow the club: visible when the club is visible.
drop policy if exists "Authenticated users can view bookclub books" on public.bookclub_books;
create policy "Authenticated users can view bookclub books"
  on public.bookclub_books for select to authenticated
  using (exists (select 1 from public.bookclubs b where b.id = bookclub_books.bookclub_id));

-- Profiles don't reveal private clubs to people outside them.
create or replace function public.get_public_profile_bookclubs(p_user_id uuid)
returns table(id uuid, name text, image_url text)
language sql security definer set search_path to 'public'
as $$
  select b.id, b.name::text, b.image_url::text
  from public.bookclub_members m
  join public.bookclubs b on b.id = m.bookclub_id
  where m.user_id = p_user_id
    and m.status = 'active'
    and auth.uid() is not null
    and (not b.is_private or public.is_bookclub_member(b.id));
$$;

create or replace function public.get_profile_reading_books(p_user_id uuid)
returns table(book_id uuid, title text, author text, cover_url text,
              progress double precision, bookclub_id uuid, bookclub_name text)
language sql stable security definer set search_path to 'public'
as $$
  select b.id, b.title, b.author, b.cover_url,
         coalesce(p.progress, 0)::double precision, c.id, c.name
  from public.bookclub_book_progress p
  join public.bookclub_books b on b.id = p.bookclub_book_id
  join public.bookclubs c on c.id = b.bookclub_id
  where p.user_id = p_user_id
    and b.status = 'reading'
    and p.finished_at is null
    and p.dnf_at is null
    and (not c.is_private or public.is_bookclub_member(c.id))
  order by p.updated_at desc;
$$;

-- ───────────────────────── club card ─────────────────────────

-- The return type grows, so these have to be dropped first.
drop function if exists public.get_bookclub_card(uuid);
create function public.get_bookclub_card(p_id uuid)
returns table(id uuid, name text, bio text, image_url text, owner_id uuid,
              owner_username text, owner_avatar_url text,
              created_at timestamptz, member_count integer,
              completed_count integer, is_member boolean, request_status text,
              is_private boolean, approval_required boolean, interests text[],
              language text, country text)
language sql stable security definer set search_path to 'public'
as $$
  select
    b.id, b.name::text, b.bio::text, b.image_url::text,
    b.owner_id, p.username::text, p.avatar_url::text, b.created_at,
    (select count(*)::int from bookclub_members m
      where m.bookclub_id = b.id and m.status = 'active'),
    (select count(*)::int from bookclub_books k
      where k.bookclub_id = b.id and k.status <> 'reading'),
    public.is_bookclub_member(b.id),
    (select r.status::text from bookclub_join_requests r
      where r.bookclub_id = b.id and r.requester_id = (select auth.uid())
      limit 1),
    b.is_private, b.approval_required, b.interests, b.language, b.country
  from bookclubs b
  left join profiles p on p.id = b.owner_id
  where b.id = p_id and auth.uid() is not null;
$$;

drop function if exists public.get_pending_join_requests(uuid);
create function public.get_pending_join_requests(p_bookclub_id uuid)
returns table(request_id uuid, requester_id uuid, username text, avatar_url text,
              created_at timestamptz, bookclub_name text, message text)
language sql stable security definer set search_path to 'public'
as $$
  select r.id, r.requester_id, p.username::text, p.avatar_url::text,
         r.created_at, b.name::text, r.message
  from public.bookclub_join_requests r
  join public.bookclubs b on b.id = r.bookclub_id
  left join public.profiles p on p.id = r.requester_id
  where r.bookclub_id = p_bookclub_id and r.status = 'pending'
    and public.is_bookclub_admin(r.bookclub_id)
  order by r.created_at desc;
$$;

drop function if exists public.get_my_pending_join_requests();
create function public.get_my_pending_join_requests()
returns table(request_id uuid, bookclub_id uuid, requester_id uuid, username text,
              avatar_url text, created_at timestamptz, bookclub_name text, message text)
language sql stable security definer set search_path to 'public'
as $$
  select r.id, r.bookclub_id, r.requester_id, p.username::text, p.avatar_url::text,
         r.created_at, b.name::text, r.message
  from public.bookclub_join_requests r
  join public.bookclubs b on b.id = r.bookclub_id
  left join public.profiles p on p.id = r.requester_id
  where r.status = 'pending' and public.is_bookclub_admin(r.bookclub_id)
  order by r.created_at desc;
$$;

-- ───────────────────────── join ─────────────────────────

-- Joins right away when the club is open (or its link is), otherwise sends a
-- request. Returns 'joined' | 'pending' | 'already_member' | 'not_found'.
create or replace function public.join_bookclub(p_bookclub_id uuid, p_message text default null)
returns text
language plpgsql security definer set search_path to 'public'
as $$
declare
  v_me uuid := auth.uid();
  v_club record;
  v_name text;
begin
  if v_me is null then raise exception 'not signed in'; end if;

  select b.name, b.approval_required into v_club
  from bookclubs b where b.id = p_bookclub_id;
  if not found then return 'not_found'; end if;

  if public.is_bookclub_member(p_bookclub_id) then return 'already_member'; end if;

  if v_club.approval_required then
    perform public.request_to_join(p_bookclub_id);
    update bookclub_join_requests
    set message = nullif(left(btrim(coalesce(p_message, '')), 200), '')
    where bookclub_id = p_bookclub_id and requester_id = v_me
      and nullif(btrim(coalesce(p_message, '')), '') is not null;
    return 'pending';
  end if;

  insert into bookclub_members (bookclub_id, user_id, role, status)
  values (p_bookclub_id, v_me, 'member', 'active')
  on conflict (bookclub_id, user_id)
    do update set status = 'active', role = 'member', joined_at = now();

  -- a request or invitation that was still waiting is settled now
  delete from bookclub_join_requests
  where bookclub_id = p_bookclub_id and requester_id = v_me;
  update notifications n set is_read = true
  from bookclub_invitations i
  where n.invite_id = i.id and i.bookclub_id = p_bookclub_id
    and i.invitee_id = v_me and i.status = 'pending';
  update bookclub_invitations set status = 'accepted', responded_at = now()
  where bookclub_id = p_bookclub_id and invitee_id = v_me and status = 'pending';

  select username into v_name from profiles where id = v_me;
  insert into notifications (recipient_id, sender_id, bookclub_id, type, title, body)
  select m.user_id, v_me, p_bookclub_id, 'bookclub_member_joined', 'New member',
         coalesce(v_name, 'Someone') || ' joined "' || v_club.name || '".'
  from bookclub_members m
  where m.bookclub_id = p_bookclub_id and m.status = 'active'
    and m.role in ('owner', 'admin') and m.user_id <> v_me;

  return 'joined';
end $$;

-- ───────────────────────── add members ─────────────────────────

-- Owners and admins add someone directly; the person is told and can leave.
-- Someone who was in this club before and isn't any more is asked first
-- (a normal invitation), so nobody can be put back again and again.
-- Returns 'added' | 'invited' | 'already_member' | 'already_invited' |
--         'self' | 'not_found'.
create or replace function public.add_bookclub_member(p_bookclub_id uuid, p_user_id uuid)
returns text
language plpgsql security definer set search_path to 'public'
as $$
declare
  v_me uuid := auth.uid();
  v_target text;
  v_my_name text;
  v_club text;
begin
  if v_me is null then raise exception 'not signed in'; end if;
  if not public.is_bookclub_admin(p_bookclub_id) then
    raise exception 'only owners and admins can add members';
  end if;
  if p_user_id = v_me then return 'self'; end if;

  select username into v_target from profiles where id = p_user_id;
  if not found then return 'not_found'; end if;

  if exists (select 1 from bookclub_members
             where bookclub_id = p_bookclub_id and user_id = p_user_id
               and status = 'active') then
    return 'already_member';
  end if;

  if exists (select 1 from bookclub_invitations
             where bookclub_id = p_bookclub_id and invitee_id = p_user_id
               and status in ('accepted', 'declined')) then
    return public.invite_to_bookclub_by_username(p_bookclub_id, v_target);
  end if;

  insert into bookclub_members (bookclub_id, user_id, role, status)
  values (p_bookclub_id, p_user_id, 'member', 'active')
  on conflict (bookclub_id, user_id)
    do update set status = 'active', role = 'member', joined_at = now();

  delete from bookclub_join_requests
  where bookclub_id = p_bookclub_id and requester_id = p_user_id;

  -- settle a waiting invitation, or remember that this person was added
  delete from notifications n using bookclub_invitations i
  where n.invite_id = i.id and i.bookclub_id = p_bookclub_id
    and i.invitee_id = p_user_id and i.status = 'pending';
  update bookclub_invitations set status = 'accepted', responded_at = now()
  where bookclub_id = p_bookclub_id and invitee_id = p_user_id and status = 'pending';
  if not found then
    insert into bookclub_invitations (bookclub_id, inviter_id, invitee_id, status, responded_at)
    values (p_bookclub_id, v_me, p_user_id, 'accepted', now());
  end if;

  select username into v_my_name from profiles where id = v_me;
  select name into v_club from bookclubs where id = p_bookclub_id;
  insert into notifications (recipient_id, sender_id, bookclub_id, type, title, body)
  values (p_user_id, v_me, p_bookclub_id, 'bookclub_added', 'You''re in a new bookclub',
          coalesce(v_my_name, 'Someone') || ' added you to "' || coalesce(v_club, 'a bookclub') ||
          '". You can stay, or leave any time.');

  return 'added';
end $$;

-- Realtime username search. An empty query suggests readers who picked the
-- same interests as a public club.
create or replace function public.search_readers(p_bookclub_id uuid, p_query text default '')
returns table(id uuid, username text, avatar_url text, state text, shared integer)
language plpgsql stable security definer set search_path to 'public'
as $$
declare
  v_q text := btrim(ltrim(btrim(coalesce(p_query, '')), '@'));
  v_like text;
  v_club bookclubs%rowtype;
begin
  if not public.is_bookclub_admin(p_bookclub_id) then
    raise exception 'only owners and admins can add members';
  end if;
  select * into v_club from bookclubs b where b.id = p_bookclub_id;
  v_like := replace(replace(replace(v_q, '\', '\\'), '%', '\%'), '_', '\_');

  return query
  select p.id, p.username::text, p.avatar_url::text,
    case
      when exists (select 1 from bookclub_members m
                   where m.bookclub_id = p_bookclub_id and m.user_id = p.id
                     and m.status = 'active') then 'member'
      when exists (select 1 from bookclub_invitations i
                   where i.bookclub_id = p_bookclub_id and i.invitee_id = p.id
                     and i.status = 'pending') then 'invited'
      else 'none'
    end,
    s.n
  from profiles p
  cross join lateral (
    select count(*)::int as n
    from unnest(p.interests) x where x = any (v_club.interests)
  ) s
  where p.id <> auth.uid()
    and case
      when v_q <> '' then p.username ilike '%' || v_like || '%'
      else not v_club.is_private and p.interests && v_club.interests
        and not exists (select 1 from bookclub_members m
                        where m.bookclub_id = p_bookclub_id and m.user_id = p.id)
    end
  order by
    case when v_q <> '' and p.username ilike v_like || '%' then 0 else 1 end,
    case when v_q = '' then -s.n else 0 end,
    p.username
  limit 20;
end $$;

-- ───────────────────────── find clubs ─────────────────────────

-- Search by name, or recommendations. Private clubs only show up for their
-- own members, and only when searching.
--   p_filter: 'for_you' | 'reading' (has a current book) | 'open' (join right away)
create or replace function public.find_bookclubs(
  p_query text default '', p_filter text default 'for_you',
  p_interest text default null, p_limit integer default 30)
returns table(id uuid, name text, bio text, image_url text, member_count integer,
              is_private boolean, approval_required boolean, interests text[],
              language text, country text, reading_title text,
              is_member boolean, request_status text, shared integer)
language sql stable security definer set search_path to 'public'
as $$
  with me as (
    select auth.uid() as uid,
           coalesce((select p.interests from profiles p where p.id = auth.uid()), '{}') as likes,
           btrim(coalesce(p_query, '')) as q
  ), clubs as (
    select b.*, me.q, me.uid,
      (select count(*)::int from bookclub_members m
        where m.bookclub_id = b.id and m.status = 'active') as members,
      (select k.title from bookclub_books k
        where k.bookclub_id = b.id and k.status = 'reading'
        order by k.created_at desc limit 1) as reading,
      exists (select 1 from bookclub_members m
        where m.bookclub_id = b.id and m.user_id = me.uid and m.status = 'active') as mine,
      (select count(*)::int from unnest(b.interests) x where x = any (me.likes)) as common
    from bookclubs b cross join me
    where me.uid is not null
  )
  select c.id, c.name::text, c.bio::text, c.image_url::text, c.members,
         c.is_private, c.approval_required, c.interests, c.language, c.country,
         c.reading::text, c.mine,
         (select r.status::text from bookclub_join_requests r
           where r.bookclub_id = c.id and r.requester_id = c.uid limit 1),
         c.common
  from clubs c
  where (not c.is_private or (c.mine and c.q <> ''))
    and case
      when c.q <> '' then c.name ilike
        '%' || replace(replace(replace(c.q, '\', '\\'), '%', '\%'), '_', '\_') || '%'
      else not c.mine
        and (p_filter <> 'reading' or c.reading is not null)
        and (p_filter <> 'open' or not c.approval_required)
        and (p_interest is null or p_interest = any (c.interests))
    end
  order by c.common desc, (c.reading is not null) desc, c.members desc, c.created_at desc
  limit least(greatest(coalesce(p_limit, 30), 1), 50);
$$;

-- Signed-in users only.
do $$
declare f text;
begin
  foreach f in array array[
    'get_bookclub_card(uuid)', 'get_pending_join_requests(uuid)',
    'get_my_pending_join_requests()', 'join_bookclub(uuid, text)',
    'add_bookclub_member(uuid, uuid)', 'search_readers(uuid, text)',
    'find_bookclubs(text, text, text, integer)'
  ] loop
    execute format('revoke execute on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated, service_role', f);
  end loop;
end $$;

commit;
