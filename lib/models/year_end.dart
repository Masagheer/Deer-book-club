/// One club's year-end round: when it runs, what is voted on and who voted.
/// Built from the `yearend_state` database function.
enum YearEndPhase {
  soon, // voting hasn't opened
  open, // vote now
  voted, // I voted, others still can
  counting, // voting closed, the premiere is next
  live, // the premiere just started
  replay, // watch it any time
}

class YearEndBook {
  final String id;
  final String title;
  final String author;
  final String? coverUrl;
  final bool needsDetails; // no page count or genres yet

  const YearEndBook({
    required this.id,
    required this.title,
    this.author = '',
    this.coverUrl,
    this.needsDetails = false,
  });

  factory YearEndBook.fromJson(Map j) => YearEndBook(
    id: j['id'] as String,
    title: (j['title'] as String?) ?? 'Untitled',
    author: (j['author'] as String?) ?? '',
    coverUrl: j['cover_url'] as String?,
    needsDetails: j['needs_details'] == true,
  );
}

class YearEndQuestion {
  final String? id; // null until it is saved
  final String? key; // null = written by the club
  final String title;
  final String? quote;
  final bool enabled;

  const YearEndQuestion({
    this.id,
    this.key,
    required this.title,
    this.quote,
    this.enabled = true,
  });

  bool get custom => key == null;

  factory YearEndQuestion.fromJson(Map j) => YearEndQuestion(
    id: j['id'] as String?,
    key: j['key'] as String?,
    title: j['title'] as String,
    quote: j['quote'] as String?,
    enabled: j['enabled'] != false,
  );

  YearEndQuestion withEnabled(bool on) => YearEndQuestion(
    id: id,
    key: key,
    title: title,
    quote: quote,
    enabled: on,
  );
}

class YearEndMember {
  final String id;
  final String name;
  final String? avatar;
  final bool voted;

  const YearEndMember({
    required this.id,
    required this.name,
    this.avatar,
    this.voted = false,
  });

  factory YearEndMember.fromJson(Map j) => YearEndMember(
    id: j['id'] as String,
    name: (j['name'] as String?) ?? 'Reader',
    avatar: j['avatar'] as String?,
    voted: j['voted'] == true,
  );
}

class YearEndRound {
  static const liveFor = Duration(hours: 2);

  final String clubId;
  final String clubName;
  final int year;
  final bool isAdmin;
  final bool submitted;
  final bool closed; // by hand; only admins still get the round
  final bool anytime; // testing: not only in December
  final DateTime opensAt;
  final DateTime closesAt;
  final DateTime premiereAt;
  final Duration clockOffset; // server clock minus this phone's clock
  final List<YearEndBook> books;
  final List<YearEndQuestion> allQuestions; // admins also get the disabled ones
  final List<YearEndMember> members;
  final List<YearEndMember> former; // in the recap, but left the club
  final Map<String, dynamic>? recap; // only from the premiere on
  final Map<String, dynamic>? lastYear;

  const YearEndRound({
    required this.clubId,
    required this.clubName,
    required this.year,
    this.isAdmin = false,
    this.submitted = false,
    this.closed = false,
    this.anytime = false,
    required this.opensAt,
    required this.closesAt,
    required this.premiereAt,
    this.clockOffset = Duration.zero,
    this.books = const [],
    this.allQuestions = const [],
    this.members = const [],
    this.former = const [],
    this.recap,
    this.lastYear,
  });

  factory YearEndRound.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(String key, T Function(Map) make) => [
      for (final x in (j[key] as List?) ?? const []) make(x as Map),
    ];
    Map<String, dynamic>? map(String key) =>
        j[key] == null ? null : Map<String, dynamic>.from(j[key] as Map);
    DateTime time(String key) => DateTime.parse(j[key] as String).toLocal();

    return YearEndRound(
      clubId: j['club_id'] as String,
      clubName: j['club_name'] as String,
      year: j['year'] as int,
      isAdmin: j['is_admin'] == true,
      submitted: j['submitted'] == true,
      closed: j['closed'] == true,
      anytime: j['anytime'] == true,
      opensAt: time('opens_at'),
      closesAt: time('closes_at'),
      premiereAt: time('premiere_at'),
      clockOffset: time('now').difference(DateTime.now()),
      books: list('books', YearEndBook.fromJson),
      allQuestions: list('questions', YearEndQuestion.fromJson),
      members: list('members', YearEndMember.fromJson),
      former: list('former', YearEndMember.fromJson),
      recap: map('recap'),
      lastYear: map('last_year'),
    );
  }

  /// The server's time, so a phone with a wrong clock still counts down right.
  DateTime get now => DateTime.now().add(clockOffset);

  List<YearEndQuestion> get questions => [
    for (final q in allQuestions)
      if (q.enabled) q,
  ];
  int get votedCount => members.where((m) => m.voted).length;

  YearEndPhase get phase {
    final t = now;
    if (!t.isBefore(premiereAt)) {
      return t.isBefore(premiereAt.add(liveFor))
          ? YearEndPhase.live
          : YearEndPhase.replay;
    }
    if (!t.isBefore(closesAt)) return YearEndPhase.counting;
    if (t.isBefore(opensAt)) return YearEndPhase.soon;
    return submitted ? YearEndPhase.voted : YearEndPhase.open;
  }

  /// When the phase changes next, or null once it is a replay.
  DateTime? get nextChange => switch (phase) {
    YearEndPhase.soon => opensAt,
    YearEndPhase.open || YearEndPhase.voted => closesAt,
    YearEndPhase.counting => premiereAt,
    YearEndPhase.live => premiereAt.add(liveFor),
    YearEndPhase.replay => null,
  };
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// 'Dec 30 at 8:00 PM', on this phone's clock.
String yearEndWhen(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${_months[t.month - 1]} ${t.day} at $h:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// '1 day, 23 hours', then '4 min 05 sec' when it gets close.
String yearEndCountdown(Duration d) {
  String n(int v, String unit) => '$v $unit${v == 1 ? '' : 's'}';
  if (d.isNegative) d = Duration.zero;
  if (d.inDays > 0)
    return '${n(d.inDays, 'day')}, ${n(d.inHours % 24, 'hour')}';
  if (d.inHours > 0) return '${n(d.inHours, 'hour')}, ${d.inMinutes % 60} min';
  if (d.inMinutes > 0) {
    return '${d.inMinutes} min ${(d.inSeconds % 60).toString().padLeft(2, '0')} sec';
  }
  return n(d.inSeconds, 'second');
}
