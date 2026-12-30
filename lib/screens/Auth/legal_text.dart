/// The community rules and the privacy policy. This is the only place to edit
/// them: the app shows them from here, and the web pages the stores link to are
/// made from here with `dart run tool/build_legal_pages.dart`.
///
/// After a change people must agree to again, raise SafetyService.termsVersion.
library;

const kLegalUpdated = 'December 2026';

typedef LegalSection = ({String title, String body});

const kTermsIntro =
    'Deer Bookclub is for reading together and talking about books. These rules '
    'keep it kind. You need to agree to them to use the app.';

const List<LegalSection> kTerms = [
  (
    title: 'Who can use it',
    body: 'You need to be 16 or older. Keep your account to yourself, and give '
        'a real email address so you can get back in.',
  ),
  (
    title: 'What is not allowed',
    body: 'We have no tolerance for objectionable content or abusive people. '
        'Do not post, upload, or put in a name, picture or bio: harassment, '
        'bullying or threats; hate speech; sexual content or nudity; anything '
        'that sexualises or harms children; graphic violence; encouragement '
        'of self-harm; spam or scams; other people\'s private information; or '
        'anything illegal. Do not pretend to be someone else.',
  ),
  (
    title: 'Books and copyright',
    body: 'Only upload or share a book file, cover or picture if you have the '
        'right to share it, for example a free public domain book, or one '
        'whose author or publisher allows it. If your work was shared here '
        'without permission, contact us and we will remove it.',
  ),
  (
    title: 'What you post',
    body: 'What you write and upload stays yours. You let us store it and show '
        'it to the people in your bookclubs so the app can work.',
  ),
  (
    title: 'Reporting and blocking',
    body: 'You can report a comment, a person or a bookclub, and block a '
        'person, from the menu next to them. We review every report. We can '
        'remove content, bookclubs and accounts that break these rules, '
        'without warning when it is serious.',
  ),
  (
    title: 'The app itself',
    body: 'We work to keep Deer Bookclub running, but we can\'t promise it will '
        'never stop or lose something, so keep your own copy of your books. '
        'You can stop using it and delete your account at any time.',
  ),
];

const kPrivacyIntro =
    'This explains what Deer Bookclub collects, why, who can see it, and how to '
    'delete it.';

const List<LegalSection> kPrivacy = [
  (
    title: '1. What we collect',
    body: 'Your account: email address, username and password. The password is '
        'stored scrambled, so nobody can read it. If you sign in with Google or '
        'Apple there is no password: they send us your name and email '
        'address, and Google also a link to your picture.\n\n'
        'Your profile, if you fill it in: picture, bio, gender, reading '
        'interests, and your Goodreads link and imported books.\n\n'
        'Your bookclubs: the clubs you create or join, book files and covers '
        'you upload, comments, pictures, likes, ratings and votes.\n\n'
        'Your reading: your place in each book, reading time, reading days and '
        'streaks, and your time zone so days are counted correctly.\n\n'
        'Reports, blocks and messages you send us.\n\n'
        'How the app is doing: the days your account opened it. Also, without '
        'your name or account, a random number for each installed copy of the '
        'app, its version, whether it is on Android or an iPhone or iPad, and '
        'errors that happened in it. If you rate the app inside it, your '
        'stars and what you wrote.',
  ),
  (
    title: '2. Why we use it',
    body: 'To run your account and your bookclubs, show your progress, send you '
        'notifications and account emails, keep people safe, and answer you. '
        'We also count how many people keep using the app, and look at its '
        'errors to fix them. We don\'t sell your data. The app shows ads from '
        'Google, and those ads never get your name, email, comments or '
        'books.',
  ),
  (
    title: '3. What other people see',
    body: 'Anyone signed in can see your username, picture, bio, Goodreads '
        'link, the books you\'ve read and your public bookclubs. People in '
        'your bookclubs also see your comments, ratings and reading progress. '
        'Your email address is not shown on your profile.\n\n'
        'Pictures are stored at long, hard to guess web addresses. Someone who '
        'has the address of a picture can open it.',
  ),
  (
    title: '4. Companies that help us',
    body: 'Supabase stores the app\'s data and files. Resend delivers the '
        'messages you send us. GIPHY receives what you type when you search '
        'for GIFs. Open Library receives book titles and ISBNs to find covers '
        'and details. They, and any website whose picture link someone posts, '
        'also receive your internet address, as every website does. Apart '
        'from the ads below, we share data with others only when the law '
        'requires it.',
  ),
  (
    title: '5. Ads',
    body: 'Google AdMob shows an ad when you close a book. To choose, show and '
        'count ads and to stop fraud, Google and its advertising partners '
        'collect your phone\'s advertising ID, your internet address (which '
        'gives a rough location), how you use the ads and the app, and '
        'technical details such as crashes. Read how Google uses this at '
        'policies.google.com/technologies/partner-sites.\n\n'
        'Where the law asks for it, you choose first whether ads may be '
        'personal to you, and you can change that in Account Settings. On an '
        'iPhone, Apple also asks if the app may track you. On Android '
        'you can delete your advertising ID in the phone\'s settings.',
  ),
  (
    title: '6. How long we keep it',
    body: 'We keep your data while you have an account. The shared book file '
        'and its comments are removed 7 days after a bookclub finishes the '
        'book, and notifications after 30 days. Error reports are removed '
        'after 90 days, and the number of an installed copy a year after it '
        'was last used. Members can save their own '
        'copy of a finished book with its comments on their phone, and we '
        'can\'t remove those copies.',
  ),
  (
    title: '7. Deleting your data',
    body: 'Delete your account in Account Settings, or on our account deletion '
        'web page. This removes your profile, email, reading history, '
        'comments, uploaded files, your rating of the app, the days you '
        'opened it and the '
        'bookclubs you own. We keep the dates the account was made and '
        'deleted, with nothing that says whose it was. Star ratings you '
        'gave stay in a club\'s average without your name. We keep reports '
        'about broken rules, without your account attached.',
  ),
  (
    title: '8. Safety and children',
    body: 'Data is encrypted while it travels between your phone and our '
        'servers. Deer Bookclub is not for anyone under 16. If you think a '
        'child has an account, tell us and we will remove it.',
  ),
  (
    title: '9. Contact us',
    body: 'Write to us from Contact us in Account Settings, or at the email '
        'address on our page in the app store. If this policy changes in an '
        'important way, the app will tell you.',
  ),
];
