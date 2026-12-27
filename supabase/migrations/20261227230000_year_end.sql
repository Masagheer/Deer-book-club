-- Year-end voting and recap for bookclubs.
--
-- How it runs, per club:
--   December starts  -> a round is made with default questions and times
--   opens_at         -> everyone is told, and members vote (one ballot each)
--   closes_at        -> the year's numbers and votes are saved as one recap
--   premiere_at      -> everyone is told, and the slideshow can be watched
-- Nothing here can be read or written directly: the app goes through the
-- functions, so votes stay secret and the recap stays hidden until premiere.
--
-- Safe for the app version that is already on phones: it only adds things.

begin;

-- ───────────────────── what the recap needs ─────────────────────

-- null = nobody looked it up yet, '{}' = looked up, nothing found
alter table public.bookclub_books add column if not exists genres text[];
alter table public.bookclub_books drop constraint if exists bookclub_books_genres_len;
alter table public.bookclub_books
  add constraint bookclub_books_genres_len check (genres is null or cardinality(genres) <= 5);

-- Time spent reading. bookclub_id and book_id are null for personal books,
-- which count toward the reader's day and never toward a club.
create table if not exists public.reading_sessions (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  bookclub_id uuid references public.bookclubs(id) on delete cascade,
  book_id uuid references public.bookclub_books(id) on delete cascade,
  day date not null,
  ended_at timestamptz not null,
  seconds integer not null check (seconds between 1 and 14400),
  from_progress double precision,
  to_progress double precision
);
create index if not exists reading_sessions_user_day_idx on public.reading_sessions (user_id, day);
create index if not exists reading_sessions_club_idx on public.reading_sessions (bookclub_id, ended_at);
create index if not exists reading_sessions_book_idx on public.reading_sessions (book_id);

-- Comments are deleted some time after a book ends. This keeps the numbers.
create table if not exists public.book_discussion_snapshots (
  book_id uuid primary key references public.bookclub_books(id) on delete cascade,
  stats jsonb not null
);

-- ───────────────────── rounds, questions, votes ─────────────────────

create table if not exists public.yearend_rounds (
  bookclub_id uuid not null references public.bookclubs(id) on delete cascade,
  year integer not null,
  starts_at timestamptz not null, -- books finished from here to closes_at count
  opens_at timestamptz not null,
  closes_at timestamptz not null,
  premiere_at timestamptz not null,
  open_notified boolean not null default false,
  premiere_notified boolean not null default false,
  recap jsonb,
  primary key (bookclub_id, year),
  check (opens_at < closes_at and closes_at <= premiere_at)
);

create table if not exists public.yearend_questions (
  id uuid primary key default gen_random_uuid(),
  bookclub_id uuid not null,
  year integer not null,
  key text, -- null = written by the club
  title text not null check (char_length(btrim(title)) between 1 and 80),
  quote text,
  position integer not null,
  enabled boolean not null default true,
  foreign key (bookclub_id, year)
    references public.yearend_rounds(bookclub_id, year) on delete cascade,
  unique (bookclub_id, year, key)
);

create table if not exists public.yearend_ballots (
  bookclub_id uuid not null,
  year integer not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  submitted_at timestamptz not null default now(),
  primary key (bookclub_id, year, user_id),
  foreign key (bookclub_id, year)
    references public.yearend_rounds(bookclub_id, year) on delete cascade
);
create index if not exists yearend_ballots_user_idx on public.yearend_ballots (user_id);

