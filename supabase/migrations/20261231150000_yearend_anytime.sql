-- Testing mode for year-end voting: a club's owner and admins can open and
-- close voting and the recap in any month, not only in December.
--
-- One switch for the whole app (app_settings.yearend_anytime), on for now. Only
-- the people in app_admins can turn it off, in Account Settings. When it is
-- off everything goes by the calendar again.
--
-- From February to November a club keeps working on last year's round, so the
-- books it already finished are there to vote on. Nothing opens by itself in
-- those months: a new round is only made when an owner or admin opens one.
--
-- Runs after 20261230220000_own_copies.sql (app_settings, is_app_admin).

alter table public.app_settings
  add column if not exists yearend_anytime boolean not null default true;

-- closed by hand: hidden from members, and the timer leaves it alone
alter table public.yearend_rounds
  add column if not exists closed boolean not null default false;

create or replace function public.yearend_anytime()
returns boolean language sql stable security definer set search_path to ''
as $$
  select coalesce((select yearend_anytime from public.app_settings), false);
$$;

-- What it is set to, and whether I may change it.
create or replace function public.yearend_anytime_setting()
returns json language sql stable security definer set search_path to ''
as $$
  select json_build_object('on', public.yearend_anytime(),
                           'can_change', public.is_app_admin());
$$;

create or replace function public.set_yearend_anytime(p_on boolean)
returns void language plpgsql security definer set search_path to ''
as $$
begin
  if not public.is_app_admin() then raise exception 'not allowed'; end if;
  update public.app_settings set yearend_anytime = p_on, updated_at = now() where id;
end $$;

-- December is that year's season; January still replays it, and so do the other
-- months while the switch is on. Otherwise null.
create or replace function public.yearend_season(p_club uuid)
returns integer
language sql stable security definer set search_path to 'public'
as $$
  select case extract(month from t)
    when 12 then extract(year from t)::int
    when 1 then extract(year from t)::int - 1
    else case when public.yearend_anytime() then extract(year from t)::int - 1 end
  end
  from (select (now() at time zone 'utc') + public.yearend_offset(p_club) as t) x;
$$;

-- As before, except starts_at: a round kept open past New Year must not take
-- books away from the next one.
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
    least((select closes_at from yearend_rounds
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

-- As before, but a round closed by hand stays closed.
create or replace function public.yearend_advance(p_club uuid, p_year integer)
returns void
language plpgsql security definer set search_path to 'public'
as $$
declare r yearend_rounds; club text;
begin
  select * into r from yearend_rounds
  where bookclub_id = p_club and year = p_year and not closed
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

-- As before, plus 'closed' (only admins still see such a round) and 'anytime'.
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
  if not found or (r.closed and not admin) then return null; end if;

  return jsonb_build_object(
    'club_id', p_club,
    'club_name', (select name from bookclubs where id = p_club),
    'year', y,
    'is_admin', admin,
    'closed', r.closed,
    'anytime', public.yearend_anytime(),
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
    if s is not null and not (s->>'closed')::boolean and jsonb_array_length(s->'books') > 0 then
      result := result || jsonb_build_array(s);
    end if;
  end loop;
  return result;
end $$;

-- As before, plus: new times open a closed round again, and with the switch on
-- they can be up to a year ahead.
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
  latest := case when public.yearend_anytime() then now() + interval '1 year'
    else (make_timestamp(y + 1, 2, 1, 0, 0, 0) - public.yearend_offset(p_club)) at time zone 'utc' end;
  if not (o < c and c <= p and p < latest) then raise exception 'bad_schedule'; end if;

  update yearend_rounds set
    opens_at = o, closes_at = c, premiere_at = p,
    closed = closed and p_opens is null and p_closes is null and p_premiere is null,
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

-- As before, plus: makes the round if the club has none yet.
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
  if y is null then raise exception 'not_in_season'; end if;
  perform public.yearend_ensure(p_club, y);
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
    closed = false, recap = null, open_notified = false, premiere_notified = false
  where bookclub_id = p_club and year = y;
  perform public.yearend_advance(p_club, y);
end $$;

-- Owner and admins. Ends the voting and hides the round from members, results
-- included. New times (yearend_save_setup) or a restart open it again.
create or replace function public.yearend_close(p_club uuid)
returns void
language plpgsql security definer set search_path to 'public'
as $$
begin
  if not public.is_bookclub_admin(p_club) then raise exception 'not allowed'; end if;
  update yearend_rounds set
    closed = true,
    closes_at = case when opens_at < now() then least(closes_at, now()) else closes_at end
  where bookclub_id = p_club and year = public.yearend_season(p_club);
  if not found then raise exception 'not_in_season'; end if;
end $$;

revoke execute on function public.yearend_anytime() from public, anon, authenticated;
revoke execute on function public.yearend_anytime_setting() from public, anon;
revoke execute on function public.set_yearend_anytime(boolean) from public, anon;
revoke execute on function public.yearend_close(uuid) from public, anon;
grant execute on function public.yearend_anytime() to service_role;
grant execute on function public.yearend_anytime_setting() to authenticated, service_role;
grant execute on function public.set_yearend_anytime(boolean) to authenticated, service_role;
grant execute on function public.yearend_close(uuid) to authenticated, service_role;
