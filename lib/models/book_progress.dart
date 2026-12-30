/// Where someone is with the bookclub's current book.
enum ReadingStatus { finished, reading, notStarted, dnf }

class BookProgress {
  final double value; // 0 to 1
  final DateTime? finishedAt;
  final bool dnf;
  const BookProgress({this.value = 0, this.finishedAt, this.dnf = false});

  /// Someone without a row never opened the book.
  static const none = BookProgress();

  factory BookProgress.fromRow(Map r) => BookProgress(
        value: (r['progress'] as num?)?.toDouble() ?? 0,
        finishedAt: DateTime.tryParse((r['finished_at'] as String?) ?? '')
            ?.toLocal(),
        dnf: r['dnf_at'] != null,
      );

  ReadingStatus get status => finishedAt != null
      ? ReadingStatus.finished
      : dnf
          ? ReadingStatus.dnf
          : value > 0
              ? ReadingStatus.reading
              : ReadingStatus.notStarted;

  /// Finished first, then the furthest along, then who hasn't started, and
  /// who doesn't want to read it last.
  static int compare(BookProgress a, BookProgress b) {
    final byStatus = a.status.index.compareTo(b.status.index);
    return byStatus != 0 ? byStatus : b.value.compareTo(a.value);
  }

  /// "1 finished, 2 reading, 1 not started, 1 not reading it"
  static String summary(Iterable<BookProgress> all) => [
        for (final (status, label) in const [
          (ReadingStatus.finished, 'finished'),
          (ReadingStatus.reading, 'reading'),
          (ReadingStatus.notStarted, 'not started'),
          (ReadingStatus.dnf, 'DNF'),
        ])
          if (all.where((p) => p.status == status).length case final n
              when n > 0)
            '$n $label',
      ].join(', ');
}
