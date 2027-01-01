import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Where a member of the bookclub is in the book.
class ReaderPlace {
  final String id;
  final String name;
  final String? avatar;
  final double progress; // 0..1, in the club's text
  final bool finished;
  final bool mine;

  const ReaderPlace({
    required this.id,
    required this.name,
    required this.avatar,
    required this.progress,
    required this.finished,
    required this.mine,
  });
}

/// A [ReaderPlace] on this phone's pages. [page] is null before they start.
typedef PlacedReader = ({ReaderPlace who, int? page, double part});

class ClubPlaces {
  final List<ReaderPlace> everyone;
  final bool showMe; // "Show friends where I am"
  const ClubPlaces(this.everyone, this.showMe);

  static SupabaseClient get _db => Supabase.instance.client;

  /// Null when it can't be loaded; the reader then looks as it would alone.
  static Future<ClubPlaces?> load(String bookId) async {
    try {
      final me = _db.auth.currentUser?.id;
      final rows =
          await _db
                  .rpc('club_places', params: {'p_book': bookId})
                  .timeout(const Duration(seconds: 8))
              as List;
      var showMe = true;
      final list = <ReaderPlace>[];
      for (final row in rows) {
        final m = row as Map;
        final mine = m['user_id'] == me;
        if (mine) showMe = m['show_place'] != false;
        list.add(
          ReaderPlace(
            id: m['user_id'] as String,
            name: (m['username'] as String?) ?? 'Reader',
            avatar: m['avatar_url'] as String?,
            progress: (m['progress'] as num?)?.toDouble() ?? 0,
            finished: m['finished'] == true,
            mine: mine,
          ),
        );
      }
      // without my own row I'm not in this club (any more)
      return list.any((p) => p.mine) ? ClubPlaces(list, showMe) : null;
    } catch (e) {
      debugPrint('CLUB PLACES ERROR: $e');
      return null;
    }
  }

  static Future<void> setShowMe(String clubId, bool on) =>
      _db.rpc('set_show_place', params: {'p_club': clubId, 'p_on': on});
}
