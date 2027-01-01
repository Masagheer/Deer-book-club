-- The History tab in the book: my own reading days in one club book, and
-- where I was at the end of each.

-- reached: my progress when the session ended. Older sessions have none.
-- jumped: no reading, my place was moved (read up to here, back to a day).
alter table public.reading_sessions
  add column reached double precision,
  add column jumped boolean not null default false;

-- As before, with the two new columns.
create or replace function public.log_reading_sessions(
  p_sessions jsonb, p_offset integer default 0)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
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
    from_progress double precision, to_progress double precision,
    reached double precision, jumped boolean)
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
      (id, user_id, bookclub_id, book_id, day, ended_at, seconds,
       from_progress, to_progress, reached, jumped)
    values
      (s.id, me, club, s.book_id,
       ((ended at time zone 'utc')
         + make_interval(mins => greatest(-840, least(840, coalesce(p_offset, 0)))))::date,
       ended, least(s.seconds, 14400),
       greatest(0, least(1, s.from_progress)), greatest(0, least(1, s.to_progress)),
       -- a missing value stays missing
       case when s.reached is not null then greatest(0, least(1, s.reached)) end,
       coalesce(s.jumped, false))
    on conflict (id) do nothing;
  end loop;
end $function$;

-- Only ever the caller's own rows. open: my progress can still change.
create function public.my_reading_history(p_book uuid)
returns jsonb
language sql
stable
security definer
set search_path to ''
as $function$
  select jsonb_build_object(
    'open', exists (
      select 1 from public.bookclub_books b
      where b.id = p_book and b.status = 'reading'),
    'finished_at', (
      select p.finished_at from public.bookclub_book_progress p
      where p.bookclub_book_id = p_book and p.user_id = (select auth.uid())),
    'sessions', coalesce((
      select jsonb_agg(jsonb_build_object(
        'day', s.day, 'ended_at', s.ended_at, 'seconds', s.seconds,
        'from_progress', s.from_progress, 'to_progress', s.to_progress,
        'reached', s.reached, 'jumped', s.jumped) order by s.ended_at)
      from public.reading_sessions s
      where s.book_id = p_book and s.user_id = (select auth.uid())), '[]'));
$function$;

revoke all on function public.my_reading_history(uuid) from public, anon;
grant execute on function public.my_reading_history(uuid) to authenticated;
