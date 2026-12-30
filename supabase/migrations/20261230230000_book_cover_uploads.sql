-- Any signed-in user could upload pictures to the book covers of any bookclub.
-- The rule "bookclub admins can upload book covers" already lets a club's owner
-- and admins do it, so the wider rule goes.
drop policy if exists "Authenticated users can upload bookclub covers" on storage.objects;