create table if not exists public.yearend_votes (
  question_id uuid not null references public.yearend_questions(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  book_id uuid not null references public.bookclub_books(id) on delete cascade,
  primary key (question_id, user_id)
);
create index if not exists yearend_votes_user_idx on public.yearend_votes (user_id);
create index if not exists yearend_votes_book_idx on public.yearend_votes (book_id);

do $$
declare t text;
begin
  foreach t in array array['reading_sessions', 'book_discussion_snapshots',
    'yearend_rounds', 'yearend_questions', 'yearend_ballots', 'yearend_votes']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
  end loop;
end $$;

-- Two new notification types.
alter table public.notifications drop constraint if exists notifications_type_check;
alter table public.notifications add constraint notifications_type_check check (type = any (array[
  'bookclub_join_request', 'bookclub_join_pending', 'bookclub_join_approved',
  'bookclub_join_denied', 'book_comment', 'book_reply', 'book_completed',
  'bookclub_invite', 'bookclub_book_added', 'profile_updated', 'app_update',
  'bookclub_removed', 'bookclub_member_removed', 'bookclub_member_left',
  'bookclub_left', 'bookclub_promoted', 'bookclub_demoted',
  'bookclub_added', 'bookclub_member_joined',
  'yearend_voting_open', 'yearend_premiere'
]));

-- ───────────────────── reading time ─────────────────────

-- The phone keeps sessions until this succeeds, so the same one can arrive
-- twice (same id, ignored) or days late (offline).
create or replace function public.log_reading_sessions(p_sessions jsonb, p_offset integer default 0)
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare
  me uuid := auth.uid();
  s record;
  club uuid;
  ended timestamptz;
begin
  if me is null then raise exception 'not signed in'; end if;
  if jsonb_typeof(p_sessions) <> 'array' or jsonb_array_length(p_sessions) > 200 then
    raise exception 'bad sessions';
  end if;

  for s in select * from jsonb_to_recordset(p_sessions) as x(
    id uuid, book_id uuid, ended_at timestamptz, seconds integer,
    from_progress double precision, to_progress double precision)
  loop
    ended := least(s.ended_at, now());
    continue when s.id is null or ended is null or coalesce(s.seconds, 0) < 1
      or ended < now() - interval '30 days';

    club := null;
    if s.book_id is not null then
      select b.bookclub_id into club from bookclub_books b
      where b.id = s.book_id and public.is_bookclub_member(b.bookclub_id);
      continue when club is null; -- left the club, or the book is gone
    end if;

    insert into reading_sessions
      (id, user_id, bookclub_id, book_id, day, ended_at, seconds, from_progress, to_progress)
    values
      (s.id, me, club, s.book_id,
       ((ended at time zone 'utc')
         + make_interval(mins => greatest(-840, least(840, coalesce(p_offset, 0)))))::date,
       ended, least(s.seconds, 14400),
       greatest(0, least(1, s.from_progress)), greatest(0, least(1, s.to_progress)))
    on conflict (id) do nothing;
  end loop;
end $$;

create or replace function public.my_reading_seconds_today(p_offset integer default 0)
returns integer
language sql stable security definer set search_path to 'public'
as $$
  select coalesce(sum(seconds), 0)::int from reading_sessions
  where user_id = auth.uid()
    and day = ((now() at time zone 'utc')
      + make_interval(mins => greatest(-840, least(840, coalesce(p_offset, 0)))))::date;
$$;

-- Page counts and genres come from Open Library, looked up by the app. This
-- only ever fills in what is missing.
create or replace function public.fill_book_details(p_book uuid, p_pages integer, p_genres text[])
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare club uuid;
begin
  select bookclub_id into club from bookclub_books where id = p_book;
  if club is null or not public.is_bookclub_member(club) then
    raise exception 'not allowed';
  end if;
  update bookclub_books set
    page_count = coalesce(page_count, case when p_pages between 1 and 10000 then p_pages end),
    genres = coalesce(genres,
      (select coalesce(array_agg(left(g, 30)), '{}') from unnest(p_genres[1:5]) g))
  where id = p_book;
end $$;

-- ───────────────────── comment numbers ─────────────────────

create or replace function public.book_discussion(p_book uuid)
returns jsonb
language sql stable security definer set search_path to 'public'
as $$
  select coalesce(
    (select stats from book_discussion_snapshots where book_id = p_book),
    (with c as (
       select c.id, c.user_id, c.thread_id, c.body, c.created_at,
              (select count(*) from comment_likes l where l.comment_id = c.id) as likes
       from comments c where c.book_id = p_book)
     select jsonb_build_object(
       'comments', (select count(*) from c),
       'likes', (select coalesce(sum(likes), 0) from c),
       'members', (select coalesce(jsonb_object_agg(user_id, n), '{}') from
                    (select user_id, count(*) n from c where user_id is not null group by 1) m),
       'top', (select coalesce(jsonb_agg(jsonb_build_object(
                  'user', user_id, 'body', left(body, 300), 'likes', likes) order by created_at), '[]')
               from c where likes > 0 and btrim(body) <> ''
                 and likes = (select max(likes) from c where btrim(body) <> '')),
       'thread', (select jsonb_build_object('quote', left(t.quote, 300), 'replies', x.n)
                  from (select thread_id, count(*) n from c group by 1
                        order by 2 desc, 1 limit 1) x
                  join comment_threads t on t.id = x.thread_id))));
$$;

-- As before, plus: keep the discussion numbers before the comments go.
create or replace function public.purge_book(p_book uuid)
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare b record;
begin
  select * into b from bookclub_books
  where id = p_book and status = 'completed'
    and cleaned_at is null and cleanup_after is not null for update;
  if not found then return; end if;

  insert into book_discussion_snapshots (book_id, stats)
  values (p_book, public.book_discussion(p_book)) on conflict do nothing;

  if b.epub_path is not null then
    insert into storage_cleanup_queue (bucket, path) values ('bookclub-epubs', b.epub_path);
  end if;

  -- cascades to comments and likes; comment pictures are queued by their trigger
  delete from comment_threads where book_id = p_book;
  delete from notifications
   where book_id = p_book and type in ('book_comment', 'book_reply');

  update bookclub_books
  set epub_path = null, description = null, required_type = null,
      required_start = null, required_end = null, audiobook_url = null,
      admin_note = null, chapter_count = null, cleaned_at = now()
  where id = p_book;
end $$;

-- ───────────────────── rounds ─────────────────────

-- The club's own clock is its owner's.
create or replace function public.yearend_offset(p_club uuid)
returns interval
language sql stable security definer set search_path to 'public'
as $$
  select make_interval(mins => coalesce(
    (select p.tz_offset_minutes from bookclubs c join profiles p on p.id = c.owner_id
     where c.id = p_club), 0));
$$;

-- December is that year's season; January still replays it. Otherwise null.
create or replace function public.yearend_season(p_club uuid)
returns integer
language sql stable security definer set search_path to 'public'
as $$
  select case extract(month from t)
    when 12 then extract(year from t)::int
    when 1 then extract(year from t)::int - 1
  end
  from (select (now() at time zone 'utc') + public.yearend_offset(p_club) as t) x;
$$;

create or replace function public.yearend_books(p_club uuid, p_from timestamptz, p_to timestamptz)
returns setof public.bookclub_books
language sql stable security definer set search_path to 'public'
as $$
  select * from bookclub_books
  where bookclub_id = p_club and status = 'completed'
    and completed_at >= p_from and completed_at < p_to;
$$;

-- Default times: open from 1 December, close on the 30th at 8 PM, premiere on
-- the 31st at 7 PM. A round that starts late still gets a full day of voting.
create or replace function public.yearend_ensure(p_club uuid, p_year integer)
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare
  off interval := public.yearend_offset(p_club);
  closes timestamptz;
begin
  if exists (select 1 from yearend_rounds where bookclub_id = p_club and year = p_year) then
    return;
  end if;
  closes := greatest((make_timestamp(p_year, 12, 30, 20, 0, 0) - off) at time zone 'utc',
                     now() + interval '1 day');

  insert into yearend_rounds (bookclub_id, year, starts_at, opens_at, closes_at, premiere_at)
  values (p_club, p_year,
    coalesce((select closes_at from yearend_rounds
              where bookclub_id = p_club and year = p_year - 1),
             (make_timestamp(p_year, 1, 1, 0, 0, 0) - off) at time zone 'utc'),
    (make_timestamp(p_year, 12, 1, 0, 0, 0) - off) at time zone 'utc',
    closes,
    greatest((make_timestamp(p_year, 12, 31, 19, 0, 0) - off) at time zone 'utc',
             closes + interval '1 hour'))
  on conflict do nothing;
  if not found then return; end if; -- someone else just made it

  insert into yearend_questions (bookclub_id, year, key, title, quote, position, enabled)
  select p_club, p_year, q.key, q.title, q.quote, q.n, q.n <= 8
  from (values
    (1, 'best_book', 'Best book we read', 'No notes. Just vibes.'),
    (2, 'surprise', 'Biggest surprise', 'We expected nothing. We got everything.'),
    (3, 'disappointment', 'Biggest disappointment', 'You had so much potential.'),
    (4, 'couple', 'Favorite couple', 'They just GET each other.'),
    (5, 'protagonist', 'Favorite protagonist', 'Main character energy.'),
    (6, 'villain', 'Best villain', 'Terrible person. Incredible character.'),
    (7, 'plot_twist', 'Best plot twist', 'EXCUSE ME???'),
    (8, 'cover', 'Best cover', 'Frame it.'),
    (9, 'overhyped', 'Most overhyped', 'And you call this a masterpiece?'),
    (10, 'underrated', 'Most underrated', 'Why is nobody talking about this?'),
    (11, 'take_me_back', 'Take me back', 'We would give anything to read it for the first time again.'),
    (12, 'stayed', 'Stayed with us', 'We finished it. We did not move on.'),
    (13, 'hated_character', 'Most hated character', 'We need to discuss your behavior.'),
    (14, 'development', 'Best character development', 'Look how far they''ve come.'),
    (15, 'worst_cover', 'Worst cover', 'We need to talk to the publisher.')
  ) as q(n, key, title, quote);
end $$;

-- ───────────────────── the recap ─────────────────────

-- The year's facts, saved once. Which slides to show, ties and "nothing to
-- show" are decided in the app (recap_story.dart). People are stored by id
-- only, so a deleted account leaves no name behind.
create or replace function public.yearend_build_recap(p_club uuid, p_year integer)
returns jsonb
language plpgsql stable security definer set search_path to 'public'
as $$
declare r yearend_rounds; result jsonb;
begin
  select * into r from yearend_rounds where bookclub_id = p_club and year = p_year;

  with
  b as (select * from public.yearend_books(p_club, r.starts_at, r.closes_at)),
  m as (select user_id, joined_at from bookclub_members
        where bookclub_id = p_club and status = 'active'),
  -- one row per member and book the app followed; a member who never opened
  -- the book has no progress row and counts as not started
  res as (
    select b.id as book_id, m.user_id, b.page_count,
      case when p.finished_at is not null then 'finished'
           when p.dnf_at is not null then 'dnf'
           when p.progress > 0 then 'unfinished'
           else 'not_started' end as outcome,
      coalesce(p.progress, 0) as progress, p.finished_at,
      extract(epoch from p.finished_at - p.started_at) / 86400.0 as days
    from b cross join m
    left join bookclub_book_progress p on p.bookclub_book_id = b.id and p.user_id = m.user_id
    where b.source = 'app' and (p.user_id is not null or m.joined_at < b.completed_at)
  ),
  ranked as (
    select book_id, user_id,
      rank() over (partition by book_id order by finished_at) as pos,
      rank() over (partition by book_id order by finished_at desc) as back,
      count(*) over (partition by book_id) as finishers
    from res where finished_at is not null
  ),
  stars as (
    select br.book_id, br.user_id, br.stars from book_ratings br join b on b.id = br.book_id
  ),
  talk as (select b.id as book_id, public.book_discussion(b.id) as d from b),
  sess as (
    select s.* from reading_sessions s
    where s.bookclub_id = p_club and s.ended_at >= r.starts_at and s.ended_at < r.closes_at
  ),
  rdays as (
    select distinct d.user_id, d.day from reading_days d
    join bookclub_books bb on bb.id = d.book_id
    where bb.bookclub_id = p_club
      and d.day >= r.starts_at::date and d.day <= r.closes_at::date
  ),
  runs as (
    select user_id, max(n) as longest from (
      select user_id, count(*) as n from (
        select user_id, day - (row_number() over (partition by user_id order by day))::int as g
        from rdays) x group by user_id, g) y
    group by user_id
  )
  select jsonb_build_object(
    'year', p_year,
    'member_count', (select count(*) from m),
    'voters', (select count(*) from yearend_ballots where bookclub_id = p_club and year = p_year),
    'books', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', b.id, 'title', b.title, 'author', b.author, 'cover_url', b.cover_url,
        'pages', b.page_count, 'genres', coalesce(to_jsonb(b.genres), '[]'),
        'completed_at', b.completed_at, 'tracked', b.source = 'app',
        'finished', (select count(*) from res where book_id = b.id and outcome = 'finished'),
        'dnf', (select count(*) from res where book_id = b.id and outcome = 'dnf'),
        'unfinished', (select count(*) from res where book_id = b.id and outcome = 'unfinished'),
        'not_started', (select count(*) from res where book_id = b.id and outcome = 'not_started'),
        'avg_days', (select round(avg(days)::numeric, 2) from res where book_id = b.id and days is not null),
        'stars', (select round(avg(stars), 2) from stars where book_id = b.id),
        'ratings', (select count(*) from stars where book_id = b.id),
        'star_gap', (select max(stars) - min(stars) from stars where book_id = b.id),
        'comments', coalesce((t.d->>'comments')::int, 0),
        'top_comments', coalesce(t.d->'top', '[]'),
        'thread', t.d->'thread'
      ) order by b.completed_at, b.id), '[]') from b left join talk t on t.book_id = b.id),
    'members', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', m.user_id,
        'finished', (select count(*) from res where user_id = m.user_id and outcome = 'finished'),
        'dnf', (select count(*) from res where user_id = m.user_id and outcome = 'dnf'),
        'offered', (select count(*) from res where user_id = m.user_id),
        'pages', (select coalesce(round(sum(progress * page_count)), 0) from res
                  where user_id = m.user_id and page_count is not null),
        'first', (select count(*) from ranked where user_id = m.user_id and pos = 1 and finishers > 1),
        'last', (select count(*) from ranked where user_id = m.user_id and back = 1 and finishers > 1),
        'days', (select count(*) from rdays where user_id = m.user_id),
        'streak', coalesce((select longest from runs where user_id = m.user_id), 0),
        'seconds', (select coalesce(sum(seconds), 0) from sess where user_id = m.user_id),
        'timed_seconds', (select coalesce(sum(s.seconds), 0) from sess s join bookclub_books bb on bb.id = s.book_id
                          where s.user_id = m.user_id and bb.page_count is not null and s.to_progress > s.from_progress),
        'timed_pages', (select coalesce(sum((s.to_progress - s.from_progress) * bb.page_count), 0)
                        from sess s join bookclub_books bb on bb.id = s.book_id
                        where s.user_id = m.user_id and bb.page_count is not null and s.to_progress > s.from_progress),
        'sitting', (select coalesce(max(to_progress - from_progress), 0) from sess where user_id = m.user_id),
        'comments', (select coalesce(sum((d->'members'->>m.user_id::text)::int), 0) from talk),
        'stars', (select round(avg(stars), 2) from stars where user_id = m.user_id),
        'ratings', (select count(*) from stars where user_id = m.user_id)
      ) order by m.user_id), '[]') from m),
    'questions', (select coalesce(jsonb_agg(jsonb_build_object(
        'title', q.title, 'quote', q.quote, 'key', q.key,
        'votes', (select coalesce(jsonb_object_agg(book_id, n), '{}') from
                   (select book_id, count(*) n from yearend_votes
                    where question_id = q.id group by 1) v)
      ) order by q.position), '[]')
      from yearend_questions q
      where q.bookclub_id = p_club and q.year = p_year and q.enabled)
  ) into result;
  return result;
