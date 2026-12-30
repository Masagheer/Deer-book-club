// Writes the web pages that Google Play and the App Store link to, from the
// same text the app shows. Run after editing legal_text.dart:
//
//   dart run tool/build_legal_pages.dart you@example.com
//
// The address is printed on the pages, because the stores ask for a public way
// to reach you. Leave it out to keep the one already on them.
import 'dart:io';

import 'package:deer_bookclub_app/screens/Auth/legal_text.dart';

const _supabaseUrl = 'https://jilzlknrrtipfxkxijqg.supabase.co';
// The publishable key, the same one that ships inside the app.
const _supabaseKey = 'sb_publishable_XRAqMRYvKgltMmPy9qZHxA_UzpdWsz0';

void main(List<String> args) {
  final email = args.isNotEmpty ? args.first : _currentEmail();
  if (email == null || !email.contains('@')) {
    stderr.writeln('Add your public support email, for example:\n'
        '  dart run tool/build_legal_pages.dart you@example.com');
    exit(1);
  }
  final contact = '<p>Email: <a href="mailto:$email">$email</a></p>';

  _write('privacy', 'Privacy Policy', '''
<p class="date">Last updated: $kLegalUpdated</p>
<p>${_esc(kPrivacyIntro)}</p>
${_sections(kPrivacy)}
$contact
<p><a href="delete-account.html">Delete your account</a></p>''');

  _write('terms', 'Community Rules', '''
<p class="date">Last updated: $kLegalUpdated</p>
<p>${_esc(kTermsIntro)}</p>
${_sections(kTerms)}
<h2>Contact</h2>
$contact''');

  _write('delete-account', 'Delete your account', _deletePage(email));

  _write('index', 'Deer Bookclub', '''
<p>Read together, discuss as you go.</p>
<p><a href="privacy.html">Privacy Policy</a></p>
<p><a href="terms.html">Community Rules</a></p>
<p><a href="delete-account.html">Delete your account</a></p>
$contact''');
}

String? _currentEmail() {
  final page = File('docs/privacy.html');
  if (!page.existsSync()) return null;
  return RegExp('mailto:([^"]+)"').firstMatch(page.readAsStringSync())?[1];
}

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

String _sections(List<LegalSection> sections) => [
      for (final s in sections) ...[
        '<h2>${_esc(s.title)}</h2>',
        for (final p in s.body.split('\n\n')) '<p>${_esc(p)}</p>',
      ],
    ].join('\n');

String _deletePage(String email) => '''
<p>This deletes your Deer Bookclub account and its data for good. You don't need
the app.</p>
<h2>What is deleted</h2>
<p>Your profile, email address, reading history, comments, uploaded files, and
every bookclub you own, for all its members, with its books and comments. Star
ratings you gave stay in a club's average without your name. Reports about broken
rules are kept without your account attached.</p>
<h2>Delete it now</h2>
<form id="form">
  <label>Email <input id="email" type="email" autocomplete="email" required></label>
  <label>Password <input id="password" type="password" autocomplete="current-password" required></label>
  <label class="check"><input id="sure" type="checkbox" required>
    <span>I understand that this can't be undone.</span></label>
  <button id="button">Delete my account</button>
  <p id="result" role="status"></p>
</form>
<h2>Forgot your password, or something went wrong?</h2>
<p>Write to <a href="mailto:$email?subject=Delete%20my%20account">$email</a> from
the email address of your account and ask us to delete it.</p>
<script>
const url = '$_supabaseUrl', key = '$_supabaseKey';
const \$ = (id) => document.getElementById(id);
\$('form').addEventListener('submit', async (event) => {
  event.preventDefault();
  const say = (text) => { \$('result').textContent = text; };
  \$('button').disabled = true;
  say('Deleting...');
  try {
    const signIn = await fetch(url + '/auth/v1/token?grant_type=password', {
      method: 'POST',
      headers: { apikey: key, 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: \$('email').value.trim(), password: \$('password').value }),
    });
    const session = await signIn.json();
    if (!signIn.ok) {
      say(signIn.status === 400 ? 'That email and password don\\'t match an account.'
                                : 'Something went wrong. Please try again in a minute.');
      return;
    }
    const removed = await fetch(url + '/functions/v1/delete-account', {
      method: 'POST',
      headers: { apikey: key, Authorization: 'Bearer ' + session.access_token },
    });
    if (!removed.ok) throw new Error('status ' + removed.status);
    \$('form').reset();
    say('Your account was deleted.');
  } catch (error) {
    say('Something went wrong, and your account may not be deleted. Please try again, or email us.');
  } finally {
    \$('button').disabled = false;
  }
});
</script>''';

void _write(String name, String title, String body) {
  File('docs/$name.html')
    ..createSync(recursive: true)
    ..writeAsStringSync('''
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${title == 'Deer Bookclub' ? title : '$title - Deer Bookclub'}</title>
<style>
body { margin: 0; background: #fffaf6; color: #2b1d22;
  font: 17px/1.6 Figtree, system-ui, -apple-system, "Segoe UI", sans-serif; }
main { max-width: 640px; margin: 0 auto; padding: 40px 22px 80px; }
.brand { color: #c52c4f; font-weight: 700; text-decoration: none; }
h1, h2 { font-family: "Bree Serif", Georgia, serif; line-height: 1.2; }
h1 { font-size: 34px; margin: 18px 0 10px; }
h2 { font-size: 21px; margin: 34px 0 6px; }
p { margin: 0 0 12px; }
a { color: #c52c4f; }
.date { color: #6f6166; font-size: 15px; }
label { display: block; margin: 0 0 14px; font-weight: 600; }
label.check { display: flex; gap: 10px; align-items: flex-start; font-weight: 400; }
input:not([type=checkbox]) { display: block; box-sizing: border-box; width: 100%;
  margin-top: 5px; padding: 12px; font: inherit; border: 1px solid #cfc5c8;
  border-radius: 10px; background: #fff; color: inherit; }
input[type=checkbox] { width: 20px; height: 20px; margin: 3px 0 0; }
button { width: 100%; padding: 14px; font: inherit; font-weight: 700; color: #fff;
  background: #c52c4f; border: 0; border-radius: 10px; cursor: pointer; }
button:disabled { opacity: .6; }
#result { margin-top: 14px; font-weight: 600; }
</style>
</head>
<body>
<main>
<a class="brand" href="index.html">Deer Bookclub</a>
<h1>$title</h1>
$body
</main>
</body>
</html>
''');
  stdout.writeln('docs/$name.html');
}
