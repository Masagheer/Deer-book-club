-- The chat inside the book. A chat message is a comment in a conversation with
-- an empty quote, tied to the last paragraph of the page it was written on.

-- As before, except that a chat message that answers nobody doesn't notify
-- the whole club: the number on the chat button tells them. Answers still do.
create or replace function public.notify_comment()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  t record;
  actor text;
  parent_author uuid;
  snippet text;
begin
  select * into t from public.comment_threads where id = new.thread_id;
  if not found then return new; end if;
  if new.parent_id is null and btrim(t.quote) = '' then return new; end if;

  select username into actor from public.profiles where id = new.user_id;
  actor := coalesce(actor, 'Someone');

  snippet := left(coalesce(
    nullif(btrim(new.body), ''),
    case new.media_type
      when 'sticker' then 'Sent a sticker'
      when 'gif' then 'Sent a GIF'
      else 'Sent a picture'
    end), 200);

  if new.parent_id is null then
    insert into public.notifications
      (recipient_id, sender_id, type, title, body, bookclub_id, thread_id,
       comment_id, book_id, book_position, quote, comment_text)
    select m.user_id, new.user_id, 'book_comment',
           actor || ' commented on a passage',
           'Open the book to read it.', t.bookclub_id, t.id, new.id,
           t.book_id, t.book_position, left(t.quote, 200), snippet
    from public.bookclub_members m
    where m.bookclub_id = t.bookclub_id
      and m.status = 'active'
      and m.user_id <> new.user_id;
  else
    select user_id into parent_author from public.comments where id = new.parent_id;
    if parent_author is not null and parent_author <> new.user_id then
      insert into public.notifications
        (recipient_id, sender_id, type, title, body, bookclub_id, thread_id,
         comment_id, book_id, book_position, quote, comment_text)
      values
        (parent_author, new.user_id, 'book_reply',
         actor || ' replied to your comment',
         'Open the book to read it.', t.bookclub_id, t.id, new.id,
         t.book_id, t.book_position, left(t.quote, 200), snippet);
    end if;
  end if;

  return new;
end;
$function$;

-- As before, except that the year-end recap's "most talked about passage" is
-- never a stretch of chat, which has no passage to show.
create or replace function public.book_discussion(p_book uuid)
returns jsonb
language sql
stable security definer
set search_path to 'public'
as $function$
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
       'thread', (select jsonb_build_object('quote', left(t.quote, 300), 'replies', count(*))
                  from c join comment_threads t on t.id = c.thread_id
                  where btrim(t.quote) <> ''
                  group by t.id, t.quote
                  order by count(*) desc, t.id limit 1))));
$function$;
