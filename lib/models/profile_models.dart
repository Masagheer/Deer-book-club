/// Small plain classes for the profile page. Each one can turn itself into a
/// Map and back, so a whole profile can be saved on the phone and shown
/// instantly the next time it is opened.

class ProfileBook {
  final String title;
  final String author;
  final String? coverUrl;
  final double? rating;
  final String? dateRead; // 'YYYY-MM-DD'
  final int? pages;
  final String? clubNames; // the bookclubs they read it with

  const ProfileBook({
    required this.title,
    required this.author,
    this.coverUrl,
    this.rating,
    this.dateRead,
    this.pages,
    this.clubNames,
  });

  factory ProfileBook.fromMap(Map<String, dynamic> m) => ProfileBook(
        title: (m['title'] as String?) ?? '',
        author: (m['author'] as String?) ?? '',
        coverUrl: m['cover_url'] as String?,
        rating: (m['rating'] as num?)?.toDouble(),
        dateRead: m['date_read'] as String?,
        pages: (m['pages'] as num?)?.toInt(),
        clubNames: m['club_names'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'author': author,
        'cover_url': coverUrl,
        'rating': rating,
        'date_read': dateRead,
        'pages': pages,
        'club_names': clubNames,
      };
}

class ReadingBook {
  final String bookId;
  final String title;
  final String author;
  final String? coverUrl;
  final double progress; // 0..1
  final String clubId;
  final String clubName;

  const ReadingBook({
    required this.bookId,
    required this.title,
    required this.author,
    this.coverUrl,
    required this.progress,
    required this.clubId,
    required this.clubName,
  });

  factory ReadingBook.fromMap(Map<String, dynamic> m) => ReadingBook(
        bookId: '${m['book_id']}',
        title: (m['title'] as String?) ?? '',
        author: (m['author'] as String?) ?? '',
        coverUrl: m['cover_url'] as String?,
        progress: ((m['progress'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0),
        clubId: '${m['bookclub_id']}',
        clubName: (m['bookclub_name'] as String?) ?? '',
      );

  Map<String, dynamic> toMap() => {
        'book_id': bookId,
        'title': title,
        'author': author,
        'cover_url': coverUrl,
        'progress': progress,
        'bookclub_id': clubId,
        'bookclub_name': clubName,
      };
}

class ProfileClub {
  final String id;
  final String name;
  final String? imageUrl;
  final int? members;
  final String? role; // owner | admin | member

  /// What the club is reading now. null = nothing.
  final String? bookTitle;
  final String? bookCoverUrl;

  /// How far this person is in it, 0..1. null = they stopped reading it.
  final double? bookProgress;
  final bool bookFinished;

  const ProfileClub({
    required this.id,
    required this.name,
    this.imageUrl,
    this.members,
    this.role,
    this.bookTitle,
    this.bookCoverUrl,
    this.bookProgress,
    this.bookFinished = false,
  });

  factory ProfileClub.fromMap(Map<String, dynamic> m) => ProfileClub(
        id: '${m['id']}',
        name: (m['name'] as String?) ?? 'Unnamed',
        imageUrl: m['image_url'] as String?,
        members: (m['member_count'] as num?)?.toInt(),
        role: m['role'] as String?,
        bookTitle: m['book_title'] as String?,
        bookCoverUrl: m['book_cover_url'] as String?,
        bookProgress:
            (m['book_progress'] as num?)?.toDouble().clamp(0.0, 1.0).toDouble(),
        bookFinished: m['book_finished'] == true,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'image_url': imageUrl,
        'member_count': members,
        'role': role,
        'book_title': bookTitle,
        'book_cover_url': bookCoverUrl,
        'book_progress': bookProgress,
        'book_finished': bookFinished,
      };
}
