-- Reporting, blocking and a word check. Google Play and the App Store require
-- these in any app where people can post things others see.

-- ───────────────────────── reports ─────────────────────────

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  -- kept when an account goes, so a report never disappears with its subject
  reporter_id uuid references auth.users (id) on delete set null,
  kind text not null check (kind in ('comment', 'user', 'bookclub')),
  target_id uuid not null,
  target_user_id uuid references auth.users (id) on delete set null,
  reason text not null check (char_length(reason) between 1 and 60),
  details text check (char_length(details) <= 500),
  -- what it said at the time, in case it is edited or deleted later
  snapshot jsonb not null default '{}',
  status text not null default 'open' check (status in ('open', 'handled')),
  created_at timestamptz not null default now()
);
create index reports_open_idx on public.reports (created_at) where status = 'open';
create index reports_reporter_idx on public.reports (reporter_id, created_at);
create index reports_target_user_idx on public.reports (target_user_id);

-- No policies: only the dashboard and the functions below can touch it.
alter table public.reports enable row level security;
revoke all on public.reports from anon, authenticated;

-- ───────────────────────── blocks ─────────────────────────

create table public.user_blocks (
  blocker_id uuid not null references auth.users (id) on delete cascade,
  blocked_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);
create index user_blocks_blocked_idx on public.user_blocks (blocked_id);
alter table public.user_blocks enable row level security;
revoke all on public.user_blocks from anon, authenticated;

create function public.my_blocked_ids()
returns uuid[] language sql stable security definer set search_path = public as $$
  select coalesce(array_agg(blocked_id), '{}')
  from user_blocks where blocker_id = auth.uid();
$$;

create function public.my_blocked_people()
returns table (id uuid, username text, avatar_url text)
language sql stable security definer set search_path = public as $$
  select p.id, p.username::text, p.avatar_url::text
  from user_blocks b join profiles p on p.id = b.blocked_id
  where b.blocker_id = auth.uid()
  order by b.created_at desc;
$$;

create function public.report_content(
  p_kind text, p_id uuid, p_reason text, p_details text default null)
returns void language plpgsql security definer set search_path = public as $$
declare
  v_me uuid := auth.uid();
  v_target uuid;
  v_snapshot jsonb;
begin
  if v_me is null then raise exception 'not signed in'; end if;
  if (select count(*) from reports
      where reporter_id = v_me and created_at > now() - interval '1 day') >= 30 then
    raise exception 'too_many_reports';
  end if;

  if p_kind = 'comment' then
    if not public.can_access_comment(p_id) then raise exception 'not found'; end if;
    select c.user_id, jsonb_build_object('body', c.body, 'media_url', c.media_url,
             'username', p.username, 'book_id', c.book_id, 'thread_id', c.thread_id)
    into v_target, v_snapshot
    from comments c left join profiles p on p.id = c.user_id where c.id = p_id;
  elsif p_kind = 'user' then
    select p.id, jsonb_build_object('username', p.username, 'bio', p.bio,
             'avatar_url', p.avatar_url)
    into v_target, v_snapshot from profiles p where p.id = p_id;
  elsif p_kind = 'bookclub' then
    -- anyone with the link can see a club's card, so anyone can report it
    select b.owner_id, jsonb_build_object('name', b.name, 'bio', b.bio,
             'image_url', b.image_url, 'rules', b.rules)
    into v_target, v_snapshot from bookclubs b where b.id = p_id;
  else
    raise exception 'unknown kind';
  end if;
  if v_snapshot is null then raise exception 'not found'; end if;

  insert into reports (reporter_id, kind, target_id, target_user_id, reason, details, snapshot)
  values (v_me, p_kind, p_id, v_target, p_reason, nullif(btrim(p_details), ''), v_snapshot);
end $$;

create function public.block_user(p_user uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_me uuid := auth.uid();
begin
  if v_me is null then raise exception 'not signed in'; end if;
  insert into user_blocks (blocker_id, blocked_id) values (v_me, p_user)
  on conflict do nothing;
  delete from notifications where recipient_id = v_me and sender_id = p_user;
end $$;

create function public.unblock_user(p_user uuid)
returns void language sql security definer set search_path = public as $$
  delete from user_blocks where blocker_id = auth.uid() and blocked_id = p_user;
$$;

revoke execute on function public.my_blocked_ids(), public.my_blocked_people(),
  public.report_content(text, uuid, text, text), public.block_user(uuid),
  public.unblock_user(uuid) from public, anon;
grant execute on function public.my_blocked_ids(), public.my_blocked_people(),
  public.report_content(text, uuid, text, text), public.block_user(uuid),
  public.unblock_user(uuid) to authenticated;

-- What a blocked person wrote is never sent to the one who blocked them.
alter policy "members read comments" on public.comments using (
  exists (select 1 from public.comment_threads t
          where t.id = comments.thread_id
            and t.bookclub_id = any ((select public.my_club_ids())::uuid[]))
  and (user_id is null or user_id <> all ((select public.my_blocked_ids())::uuid[]))
);

-- ... and they can't reach them through notifications (comments, replies, invites).
create function public.skip_blocked_notification()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.sender_id is not null and exists (
       select 1 from user_blocks
       where blocker_id = new.recipient_id and blocked_id = new.sender_id) then
    return null;
  end if;
  return new;
end $$;
revoke execute on function public.skip_blocked_notification() from public, anon, authenticated;
create trigger notifications_skip_blocked before insert on public.notifications
  for each row execute function public.skip_blocked_notification();

-- Same as before, without comments from people the reader blocked.
create or replace function public.export_book_comments(p_book uuid)
returns jsonb language plpgsql security definer set search_path to 'public' as $$
declare club uuid; st text; result jsonb;
  v_blocked uuid[] := public.my_blocked_ids();
begin
  select bookclub_id, status into club, st from bookclub_books where id = p_book;
  if club is null or not public.is_bookclub_member(club) then
    raise exception 'not allowed';
  end if;
  if st <> 'completed' then raise exception 'book is not completed'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'id', t.id, 'start', t.start_char, 'end', t.end_char, 'quote', t.quote,
    'comments', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'id', c.id, 'parent_id', c.parent_id, 'author_id', c.user_id,
        'author', coalesce(pr.username, 'Former member'),
        'avatar_url', pr.avatar_url,
        'body', c.body, 'media_url', c.media_url, 'media_type', c.media_type,
        'created_at', c.created_at,
        'likes', (select count(*) from comment_likes l where l.comment_id = c.id),
        'liked_by_me', exists (select 1 from comment_likes l
                               where l.comment_id = c.id and l.user_id = auth.uid())
      ) order by c.created_at), '[]'::jsonb)
      from comments c left join profiles pr on pr.id = c.user_id
      where c.thread_id = t.id
        and (c.user_id is null or c.user_id <> all (v_blocked)))
  ) order by t.start_char), '[]'::jsonb)
  into result from comment_threads t where t.book_id = p_book;

  return result;
