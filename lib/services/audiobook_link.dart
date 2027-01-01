import 'package:url_launcher/url_launcher.dart';

/// The website where members can listen to the club's current book.
class AudiobookLink {
  static const maxLength = 500;

  static const _sites = {
    'spotify.com': 'Spotify',
    'spotify.link': 'Spotify',
    'youtube.com': 'YouTube',
    'youtu.be': 'YouTube',
    'librivox.org': 'LibriVox',
    'archive.org': 'Internet Archive',
    'books.apple.com': 'Apple Books',
    'play.google.com': 'Google Play',
    'libro.fm': 'Libro.fm',
    'libbyapp.com': 'Libby',
    'overdrive.com': 'Libby',
    'hoopladigital.com': 'Hoopla',
    'storytel.com': 'Storytel',
    'everand.com': 'Everand',
    'scribd.com': 'Scribd',
    'kobo.com': 'Kobo',
    'audiobooks.com': 'Audiobooks.com',
    'soundcloud.com': 'SoundCloud',
  };

  // a country's own address, like audible.co.uk
  static final _audible =
      RegExp(r'(^|\.)audible\.(com|ca|de|fr|it|es|in|co\.uk|co\.jp|com\.au|com\.br)$');

  /// A clean http or https address, or null when [input] isn't one.
  static String? normalize(String input) {
    var t = input.trim();
    if (t.isEmpty || t.contains(RegExp(r'\s'))) return null;
    if (!t.contains('://')) t = 'https://$t';
    final uri = Uri.tryParse(t);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      return null;
    }
    if (!RegExp(r'[^.]\.[^.]').hasMatch(uri.host)) return null;
    final clean = uri.toString();
    return clean.length > maxLength ? null : clean;
  }

  /// "Spotify", or the site's own address when it isn't a known one.
  static String siteName(String url) {
    final host = (Uri.tryParse(url)?.host ?? '').toLowerCase();
    if (_audible.hasMatch(host)) return 'Audible';
    for (final MapEntry(key: site, value: name) in _sites.entries) {
      if (host == site || host.endsWith('.$site')) return name;
    }
    return host.replaceFirst(RegExp(r'^www\.'), '');
  }

  /// Opens the site outside the app. False when that didn't work.
  static Future<bool> open(String url) async {
    final clean = normalize(url);
    if (clean == null) return false;
    try {
      return await launchUrl(Uri.parse(clean),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
