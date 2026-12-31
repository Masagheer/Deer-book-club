import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/services/format_date.dart';

/// A few accounts may share any document with the bookclubs they run, so
/// members don't need their own copy. Whoever runs the app picks them; the
/// server checks every use.
class SharePass {
  final bool on;

  /// Null = until it is turned off. The first moment it no longer works, so
  /// the start of the day after [lastDay].
  final DateTime? endsAt;
  const SharePass(this.on, [this.endsAt]);
  static const none = SharePass(false);

  bool get ended => on && endsAt != null && !endsAt!.isAfter(DateTime.now());
  bool get works => on && !ended;

  DateTime? get lastDay {
    final last = endsAt?.toLocal().subtract(const Duration(seconds: 1));
    return last == null ? null : DateTime(last.year, last.month, last.day);
  }

  static DateTime endOf(DateTime day) =>
      DateTime(day.year, day.month, day.day + 1);

  /// "Until 5 Jan", or "Until 5 Jan 2028" when that isn't this year.
  String get line {
    if (!on) return 'Off';
    final day = lastDay;
    if (day == null) return 'On, no end date';
    final year = day.year == DateTime.now().year ? '' : ' ${day.year}';
    return '${ended ? 'Ended' : 'Until'} ${formatDate('$day')}$year';
  }

  static DateTime? _date(Object? v) =>
      v == null ? null : DateTime.parse(v as String);

  /// Mine. Nobody is stopped from adding a book when this can't be loaded.
  static Future<SharePass> mine() async {
    try {
      final j = await Supabase.instance.client.rpc('my_share_pass');
      if (j is! Map) return none;
      return SharePass(j['on'] == true, _date(j['ends_at']));
    } catch (e) {
      debugPrint('SHARE PASS ERROR: $e');
      return none;
    }
  }

  /// The server's answer when a pass ended before it was used.
  static bool isMissing(Object error) =>
      error is PostgrestException && error.message.contains('no share pass');

  static const missingNote =
      'You can\'t share any document any more. Choose again how members get it.';
}

class SharePassPerson {
  final String id;
  final String username;
  final String? avatarUrl;
  final SharePass pass;
  final int runs; // bookclubs they can add books to
  const SharePassPerson(
      this.id, this.username, this.avatarUrl, this.pass, this.runs);

  /// Everyone with a pass, or anyone whose username has [query] in it.
  static Future<List<SharePassPerson>> find([String query = '']) async {
    final rows = await Supabase.instance.client
        .rpc('share_pass_people', params: {'p_query': query}) as List;
    return [
      for (final r in rows.cast<Map>())
        SharePassPerson(
          r['id'] as String,
          (r['username'] as String?) ?? 'Unknown',
          r['avatar_url'] as String?,
          SharePass(r['has_pass'] == true, SharePass._date(r['ends_at'])),
          (r['runs'] as num?)?.toInt() ?? 0,
        ),
    ];
  }

  Future<void> save(SharePass pass) =>
      Supabase.instance.client.rpc('set_share_pass', params: {
        'p_user': id,
        'p_on': pass.on,
        'p_ends_at': pass.endsAt?.toUtc().toIso8601String(),
      });
}