end $$;

-- Same as before, without clubs owned by someone the reader blocked.
create or replace function public.find_bookclubs(
  p_query text default '', p_filter text default 'for_you',
  p_interest text default null, p_limit integer default 30)
returns table(id uuid, name text, bio text, image_url text, member_count integer,
  is_private boolean, approval_required boolean, interests text[], language text,
  country text, reading_title text, is_member boolean, request_status text, shared integer)
language sql stable security definer set search_path to 'public' as $$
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
    and (c.mine or c.owner_id <> all ((select public.my_blocked_ids())::uuid[]))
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

-- ───────────────────────── word check ─────────────────────────

-- The words themselves are kept out of this public repository. They are added
-- in the dashboard: Table Editor > blocked_words, in lower case.
create table public.blocked_words (
  word text primary key check (word = lower(btrim(word)) and char_length(word) >= 2),
  -- also refuse usernames that contain it, where people leave no spaces
  inside_names boolean not null default false
);
alter table public.blocked_words enable row level security;
revoke all on public.blocked_words from anon, authenticated;

create function public.has_blocked_word(p_text text, p_is_name boolean default false)
returns boolean language sql stable security definer set search_path = public as $$
  with t as (
    select translate(lower(coalesce(p_text, '')), '013457@$', 'oieastas') as plain
  )
  select exists (
    select 1 from blocked_words w, t
    -- whole words only, so ordinary words that contain one are fine
    where t.plain ~ ('(^|[^[:alnum:]])'
        || regexp_replace(w.word, '([^[:alnum:][:space:]])', '\\\1', 'g')
        || '([^[:alnum:]]|$)')
      or (p_is_name and w.inside_names
          and position(w.word in regexp_replace(t.plain, '[^[:alpha:]]', '', 'g')) > 0)
  );
$$;
revoke execute on function public.has_blocked_word(text, boolean) from public, anon, authenticated;

create function public.check_words()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_new jsonb := to_jsonb(new);
  v_old jsonb := case when tg_op = 'UPDATE' then to_jsonb(old) end;
  v_col text;
begin
  -- the trigger lists the columns to look at; an unchanged one is left alone
  foreach v_col in array tg_argv loop
    if (v_old is null or v_new -> v_col is distinct from v_old -> v_col)
       and public.has_blocked_word(v_new ->> v_col, v_col = 'username') then
      raise exception 'blocked_words' using hint = v_col;
    end if;
  end loop;
  return new;
end $$;
revoke execute on function public.check_words() from public, anon, authenticated;

create trigger comments_check_words before insert or update on public.comments
  for each row execute function public.check_words('body');
create trigger profiles_check_words before insert or update on public.profiles
  for each row execute function public.check_words('username', 'bio');
create trigger bookclubs_check_words before insert or update on public.bookclubs
  for each row execute function public.check_words('name', 'bio', 'rules');
create trigger join_requests_check_words before insert or update on public.bookclub_join_requests
  for each row execute function public.check_words('message');
create trigger ratings_check_words before insert or update on public.book_ratings
  for each row execute function public.check_words('review_text');
create trigger questions_check_words before insert or update on public.yearend_questions
  for each row execute function public.check_words('title');

-- Sign-up asks these before it creates the account.
create or replace function public.is_username_available(p_username text)
returns boolean language sql stable security definer set search_path to 'public' as $$
  select not exists (
    select 1 from public.profiles
    where lower(btrim(username)) = lower(btrim(p_username))
  ) and not public.has_blocked_word(p_username, true);
$$;

create or replace function public.filter_available_usernames(p_candidates text[])
returns text[] language sql stable security definer set search_path to 'public' as $$
  select coalesce(array_agg(t.c order by t.ord), '{}')
  from unnest(p_candidates[1:20]) with ordinality as t(c, ord)
  where not exists (
    select 1 from public.profiles p
    where lower(btrim(p.username)) = lower(btrim(t.c))
  ) and not public.has_blocked_word(t.c, true);
$$;
