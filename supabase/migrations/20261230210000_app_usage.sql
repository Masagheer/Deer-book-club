-- How the app is used and what goes wrong in it, for the owner's App stats page.
-- Kept to dates and counts: which day an account opened the app, never what
-- they did in it. Errors and phones are not tied to an account.
begin;

-- The owner's accounts. Added by hand in the dashboard. Another update makes
-- this same table and is_app_admin(), so either one can go first.
create table if not exists public.app_admins (
  user_id uuid primary key references auth.users (id) on delete cascade
);

-- One row per installed copy of the app, under a random number it made itself.
create table public.app_installs (
  id uuid primary key,
  platform text not null check (platform in ('android', 'ios', 'other')),
  app_version text not null check (char_length(app_version) <= 40),
  first_seen timestamptz not null default now(),
  last_seen timestamptz not null default now(),
  signed_in_at timestamptz -- the first time anyone signed in on it
);
create index app_installs_first_seen_idx on public.app_installs (first_seen);
create index app_installs_last_seen_idx on public.app_installs (last_seen);

create table public.app_days (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null default current_date,
  opens integer not null default 1,
  primary key (user_id, day)
);
create index app_days_day_idx on public.app_days (day);

create table public.app_errors (
  id bigint generated always as identity primary key,
  install_id uuid not null,
  -- uncaught: something broke that the app did not expect
  -- caught: something failed and the app carried on
  kind text not null check (kind in ('uncaught', 'caught')),
  message text not null check (char_length(message) <= 300),
  stack text check (char_length(stack) <= 4000),
  platform text not null check (platform in ('android', 'ios', 'other')),
  app_version text not null check (char_length(app_version) <= 40),
  created_at timestamptz not null default now()
);
create index app_errors_created_idx on public.app_errors (created_at);
create index app_errors_install_idx on public.app_errors (install_id, created_at);

-- Two dates and nothing else, so people who left still count in retention.
create table public.app_departures (
  joined_on date not null,
  left_on date not null default current_date
);

-- No policies: only the dashboard and the functions below can touch these.
alter table public.app_admins enable row level security;
alter table public.app_installs enable row level security;
alter table public.app_days enable row level security;
alter table public.app_errors enable row level security;
alter table public.app_departures enable row level security;
revoke all on public.app_admins, public.app_installs, public.app_days,
  public.app_errors, public.app_departures from anon, authenticated;

create function public.count_departure()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into app_departures (joined_on) values (old.created_at::date);
  return old;
end $$;
create trigger profiles_count_departure before delete on public.profiles
  for each row execute function public.count_departure();

-- ───────────────────────── from the app ─────────────────────────
-- Both also work before signing in, so they limit how much can be added.

create function public.app_opened(p_install uuid, p_platform text, p_version text)
returns void language plpgsql security definer set search_path = public as $$
declare v_me uuid := auth.uid();
begin
  update app_installs set
    last_seen = now(), platform = p_platform, app_version = left(p_version, 40),
    signed_in_at = coalesce(signed_in_at, case when v_me is not null then now() end)
  where id = p_install;
  if not found and (select count(*) from app_installs
                    where first_seen > now() - interval '1 day') < 20000 then
    insert into app_installs (id, platform, app_version, signed_in_at)
    values (p_install, p_platform, left(p_version, 40),
            case when v_me is not null then now() end)
    on conflict (id) do nothing;
  end if;

  -- a deleted account's login works for up to an hour more
  if exists (select 1 from profiles where id = v_me) then
    insert into app_days (user_id) values (v_me)
    on conflict (user_id, day) do update set opens = app_days.opens + 1;
  end if;
end $$;

create function public.app_error(p_install uuid, p_kind text, p_message text,
  p_stack text, p_platform text, p_version text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if (select count(*) from app_errors where install_id = p_install
        and created_at > now() - interval '1 day') >= 100
    or (select count(*) from app_errors
        where created_at > now() - interval '1 day') >= 5000 then
    return;
  end if;
  insert into app_errors (install_id, kind, message, stack, platform, app_version)
  values (p_install, p_kind, left(p_message, 300), left(p_stack, 4000),
          p_platform, left(p_version, 40));
end $$;

-- ───────────────────────── for the owner ─────────────────────────

create or replace function public.is_app_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from app_admins where user_id = auth.uid());
$$;

-- Days are UTC days. "Last 7 days" includes today.
create function public.app_stats()
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare
  v_start timestamptz; -- when counting began
