import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/services/safety_service.dart';
import 'package:deer_bookclub_app/models/year_end.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/open_library_service.dart';

/// Testing: may owners and admins open voting and the recap in any month? One
/// switch for the whole app.
class YearEndAnytime {
  final bool on;
  final bool canChange;
  const YearEndAnytime(this.on, this.canChange);

  static Future<YearEndAnytime> load() async {
    final j =
        await Supabase.instance.client.rpc('yearend_anytime_setting') as Map;
    return YearEndAnytime(j['on'] == true, j['can_change'] == true);
  }

  static Future<void> set(bool on) => Supabase.instance.client
      .rpc('set_yearend_anytime', params: {'p_on': on});
}

/// Year-end voting: loading a round, voting, and the owner's setup.
class YearEndService {
  YearEndService._();
  static SupabaseClient get _db => Supabase.instance.client;
  static String get _uid => _db.auth.currentUser?.id ?? 'guest';

  /// Goes up whenever a vote or the setup is saved, so the cards reload.
  static final changes = ValueNotifier<int>(0);

  /// Null outside the season (December, and January for the replay), unless
  /// [YearEndAnytime] is on.
  static Future<YearEndRound?> load(String clubId) async {
    final res = await _db
        .rpc('yearend_state', params: {'p_club': clubId})
        .timeout(const Duration(seconds: 12));
    if (res is! Map) return null;
    final round = YearEndRound.fromJson(Map<String, dynamic>.from(res));
    fillDetails(round.books);
    return round;
  }

  /// Every club of mine that has a finished book to vote on.
  static Future<List<YearEndRound>> mine() async {
    final res = await _db.rpc('my_yearend_rounds');
    return [
      for (final r in (res as List?) ?? const [])
        YearEndRound.fromJson(Map<String, dynamic>.from(r as Map)),
    ];
  }

  /// [votes]: question id -> book id. Final once it is in.
  static Future<void> submit(
    YearEndRound round,
    Map<String, String> votes,
  ) async {
    await _db.rpc(
      'yearend_submit',
      params: {'p_club': round.clubId, 'p_votes': votes},
    );
    changes.value++;
    await saveDraft(round, const {});
  }

  /// Leave out what should stay as it is.
  static Future<void> saveSetup(
    String clubId, {
    DateTime? opens,
    DateTime? closes,
    DateTime? premiere,
    List<YearEndQuestion>? questions,
  }) async {
    await _db.rpc(
      'yearend_save_setup',
      params: {
        'p_club': clubId,
        'p_opens': opens?.toUtc().toIso8601String(),
        'p_closes': closes?.toUtc().toIso8601String(),
        'p_premiere': premiere?.toUtc().toIso8601String(),
        'p_questions': questions == null
            ? null
            : [
                for (final q in questions)
                  {'id': q.id, 'title': q.title, 'enabled': q.enabled},
              ],
      },
    );
    changes.value++;
  }

  static Future<void> restart(String clubId) async {
    await _db.rpc('yearend_restart', params: {'p_club': clubId});
    changes.value++;
  }

  /// Ends the voting and hides everything from members, the recap too.
  static Future<void> close(String clubId) async {
    await _db.rpc('yearend_close', params: {'p_club': clubId});
    changes.value++;
  }

  /// A sentence for the reader about why the server said no.
  static String explain(Object error) {
    final m = error is PostgrestException ? error.message : '';
    return switch (m) {
      'voting_closed' => 'Voting just closed.',
      'voting_not_open' => 'Voting is not open yet.',
      'already_voted' => 'You already voted.',
      'ballot_changed' =>
        'An admin changed the ballot. Go back and open it again.',
      'voting_started' =>
        'Someone already voted, so the questions can\'t change now.',
      'bad_schedule' =>
        'Voting has to open, then close, then premiere. Try earlier dates.',
      'blocked_words' => SafetyService.blockedWordsMessage,
      'bad_questions' => 'Pick between 1 and 10 questions.',
      'not_in_season' => 'Year-end voting starts in December.',
      _ => 'Could not save. Check your connection and try again.',
    };
  }

  // ───────────── picks that aren't submitted yet ─────────────

  static String _draftKey(YearEndRound r) =>
      'yearend_draft_${_uid}_${r.clubId}_${r.year}';

  /// Only picks that still match a question and a book on the ballot.
  static Future<Map<String, String>> loadDraft(YearEndRound r) async {
    final raw = (await SharedPreferences.getInstance()).getString(_draftKey(r));
    if (raw == null) return {};
    final questions = {for (final q in r.questions) q.id};
    final books = {for (final b in r.books) b.id};
    return {
      for (final e in (jsonDecode(raw) as Map).entries)
        if (questions.contains(e.key) && books.contains(e.value))
          e.key as String: e.value as String,
    };
  }

  static Future<void> saveDraft(
    YearEndRound r,
    Map<String, String> votes,
  ) async {
    final p = await SharedPreferences.getInstance();
    votes.isEmpty
        ? await p.remove(_draftKey(r))
        : await p.setString(_draftKey(r), jsonEncode(votes));
  }

  // ───────────── where I stopped in the recap ─────────────

  static String _placeKey(YearEndRound r) =>
      'yearend_place_${_uid}_${r.clubId}_${r.year}';

  /// The slide I was on when I left, 0 if I haven't started. A new premiere
  /// starts from the beginning.
  static Future<int> loadPlace(YearEndRound r) async {
    final saved = (await SharedPreferences.getInstance())
        .getString(_placeKey(r))
        ?.split(' ');
    if (saved == null || saved.first != _premiere(r)) return 0;
    return int.parse(saved.last);
  }

  static Future<void> savePlace(YearEndRound r, int slide) async =>
      (await SharedPreferences.getInstance()).setString(
        _placeKey(r),
        '${_premiere(r)} $slide',
      );

  static String _premiere(YearEndRound r) =>
      '${r.premiereAt.millisecondsSinceEpoch}';

  // ───────────── page counts and genres ─────────────

  static final _lookedUp = <String>{};

  /// Quietly finds what the recap needs and the club's books don't have.
  static Future<void> fillDetails(List<YearEndBook> books) async {
    for (final b in books.where((b) => b.needsDetails)) {
      if (!_lookedUp.add(b.id)) continue; // once per app start
      try {
        final found = await OpenLibraryService.details(b.title, b.author);
        if (found == null) continue;
        await _db.rpc(
          'fill_book_details',
          params: {
            'p_book': b.id,
            'p_pages': found.pages,
            'p_genres': found.genres,
          },
        );
      } catch (e) {
        debugPrint('BOOK DETAILS ERROR: $e'); // tries again next time
      }
    }
  }
}
