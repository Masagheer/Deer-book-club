import 'package:supabase_flutter/supabase_flutter.dart';

class JoinRequestService {
  static SupabaseClient get _db => Supabase.instance.client;

  static List<Map<String, dynamic>> _rows(dynamic rows) =>
      List<Map<String, dynamic>>.from(
          (rows as List).map((r) => Map<String, dynamic>.from(r as Map)));

  static Future<List<Map<String, dynamic>>> pending(String bookclubId) async =>
      _rows(await _db.rpc('get_pending_join_requests',
          params: {'p_bookclub_id': bookclubId}));

  static Future<List<Map<String, dynamic>>> allMine() async =>
      _rows(await _db.rpc('get_my_pending_join_requests'));

  static Future<void> review(String requestId, bool approve) async {
    await _db.rpc('review_join_request',
        params: {'p_request_id': requestId, 'p_approve': approve});
  }
}