begin
  if not public.is_app_admin() then raise exception 'not allowed'; end if;
  select coalesce(min(first_seen), now()) into v_start from app_installs;

  return jsonb_build_object(
    'since', v_start::date,
    'active', (select jsonb_build_object(
        'today', count(distinct user_id) filter (where day = current_date),
        'week', count(distinct user_id) filter (where day > current_date - 7),
        'month', count(distinct user_id))
      from app_days where day > current_date - 30),
    'daily', (select jsonb_agg(jsonb_build_object('day', d::date, 'people',
        (select count(*) from app_days a where a.day = d::date)) order by d)
      from generate_series(current_date - 29, current_date, interval '1 day') d),

    'accounts', (select jsonb_build_object(
        'total', count(*),
        'week', count(*) filter (where created_at::date > current_date - 7),
        'month', count(*) filter (where created_at::date > current_date - 30))
      from profiles),
    'deleted_month', (select count(*) from app_departures
      where left_on > current_date - 30),
    -- opened it before, but not in the last 30 days
    'quiet', (select count(*) from (select user_id from app_days
      group by user_id having max(day) <= current_date - 30) q),

    -- Of everyone who joined at least n days ago, who opened the app n or more
    -- days after joining. Someone who deleted their account on day 20 was
    -- there on day 20, so they count for 1 and 7 but not for 30.
    'retention', (select jsonb_agg(jsonb_build_object(
        'days', n, 'joined', c.joined, 'stayed', c.stayed) order by n)
      from unnest(array[1, 7, 30]) n
      cross join lateral (
        select count(*) as joined, count(*) filter (where p.last_day >= p.joined_on + n) as stayed
        from (
          select created_at::date as joined_on,
                 (select max(day) from app_days a where a.user_id = pr.id) as last_day
          from profiles pr where created_at >= v_start
          union all
          select joined_on, left_on from app_departures where joined_on >= v_start::date
        ) p
        where p.joined_on <= current_date - n
      ) c),

    'steps', (select jsonb_build_object(
        'phones', (select count(*) from app_installs
          where first_seen::date > current_date - 30),
        'signed_in', (select count(*) from app_installs
          where first_seen::date > current_date - 30 and signed_in_at is not null),
        'accounts', count(*),
        'in_club', count(*) filter (where exists (
          select 1 from bookclub_members m where m.user_id = p.id and m.status = 'active')),
        'reading', count(*) filter (where exists (
          select 1 from user_reading_days r where r.user_id = p.id)))
      from profiles p where p.created_at::date > current_date - 30),

    'clubs', (select jsonb_build_object(
        'total', (select count(*) from bookclubs),
        'active_week', (select count(*) from (
          select bookclub_id from reading_sessions where day > current_date - 7
          union
          select t.bookclub_id from comments c join comment_threads t on t.id = c.thread_id
          where c.created_at::date > current_date - 7) a where bookclub_id is not null))),
    'readers_week', (select count(distinct user_id) from user_reading_days
      where day > current_date - 7),

    'phones_week', (select count(*) from app_installs
      where last_seen::date > current_date - 7),
    'phones_broke_week', (select count(distinct install_id) from app_errors
      where kind = 'uncaught' and created_at::date > current_date - 7
        and install_id in (select id from app_installs
                           where last_seen::date > current_date - 7)),
    'errors', (select coalesce(jsonb_agg(to_jsonb(e) order by e.uncaught desc, e.phones desc,
                                         e.last_seen desc), '[]')
      from (
        select kind = 'uncaught' as uncaught,
               (array_agg(message order by id desc))[1] as message,
               (array_agg(stack order by id desc))[1] as stack,
               (array_agg(app_version order by id desc))[1] as version,
               array_agg(distinct platform) as platforms,
               count(*) as times, count(distinct install_id) as phones,
               max(created_at) as last_seen
        from app_errors where created_at::date > current_date - 30
        -- the same error with another number in it is one line
        group by kind, regexp_replace(message, '\d+', '#', 'g')
        order by 1 desc, count(distinct install_id) desc, max(created_at) desc
        limit 30
      ) e)
  );
end $$;

revoke execute on function public.count_departure() from public, anon, authenticated;
revoke execute on function public.app_opened(uuid, text, text),
  public.app_error(uuid, text, text, text, text, text),
  public.is_app_admin(), public.app_stats() from public, anon, authenticated;
grant execute on function public.app_opened(uuid, text, text),
  public.app_error(uuid, text, text, text, text, text) to anon, authenticated;
grant execute on function public.is_app_admin(), public.app_stats() to authenticated;

-- ───────────────────────── not kept forever ─────────────────────────

select cron.schedule('app-usage-cleanup', '10 3 * * *', $job$
  delete from public.app_errors where created_at < now() - interval '90 days';
  delete from public.app_installs where last_seen < now() - interval '1 year';
$job$);

commit;
