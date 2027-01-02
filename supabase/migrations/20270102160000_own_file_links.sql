-- A row can only point to its own files.
--
-- Book files, covers and pictures are saved in a folder named after the club
-- (or the person). Who may upload there was already checked, but not what the
-- rows in the tables point to. Someone running a club of their own could point
-- their book at another club's file, and then
--   * read that club's book file, or
--   * delete it, by deleting their own book or club: the server deletes the
--     files that the row points to. The same went for covers, club pictures,
--     stickers, comment pictures and profile pictures.
--
-- Links to other websites (Open Library covers, GIFs, Google pictures) are
-- still fine. The app already saves everything in the right folder, so nothing
-- changes for installed versions. Changes and deletes no rows; it stops with an
-- error, changing nothing, if an existing row breaks a rule.

-- The server cuts a link after the first '/object/public/<bucket>/', and takes
-- anything that doesn't start with 'http' as a path in the bucket.

alter table public.bookclub_books
  add constraint books_own_file check (
    epub_path is null
    or (starts_with(epub_path, bookclub_id || '/')
        and strpos(epub_path, '/object/public/') = 0)),
  add constraint books_own_cover check (
    cover_url is null or cover_url = ''
    or (starts_with(cover_url, 'http')
        and (strpos(cover_url, '/object/public/bookclub-book-covers/') = 0
             or starts_with(
               split_part(cover_url, '/object/public/bookclub-book-covers/', 2),
               bookclub_id || '/'))));

alter table public.bookclubs
  add constraint bookclubs_own_picture check (
    image_url is null or image_url = ''
    or (starts_with(image_url, 'http')
        and (strpos(image_url, '/object/public/bookclub-images/') = 0
             or starts_with(
               split_part(image_url, '/object/public/bookclub-images/', 2),
               id || '/'))));

alter table public.stickers
  add constraint stickers_own_file check (
    starts_with(path, bookclub_id || '/'));

-- <club>/<who uploaded it>/<file>. The club part must be a plain id, so that
-- nothing can hide in it. user_id is empty once an account is deleted, and the
-- picture is removed from the row in the same step.
alter table public.comments
  add constraint comments_own_picture check (
    media_url is null or media_url = ''
    or (starts_with(media_url, 'http')
        and (strpos(media_url, '/comment-media/') = 0
             or (split_part(media_url, '/comment-media/', 2)
                   ~ ('^[0-9a-f-]{36}/' || user_id || '/')
                 and split_part(media_url, '/comment-media/', 3) = ''))));

-- One of the app's own pictures (pfp1, pfp2, ...), or a link.
alter table public.profiles
  add constraint profiles_own_picture check (
    avatar_url is null or avatar_url = '' or avatar_url ~ '^pfp[0-9]+$'
    or (starts_with(avatar_url, 'http')
        and (strpos(avatar_url, '/object/public/avatars/') = 0
             or starts_with(
               split_part(avatar_url, '/object/public/avatars/', 2),
               id || '.'))));
