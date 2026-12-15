import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'social_links.dart';

class SocialLink {
  final String id;
  final String url;
  final String? label;
  final int position;

  const SocialLink({
    required this.id,
    required this.url,
    required this.label,
    required this.position,
  });

  factory SocialLink.fromRow(Map m) => SocialLink(
        id: m['id'] as String,
        url: m['url'] as String,
        label: (m['label'] as String?)?.trim(),
        position: (m['position'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toRow() =>
      {'id': id, 'url': url, 'label': label, 'position': position};

  SocialPlatform get platform => SocialLinks.detect(url);
  SocialInfo get info => SocialLinks.info(platform);
  bool get _hasLabel => label != null && label!.isNotEmpty;

  /// "Instagram", or the display name / host for custom links
  String get title => platform != SocialPlatform.other
      ? info.label
      : (_hasLabel ? label! : SocialLinks.displayUrl(url));

  /// "@deerbookclub" (display name), or the shortened URL
  String? get subtitle => platform != SocialPlatform.other
      ? (_hasLabel ? label : SocialLinks.displayUrl(url))
      : (_hasLabel ? SocialLinks.displayUrl(url) : null);
}

class SocialLinksService {
  static const _table = 'bookclub_social_links';
  static SupabaseClient get _db => Supabase.instance.client;

  static String _key(String clubId) =>
      'social_links_${_db.auth.currentUser?.id ?? 'anon'}_$clubId';

  static String? _clean(String? s) {
    final t = s?.trim() ?? '';
    return t.isEmpty ? null : t;
  }

  static Future<List<SocialLink>> load(String clubId) async {
    final rows = List<Map<String, dynamic>>.from(await _db
        .from(_table)
        .select('id, url, label, position')
        .eq('bookclub_id', clubId)
        .order('position', ascending: true)
        .order('created_at', ascending: true));
    final links = rows.map(SocialLink.fromRow).toList();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key(clubId), jsonEncode(links.map((l) => l.toRow()).toList()));
    } catch (e) {
      debugPrint('SOCIAL CACHE WRITE ERROR: $e');
    }
    return links;
  }

  /// What was saved last time, so the card shows instantly and works offline.
  static Future<List<SocialLink>> cached(String clubId) async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key(clubId));
      if (raw == null) return [];
      return (jsonDecode(raw) as List)
          .map((m) => SocialLink.fromRow(Map<String, dynamic>.from(m as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> add(String clubId,
      {required String url, String? label, required int position}) async {
    await _db.from(_table).insert({
      'bookclub_id': clubId,
      'url': url,
      'label': _clean(label),
      'position': position,
    });
  }

  static Future<void> update(String id, {required String url, String? label}) async {
    final res = await _db
        .from(_table)
        .update({'url': url, 'label': _clean(label)})
        .eq('id', id)
        .select('id');
    if ((res as List).isEmpty) throw Exception('not allowed');
  }

  static Future<void> remove(String id) async {
    final res = await _db.from(_table).delete().eq('id', id).select('id');
    if ((res as List).isEmpty) throw Exception('not allowed');
  }

  static Future<void> reorder(String clubId, List<String> orderedIds) async {
    await _db.rpc('reorder_social_links',
        params: {'p_bookclub_id': clubId, 'p_ids': orderedIds});
  }
}