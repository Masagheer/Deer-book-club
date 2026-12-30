-- Sign in with Google and Apple.
--
-- Registering with an email sends a username along. Google and Apple don't know
-- one, and profiles.username can't be empty, so their accounts could not be
-- made at all. They now start with a made-up name, and the app asks for a real
-- one right after. Registering with an email works as before.

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_name text := nullif(btrim(new.raw_user_meta_data->>'username'), '');
begin
  if v_name is null then
    loop
      -- 2, 6, 8 and 9 only: the word check reads other digits as letters
      select 'reader_' || string_agg(substr('2689', 1 + floor(random() * 4)::int, 1), '')
      into v_name from generate_series(1, 13);
      exit when not exists (
        select 1 from profiles where lower(btrim(username)) = v_name);
    end loop;
  end if;

  insert into public.profiles (id, username) values (new.id, v_name);
  return new;
end;
$function$;
