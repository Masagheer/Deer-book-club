-- A bookclub's owner stays its owner.
--
-- The rule "Admins can update their bookclubs" lets admins edit a club's row,
-- so that they can change its name, picture and rules. The owner is in that
-- same row: an admin could make themselves the owner and delete the club.
--
-- Now nobody can change the owner, id or start date of a club through the app.
-- Changes made by the server's own functions still work, so a "hand over my
-- bookclub" button can be added later with a function that checks who asks.
--
-- Drops nothing and changes no club.

create or replace function public.guard_bookclub_owner()
returns trigger language plpgsql set search_path to ''
as $$
begin
  if current_user in ('authenticated', 'anon') and (
      new.id is distinct from old.id
      or new.owner_id is distinct from old.owner_id
      or new.created_at is distinct from old.created_at) then
    raise exception 'the owner of a bookclub can''t be changed'
      using errcode = '42501'; -- not allowed
  end if;
  return new;
end $$;

create trigger bookclubs_guard_owner
  before update on public.bookclubs
  for each row execute function public.guard_bookclub_owner();
