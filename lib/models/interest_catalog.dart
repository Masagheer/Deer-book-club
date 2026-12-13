/// Static list of reading interests (genres, tropes, vibes) for onboarding.
/// Stored in profiles.interests as stable ids (slugs), never as labels, so
/// you can rename a label later without breaking saved data.
class Interest {
  final String id;
  final String label;
  Interest(this.label) : id = _slug(label);

  static String _slug(String s) => s
      .toLowerCase()
      .replaceAll('&', ' ')
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
}

class InterestSection {
  final String title;
  final List<Interest> items;
  InterestSection(this.title, this.items);
}

class InterestCatalog {
  InterestCatalog._();

  /// Shown on the page itself.
  static final List<Interest> popular = [
    Interest('Cozy mystery'),
    Interest('Romance'),
    Interest('Fantasy'),
    Interest('Thriller'),
    Interest('Slow burn'),
    Interest('Sci-fi'),
    Interest('Classics'),
    Interest('Horror'),
    Interest('Historical'),
    Interest('Romantasy'),
    Interest('Literary fiction'),
    Interest('Non-fiction'),
    Interest('Manga'),
    Interest('Poetry'),
    Interest('Found family'),
    Interest('Enemies to lovers'),
  ];

  /// Shown in the "More" overlay.
  static final List<InterestSection> more = [
    InterestSection('More genres', [
      Interest('Young adult'),
      Interest('Dystopian'),
      Interest('Mystery'),
      Interest('Crime'),
      Interest('Gothic'),
      Interest('Paranormal'),
      Interest('Urban fantasy'),
      Interest('Epic fantasy'),
      Interest('Cozy fantasy'),
      Interest('Space opera'),
      Interest('Magical realism'),
      Interest('Contemporary'),
      Interest('Rom-com'),
      Interest('Memoir'),
      Interest('Biography'),
      Interest('Self-help'),
      Interest('Graphic novels'),
      Interest('Fairy-tale retellings'),
      Interest('Mythology'),
      Interest('Short stories'),
    ]),
    InterestSection('Romance tropes', [
      Interest('Fake dating'),
      Interest('Friends to lovers'),
      Interest('Grumpy x sunshine'),
      Interest('Forced proximity'),
      Interest('Second chance'),
      Interest('Love triangle'),
      Interest('Forbidden love'),
      Interest('Marriage of convenience'),
      Interest('Only one bed'),
      Interest('Opposites attract'),
      Interest('Fated mates'),
    ]),
    InterestSection('Story tropes', [
      Interest('Chosen one'),
      Interest('Morally grey'),
      Interest('Anti-hero'),
      Interest('Unreliable narrator'),
      Interest('Plot twist'),
      Interest('Heist'),
      Interest('Quest'),
      Interest('Time travel'),
      Interest('Reincarnation'),
      Interest('Locked room'),
      Interest('Revenge'),
      Interest('Redemption arc'),
      Interest('Coming of age'),
      Interest('Magic school'),
      Interest('Court intrigue'),
      Interest('Dark academia'),
    ]),
    InterestSection('Vibes', [
      Interest('Cozy'),
      Interest('Dark & twisty'),
      Interest('Feel-good'),
      Interest('Heartbreaking'),
      Interest('Funny'),
      Interest('Atmospheric'),
      Interest('Fast-paced'),
      Interest('Character-driven'),
      Interest('Spooky'),
      Interest('Wholesome'),
      Interest('Epic & sweeping'),
      Interest('Thought-provoking'),
    ]),
  ];

  static final Map<String, Interest> byId = {
    for (final i in popular) i.id: i,
    for (final s in more)
      for (final i in s.items) i.id: i,
  };

  static bool isPopular(String id) => popular.any((i) => i.id == id);
}