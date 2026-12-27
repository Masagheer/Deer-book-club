import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/screens/bookclub/completion/past_books_cache.dart';
import 'package:deer_bookclub_app/services/local_storage_service.dart';

/// The link that opens a club in the app (see DeepLinkService in main.dart).
String bookclubLink(String id) => 'https://deerbookclub.com/bookclub/$id?v=2';

String bookclubShareText(String name, String id) =>
    'Join "$name" on Deer Bookclub: ${bookclubLink(id)}';

/// Creating a club, who can find and join it, and finding other clubs.
class BookclubService {
  BookclubService._();
  static SupabaseClient get _db => Supabase.instance.client;

  static const nameMaxLength = 40;
  static const taglineMaxLength = 60;
  static const maxRules = 7;
  static const ruleMaxLength = 100;

  static String? validateName(String value) {
    final t = value.trim();
    if (t.isEmpty) return 'Bookclub name must not be empty';
    if (t.length > nameMaxLength) {
      return 'Bookclub name must be $nameMaxLength characters or less';
    }
    return null;
  }

  // ───────────────────────── create ─────────────────────────

  /// Step 1: makes the club, or updates it when the user came back. It starts
  /// private so nobody finds a half-finished club.
  static Future<void> saveBasics(ClubDraft d) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw Exception('not signed in');
    final row = {
      'name': d.name.trim(),
      'bio': d.tagline.trim().isEmpty ? null : d.tagline.trim(),
    };

    if (d.id == null) {
      final made = await _db
          .from('bookclubs')
          .insert({...row, 'owner_id': uid, 'is_private': true})
          .select('id')
          .single();
      d.id = made['id'] as String;
    } else {
      await _update(d.id!, row);
    }

    final image = d.image;
    if (image != null) {
      final path = '${d.id}/cover.jpg';
      final bucket = _db.storage.from('bookclub-images');
      await bucket.upload(
        path,
        image,
        fileOptions:
            const FileOptions(contentType: 'image/jpeg', upsert: true),
      );
      // the path never changes, so the URL must
      final url =
          '${bucket.getPublicUrl(path)}?v=${DateTime.now().millisecondsSinceEpoch}';
      await _update(d.id!, {'image_url': url});
      d.imageUrl = url;
      d.image = null;
    }
  }

  static Future<void> _update(String id, Map<String, dynamic> values) async {
    final res =
        await _db.from('bookclubs').update(values).eq('id', id).select('id');
    if ((res as List).isEmpty) throw Exception('not allowed');
  }

  // ───────────────────────── settings ─────────────────────────

  static Future<void> saveAccess(String id, ClubAccess a) => _update(id, {
        'is_private': a.isPrivate,
        'approval_required': a.approvalRequired,
      });

  static Future<void> saveDiscovery(
    String id, {
    required String? language,
    required String? country,
    required Iterable<String> interests,
  }) =>
      _update(id, {
        'language': language,
        'country': country,
        'interests': interests.toList(),
      });

  static Future<void> saveRules(String id, List<String> rules) =>
      _update(id, {'rules_enabled': rules.isNotEmpty, 'rules': rules});

  static Future<Map<String, dynamic>> loadPrivacy(String id) async =>
      await _db
          .from('bookclubs')
          .select(
              'name, bio, image_url, is_private, approval_required, interests, language, country')
          .eq('id', id)
          .single();

  // ───────────────────────── join ─────────────────────────

  /// 'joined' | 'pending' | 'already_member' | 'not_found'
  static Future<String> join(String id, {String? message}) async =>
      (await _db.rpc('join_bookclub', params: {
        'p_bookclub_id': id,
        'p_message': message,
      })) as String;

  static Future<void> leave(String id) async {
    final res = await _db.functions
        .invoke('leave-bookclub', body: {'bookclubId': id});
    if (res.status != 200) {
      throw Exception(res.data?['error'] ?? 'Failed to leave bookclub');
    }
    await LocalStorageService().deleteBookclub(id);
    await PastBooksCache.clear(id);
  }

  // ───────────────────────── people ─────────────────────────

  /// Empty query = suggestions (readers who like what this club reads).
  static Future<List<ReaderResult>> searchReaders(
      String clubId, String query) async {
    final rows = await _db.rpc('search_readers',
        params: {'p_bookclub_id': clubId, 'p_query': query}) as List;
    return rows.map((r) => ReaderResult.fromRow(r as Map)).toList();
  }

  /// 'added' | 'invited' | 'already_member' | 'already_invited' | 'self' | 'not_found'
  static Future<String> addMember(String clubId, String userId) async =>
      (await _db.rpc('add_bookclub_member', params: {
        'p_bookclub_id': clubId,
        'p_user_id': userId,
      })) as String;

  // ───────────────────────── discover ─────────────────────────

  /// [filter]: 'for_you' | 'reading' | 'open'
  static Future<List<ClubPreview>> find({
    String query = '',
    String filter = 'for_you',
    String? interest,
  }) async {
    final rows = await _db.rpc('find_bookclubs', params: {
      'p_query': query,
      'p_filter': filter,
      'p_interest': interest,
    }) as List;
    return rows.map((r) => ClubPreview.fromRow(r as Map)).toList();
  }
}
