import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/models/book_progress.dart';

/// A book of one of my bookclubs, with my own progress in it.
class HomeClubBook {
  final Book book;
  final bool reading; // the club reads it now; otherwise the club finished it
  final String? completedAt;
  final BookProgress mine;
  final int finishedBy; // members who read it to the end

  const HomeClubBook({
    required this.book,
    required this.reading,
    this.completedAt,
    this.mine = BookProgress.none,
    this.finishedBy = 0,
  });

  /// Still mine to read: the club is on it, and I didn't finish or drop it.
  bool get toRead =>
      reading &&
      mine.status != ReadingStatus.finished &&
      mine.status != ReadingStatus.dnf;

  factory HomeClubBook.fromRow(Map r) {
    final mine = (r['mine'] as List?) ?? const [];
    return HomeClubBook(
      book: Book(
        path: '',
        title: (r['title'] as String?) ?? '',
        author: (r['author'] as String?) ?? '',
        id: r['id'] as String,
        bookclubId: r['bookclub_id'] as String,
        coverUrl: r['cover_url'] as String?,
        epubPath: (r['epub_path'] as String?) ?? '',
        chapterCount: r['chapter_count'] as int?,
        pageCount: r['page_count'] as int?,
        startedAt: r['created_at'] as String?,
      ),
      reading: r['status'] == 'reading',
      completedAt: r['completed_at'] as String?,
      mine: mine.isEmpty
          ? BookProgress.none
          : BookProgress.fromRow(mine.first as Map),
      finishedBy: _count(r['done']),
    );
  }
}

/// One of my bookclubs, as the homepage shows it.
class HomeClub {
  final String id;
  final String name;
  final String? imageUrl;
  final bool canManage; // owner or admin
  final int memberCount;
  final List<String> faceIds; // a few members, for their pictures
  final HomeClubBook? current;
  final List<HomeClubBook> finished; // last finished first

  const HomeClub({
    required this.id,
    required this.name,
    this.imageUrl,
    this.canManage = false,
    this.memberCount = 0,
    this.faceIds = const [],
    this.current,
    this.finished = const [],
  });

  /// From a row of MyClubsService's request. Null when the club is gone.
  static HomeClub? fromRow(Map row) {
    final c = row['bookclubs'] as Map?;
    if (c == null) return null;
    final books = [
      for (final b in (c['books'] as List?) ?? const [])
        HomeClubBook.fromRow(b as Map),
    ];
    final reading = books.where((b) => b.reading).toList()
      ..sort((a, b) =>
          (b.book.startedAt ?? '').compareTo(a.book.startedAt ?? ''));
    final finished = books.where((b) => !b.reading).toList()
      ..sort((a, b) => (b.completedAt ?? '').compareTo(a.completedAt ?? ''));
    return HomeClub(
      id: c['id'] as String,
      name: (c['name'] as String?) ?? '',
      imageUrl: c['image_url'] as String?,
      canManage: row['role'] == 'owner' || row['role'] == 'admin',
      memberCount: _count(c['people']),
      faceIds: [
        for (final f in (c['faces'] as List?) ?? const [])
          (f as Map)['user_id'] as String,
      ],
      current: reading.firstOrNull,
      finished: finished,
    );
  }
}

/// Supabase answers a count as [{count: 3}].
int _count(dynamic v) =>
    v is List && v.isNotEmpty ? ((v.first as Map)['count'] as num).toInt() : 0;