end $$;

-- Does whatever is due: tell everyone voting opened, save the recap, tell
-- everyone the premiere started. Runs every 5 minutes, and whenever a member
-- looks, so nobody waits for the clock.
create or replace function public.yearend_advance(p_club uuid, p_year integer)
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare r yearend_rounds; club text;
begin
  select * into r from yearend_rounds
  where bookclub_id = p_club and year = p_year
    and ((opens_at <= now() and not open_notified)
      or (closes_at <= now() and recap is null)
      or (premiere_at <= now() and not premiere_notified))
  for update;
  if not found then return; end if;
  if not exists (select 1 from public.yearend_books(p_club, r.starts_at, r.closes_at)) then
    return; -- nothing to vote on yet
  end if;
  select name into club from bookclubs where id = p_club;

  if r.opens_at <= now() and not r.open_notified then
    if r.closes_at > now() then
      insert into notifications (recipient_id, type, title, body, bookclub_id)
      select user_id, 'yearend_voting_open', 'Year-end voting is open',
             'Pick the books that defined ' || p_year || ' for ' || club || '.', p_club
      from bookclub_members where bookclub_id = p_club and status = 'active';
    end if;
    update yearend_rounds set open_notified = true where bookclub_id = p_club and year = p_year;
  end if;

  if r.closes_at <= now() and r.recap is null then
    update yearend_rounds set recap = public.yearend_build_recap(p_club, p_year)
    where bookclub_id = p_club and year = p_year;
  end if;

  if r.premiere_at <= now() and not r.premiere_notified then
    insert into notifications (recipient_id, type, title, body, bookclub_id)
    select user_id, 'yearend_premiere', 'The results are live',
           club || '''s ' || p_year || ' recap just started. Come watch it together.', p_club
    from bookclub_members where bookclub_id = p_club and status = 'active';
    update yearend_rounds set premiere_notified = true where bookclub_id = p_club and year = p_year;
  end if;
end $$;

create or replace function public.yearend_tick()
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare c record;
begin
  for c in select id, public.yearend_season(id) as season from bookclubs loop
    continue when c.season is null;
    begin
      if extract(month from (now() at time zone 'utc') + public.yearend_offset(c.id)) = 12 then
        perform public.yearend_ensure(c.id, c.season);
      end if;
      perform public.yearend_advance(c.id, c.season);
    exception when others then
      raise warning 'yearend_tick failed for %: %', c.id, sqlerrm;
    end;
  end loop;
end $$;

-- ───────────────────── what the app calls ─────────────────────

-- Everything one member may know about the club's round. Null outside the
-- season. p_light leaves out the recap, for the cards.
create or replace function public.yearend_state(p_club uuid, p_light boolean default false)
returns jsonb
language plpgsql security definer set search_path to 'public'
as $$
declare
  me uuid := auth.uid();
  y integer := public.yearend_season(p_club);
  r yearend_rounds;
  admin boolean := public.is_bookclub_admin(p_club);
begin
  if not public.is_bookclub_member(p_club) then raise exception 'not allowed'; end if;
  if y is null then return null; end if;
  if extract(month from (now() at time zone 'utc') + public.yearend_offset(p_club)) = 12 then
    perform public.yearend_ensure(p_club, y);
  end if;
  perform public.yearend_advance(p_club, y);

  select * into r from yearend_rounds where bookclub_id = p_club and year = y;
  if not found then return null; end if;

  return jsonb_build_object(
    'club_id', p_club,
    'club_name', (select name from bookclubs where id = p_club),
    'year', y,
    'is_admin', admin,
    'now', now(),
    'opens_at', r.opens_at, 'closes_at', r.closes_at, 'premiere_at', r.premiere_at,
    'submitted', exists (select 1 from yearend_ballots
                         where bookclub_id = p_club and year = y and user_id = me),
    'books', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', id, 'title', title, 'author', author, 'cover_url', cover_url,
        'needs_details', page_count is null or genres is null)
        order by completed_at desc, id), '[]')
      from public.yearend_books(p_club, r.starts_at, r.closes_at)),
    'questions', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', id, 'key', key, 'title', title, 'quote', quote, 'enabled', enabled)
        order by position), '[]')
      from yearend_questions
      where bookclub_id = p_club and year = y and (enabled or admin)),
    'members', (select coalesce(jsonb_agg(jsonb_build_object(
        'id', m.user_id, 'name', p.username, 'avatar', p.avatar_url,
        'voted', v.user_id is not null) order by v.submitted_at nulls last, p.username), '[]')
      from bookclub_members m
      join profiles p on p.id = m.user_id
      left join yearend_ballots v
        on v.bookclub_id = p_club and v.year = y and v.user_id = m.user_id
      where m.bookclub_id = p_club and m.status = 'active')
  ) || case when p_light or r.premiere_at > now() or r.recap is null then '{}'::jsonb
    else jsonb_build_object(
      'recap', r.recap,
      'last_year', (select recap from yearend_rounds where bookclub_id = p_club and year = y - 1),
      -- people in the recap who have left the club since
      'former', (select coalesce(jsonb_agg(jsonb_build_object(
          'id', p.id, 'name', p.username, 'avatar', p.avatar_url)), '[]')
        from jsonb_array_elements(r.recap->'members') x
        join profiles p on p.id = (x->>'id')::uuid
        where not exists (select 1 from bookclub_members m
          where m.bookclub_id = p_club and m.user_id = p.id and m.status = 'active')))
    end;
end $$;

-- The cards on the home page: every club of mine that has something to vote on.
create or replace function public.my_yearend_rounds()
returns jsonb
language plpgsql security definer set search_path to 'public'
as $$
declare c record; s jsonb; result jsonb := '[]';
begin
  for c in select bookclub_id from bookclub_members
           where user_id = auth.uid() and status = 'active' order by joined_at
  loop
    s := public.yearend_state(c.bookclub_id, true);
    if s is not null and jsonb_array_length(s->'books') > 0 then
      result := result || jsonb_build_array(s);
    end if;
  end loop;
  return result;
end $$;

-- One final ballot per member. p_votes: {question id: book id}, skipped
-- questions left out.
create or replace function public.yearend_submit(p_club uuid, p_votes jsonb)
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare
  me uuid := auth.uid();
  y integer := public.yearend_season(p_club);
  r yearend_rounds;
  n integer;
begin
  if not public.is_bookclub_member(p_club) then raise exception 'not allowed'; end if;
  -- "for share" makes a schedule change wait for ballots on their way in
  select * into r from yearend_rounds where bookclub_id = p_club and year = y for share;
  if not found or now() < r.opens_at then raise exception 'voting_not_open'; end if;
  if now() >= r.closes_at then raise exception 'voting_closed'; end if;
  if p_votes is null or jsonb_typeof(p_votes) <> 'object' or p_votes = '{}' then
    raise exception 'no_votes';
  end if;

  insert into yearend_ballots (bookclub_id, year, user_id) values (p_club, y, me)
  on conflict do nothing;
  if not found then raise exception 'already_voted'; end if;

  insert into yearend_votes (question_id, user_id, book_id)
  select q.id, me, b.id
  from jsonb_each_text(p_votes) v
  join yearend_questions q on q.id = v.key::uuid
    and q.bookclub_id = p_club and q.year = y and q.enabled
  join public.yearend_books(p_club, r.starts_at, r.closes_at) b on b.id = v.value::uuid;
  get diagnostics n = row_count;
  -- the questions or books changed while they were voting
  if n <> (select count(*) from jsonb_object_keys(p_votes)) then
    raise exception 'ballot_changed';
  end if;
end $$;

-- Owner and admins. A null leaves that part alone. p_questions is the whole
-- list in order: [{id?, title, enabled}], without an id for a new one.
create or replace function public.yearend_save_setup(
  p_club uuid,
  p_opens timestamptz default null,
  p_closes timestamptz default null,
  p_premiere timestamptz default null,
  p_questions jsonb default null)
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare
  y integer := public.yearend_season(p_club);
  r yearend_rounds;
  o timestamptz; c timestamptz; p timestamptz;
  latest timestamptz;
begin
  if not public.is_bookclub_admin(p_club) then raise exception 'not allowed'; end if;
  select * into r from yearend_rounds where bookclub_id = p_club and year = y for update;
  if not found then raise exception 'not_in_season'; end if;

  o := coalesce(p_opens, r.opens_at);
  c := coalesce(p_closes, r.closes_at);
  p := coalesce(p_premiere, r.premiere_at);
  latest := (make_timestamp(y + 1, 2, 1, 0, 0, 0) - public.yearend_offset(p_club)) at time zone 'utc';
  if not (o < c and c <= p and p < latest) then raise exception 'bad_schedule'; end if;

  update yearend_rounds set
    opens_at = o, closes_at = c, premiere_at = p,
    recap = case when c > now() then null else recap end,
    open_notified = open_notified and o <= now(),
    premiere_notified = premiere_notified and p <= now()
  where bookclub_id = p_club and year = y;

  if p_questions is not null then
    if exists (select 1 from yearend_ballots where bookclub_id = p_club and year = y) then
      raise exception 'voting_started'; -- everyone answers the same questions
    end if;
    if jsonb_array_length(p_questions) > 40
       or (select count(*) from jsonb_to_recordset(p_questions) as x(enabled boolean)
           where x.enabled) not between 1 and 10 then
      raise exception 'bad_questions';
    end if;

    delete from yearend_questions q
    where q.bookclub_id = p_club and q.year = y and q.key is null
      and not exists (select 1 from jsonb_to_recordset(p_questions) as x(id uuid) where x.id = q.id);

    update yearend_questions q set position = x.n, enabled = coalesce(x.enabled, false)
    from (select (e->>'id')::uuid as id, (e->>'enabled')::boolean as enabled, n
          from jsonb_array_elements(p_questions) with ordinality as t(e, n)) x
    where q.id = x.id and q.bookclub_id = p_club and q.year = y;

    insert into yearend_questions (bookclub_id, year, title, position, enabled)
    select p_club, y, btrim(e->>'title'), n, coalesce((e->>'enabled')::boolean, true)
    from jsonb_array_elements(p_questions) with ordinality as t(e, n)
    where e->>'id' is null;
  end if;

  perform public.yearend_advance(p_club, y);
end $$;

-- Throws away this year's ballots and results and opens voting again.
create or replace function public.yearend_restart(p_club uuid)
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare
  y integer := public.yearend_season(p_club);
  off interval := public.yearend_offset(p_club);
  closes timestamptz;
begin
  if not public.is_bookclub_admin(p_club) then raise exception 'not allowed'; end if;
  perform 1 from yearend_rounds where bookclub_id = p_club and year = y for update;
  if not found then raise exception 'not_in_season'; end if;

  delete from yearend_votes v using yearend_questions q
  where v.question_id = q.id and q.bookclub_id = p_club and q.year = y;
  delete from yearend_ballots where bookclub_id = p_club and year = y;

  closes := greatest((make_timestamp(y, 12, 30, 20, 0, 0) - off) at time zone 'utc',
                     now() + interval '1 day');
  update yearend_rounds set
    opens_at = now(), closes_at = closes,
    premiere_at = greatest((make_timestamp(y, 12, 31, 19, 0, 0) - off) at time zone 'utc',
                           closes + interval '1 hour'),
    recap = null, open_notified = false, premiere_notified = false
  where bookclub_id = p_club and year = y;
  perform public.yearend_advance(p_club, y);
end $$;

-- ───────────────────── who may call what ─────────────────────

do $$
declare f text;
begin
  -- the app
  foreach f in array array[
    'log_reading_sessions(jsonb, integer)', 'my_reading_seconds_today(integer)',
    'fill_book_details(uuid, integer, text[])', 'yearend_state(uuid, boolean)',
    'my_yearend_rounds()', 'yearend_submit(uuid, jsonb)',
    'yearend_save_setup(uuid, timestamptz, timestamptz, timestamptz, jsonb)',
    'yearend_restart(uuid)']
  loop
    execute format('revoke execute on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated, service_role', f);
  end loop;
  -- only the database itself (purge_book could be called by anyone until now)
  foreach f in array array[
    'purge_book(uuid)', 'book_discussion(uuid)', 'yearend_offset(uuid)', 'yearend_season(uuid)',
    'yearend_books(uuid, timestamptz, timestamptz)', 'yearend_ensure(uuid, integer)',
    'yearend_build_recap(uuid, integer)', 'yearend_advance(uuid, integer)', 'yearend_tick()']
  loop
    execute format('revoke execute on function public.%s from public, anon, authenticated', f);
    execute format('grant execute on function public.%s to service_role', f);
  end loop;
end $$;

-- ───────────────────── who's here, live ─────────────────────

-- The lobby and the slideshow share a private live channel named
-- "yearend:<club id>". Only the club's members can join it.
create or replace function public.can_join_yearend_channel(p_topic text)
returns boolean
language plpgsql stable security definer set search_path to 'public'
as $$
begin
  return p_topic like 'yearend:%'
    and public.is_bookclub_member(substr(p_topic, 9)::uuid);
exception when invalid_text_representation then
  return false;
end $$;
revoke execute on function public.can_join_yearend_channel(text) from public, anon;
grant execute on function public.can_join_yearend_channel(text) to authenticated;

drop policy if exists "members join their year-end channel" on realtime.messages;
create policy "members join their year-end channel"
  on realtime.messages for select to authenticated
  using (extension in ('presence', 'broadcast')
         and public.can_join_yearend_channel((select realtime.topic())));
drop policy if exists "members send on their year-end channel" on realtime.messages;
create policy "members send on their year-end channel"
  on realtime.messages for insert to authenticated
  with check (extension in ('presence', 'broadcast')
              and public.can_join_yearend_channel((select realtime.topic())));

select cron.schedule('yearend-tick', '*/5 * * * *', 'select public.yearend_tick()');

commit;
