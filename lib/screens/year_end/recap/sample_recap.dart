import 'package:deer_bookclub_app/models/year_end.dart';

/// Made-up books and readers, to try the slideshow before a club has a full
/// year of its own. Only offered in debug builds.
YearEndRound sampleRound(YearEndRound round) {
  const titles = [
    ('Jane Eyre', 'Charlotte Brontë', 532, ['Classics', 'Romance']),
    ('The Night Circus', 'Erin Morgenstern', 387, ['Fantasy', 'Romance']),
    ('Circe', 'Madeline Miller', 393, ['Fantasy', 'Historical']),
    (
      'The Little Prince',
      'Antoine de Saint-Exupéry',
      96,
      ['Classics', 'Fantasy'],
    ),
    ('Normal People', 'Sally Rooney', 273, ['Romance']),
    ('Dune', 'Frank Herbert', 688, ['Science Fiction']),
    ('Pachinko', 'Min Jin Lee', 490, ['Historical']),
  ];
  // finished, DNF, unfinished, not started, days, stars, gap, comments
  const results = [
    [5, 0, 0, 0, 21, 4.6, 1, 84],
    [4, 0, 1, 0, 16, 4.2, 2, 51],
    [4, 1, 0, 0, 14, 4.0, 2, 62],
    [5, 0, 0, 0, 3, 4.4, 1, 27],
    [3, 0, 1, 1, 9, 2.8, 4, 84],
    [2, 2, 1, 0, 34, 3.1, 3, 40],
    [3, 0, 0, 2, 25, 3.9, 1, 18],
  ];
  const names = ['Layla', 'Noor', 'Omar', 'Sara', 'Yousef'];
  // finished, dnf, pages, first, last, days, streak, hours, pace, comments, stars
  const reading = [
    [7, 0, 2859, 4, 0, 201, 34, 61, 0.9, 121, 4.3],
    [7, 0, 2859, 2, 1, 140, 21, 48, 1.1, 88, 3.9],
    [4, 1, 1408, 1, 1, 77, 12, 20, 1.4, 96, 3.2],
    [5, 1, 1691, 0, 2, 118, 34, 45, 0.6, 54, 4.0],
    [3, 1, 1015, 0, 3, 52, 6, 17, 0.8, 7, 2.6],
  ];

  String book(int i) => 'sample-book-$i';
  String person(int i) => 'sample-reader-$i';
  Map question(String key, String title, String? quote, Map<int, int> votes) =>
      {
        'key': key,
        'title': title,
        'quote': quote,
        'votes': {for (final e in votes.entries) book(e.key): e.value},
      };
  final members = [
    for (final (i, n) in names.indexed)
      YearEndMember(id: person(i), name: n, avatar: 'pfp${i + 1}', voted: true),
  ];

  return YearEndRound(
    clubId: round.clubId,
    clubName: round.clubName,
    year: round.year,
    opensAt: round.opensAt,
    closesAt: round.closesAt,
    premiereAt: round.premiereAt,
    members: members,
    books: [
      for (final (i, t) in titles.indexed)
        YearEndBook(
          id: book(i),
          title: t.$1,
          author: t.$2,
          coverUrl: _cover(i),
        ),
    ],
    lastYear: {
      'books': [
        for (var i = 0; i < 5; i++)
          {
            'id': 'old-$i',
            'title': 'Last year',
            'tracked': true,
            'finished': 3,
            'dnf': 1,
            'unfinished': 1,
          },
      ],
      'members': [
        {'id': person(0), 'pages': 7420, 'seconds': 540000},
      ],
    },
    recap: {
      'books': [
        for (final (i, t) in titles.indexed)
          {
            'id': book(i),
            'title': t.$1,
            'author': t.$2,
            'cover_url': _cover(i),
            'pages': t.$3,
            'genres': t.$4,
            'tracked': true,
            'finished': results[i][0],
            'dnf': results[i][1],
            'unfinished': results[i][2],
            'not_started': results[i][3],
            'avg_days': results[i][4],
            'stars': results[i][5],
            'ratings': results[i][0],
            'star_gap': results[i][6],
            'comments': results[i][7],
            if (i == 5)
              'top_comments': [
                {
                  'user': person(2),
                  'body':
                      'I needed a map, a glossary and a nap to finish this chapter.',
                  'likes': 5,
                },
              ],
            if (i == 4)
              'thread': {
                'quote': 'It was culture as class performance.',
                'replies': 23,
              },
          },
      ],
      'members': [
        for (final (i, r) in reading.indexed)
          {
            'id': person(i),
            'finished': r[0],
            'dnf': r[1],
            'offered': 7,
            'pages': r[2],
            'first': r[3],
            'last': r[4],
            'days': r[5],
            'streak': r[6],
            'seconds': r[7] * 3600,
            'timed_seconds': r[7] * 3600,
            'timed_pages': r[8] * r[7] * 60,
            'sitting': i == 1 ? 0.46 : 0.2,
            'comments': r[9],
            'ratings': r[0],
            'stars': r[10],
          },
      ],
      'questions': [
        question('best_book', 'Best book of the year', null, {
          0: 3,
          3: 1,
          1: 1,
        }),
        question('best_romance', 'Best romance', null, {4: 2, 1: 2, 0: 1}),
        question('custom', 'Saddest book ever', null, {6: 4, 2: 1}),
      ],
    },
  );
}

String _cover(int i) => 'assets/bookcover${i == 0 ? '' : i + 1}.png';
