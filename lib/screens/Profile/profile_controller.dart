import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/profile_models.dart';

/// Loads everything one profile page shows (profile, read books, books being
/// read, bookclubs) in parallel.
///
/// "Stale while revalidate": the copy saved on the phone is shown straight
/// away, then fresh data replaces it quietly in the background. That is what
/// makes the profile open instantly instead of showing a spinner.
class ProfileController extends ChangeNotifier {
  ProfileController(this.userId);

  final String userId;

  Map<String, dynamic>? profile;
  List<ProfileBook> read = const [];
  List<ReadingBook> reading = const [];
  List<ProfileClub> clubs = const [];

  /// true only while there is NOTHING to show yet (no saved copy, no answer).
  bool loading = true;
  bool refreshing = false;
  bool notFound = false;
  bool _disposed = false;

  SupabaseClient get _db => Supabase.instance.client;
  String get _viewer => _db.auth.currentUser?.id ?? 'anon';
  String get _cacheKey => 'profile_view_v1_${_viewer}_$userId';

  bool get isMe => userId == _db.auth.currentUser?.id;

  /// nothing saved and the first request failed (offline, or the SQL isn't run)
  bool get failed => !loading && profile == null && !notFound;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    await _loadCache();
    await refresh();
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null) return;
      final m = jsonDecode(raw) as Map<String, dynamic>;

      List<T> list<T>(String key, T Function(Map<String, dynamic>) f) =>
          ((m[key] as List?) ?? const [])
              .map((e) => f(Map<String, dynamic>.from(e as Map)))
              .toList();

      final p = m['profile'];
      profile = p == null ? null : Map<String, dynamic>.from(p as Map);
      read = list('read', ProfileBook.fromMap);
      reading = list('reading', ReadingBook.fromMap);
      clubs = list('clubs', ProfileClub.fromMap);
      loading = profile == null;
      _notify();
    } catch (e) {
      debugPrint('PROFILE CACHE READ ERROR: $e');
    }
  }

  Future<void> _saveCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey,
        jsonEncode({
          'profile': profile,
          'read': read.map((b) => b.toMap()).toList(),
          'reading': reading.map((b) => b.toMap()).toList(),
          'clubs': clubs.map((c) => c.toMap()).toList(),
        }),
      );
    } catch (e) {
      debugPrint('PROFILE CACHE WRITE ERROR: $e');
    }
  }

  Future<List<Map<String, dynamic>>?> _rpc(String fn) async {
    try {
      final res = await _db
          .rpc(fn, params: {'p_user_id': userId})
          .timeout(const Duration(seconds: 12));
      return (res as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      debugPrint('PROFILE $fn ERROR: $e'); // offline: the saved copy stays
      return null;
    }
  }

  Future<void> refresh() async {
    if (refreshing || userId.isEmpty) {
      if (userId.isEmpty) {
        loading = false;
        notFound = true;
        _notify();
      }
      return;
    }
    refreshing = true;
    final results = await Future.wait([
      _rpc('get_public_profile'),
      _rpc('get_profile_read_books'),
      _rpc('get_profile_reading_books'),
      _rpc('get_public_profile_bookclubs'),
    ]);
    refreshing = false;

    final p = results[0];
    if (p != null) {
      if (p.isEmpty) {
        notFound = profile == null;
      } else {
        profile = p.first;
        notFound = false;
      }
    }
    if (results[1] != null) {
      read = results[1]!.map(ProfileBook.fromMap).toList();
    }
    if (results[2] != null) {
      reading = results[2]!.map(ReadingBook.fromMap).toList();
    }
    if (results[3] != null) {
      clubs = results[3]!.map(ProfileClub.fromMap).toList();
    }
    loading = false;
    _notify();
    if (profile != null) await _saveCache();
  }
}
