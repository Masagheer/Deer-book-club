import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/services/support_service.dart';

/// What can be reported. The names match the "kind" column in the database.
enum ReportKind { comment, user, bookclub }

class BlockedPerson {
  final String id;
  final String username;
  final String? avatarUrl;
  const BlockedPerson(this.id, this.username, this.avatarUrl);
}

/// Reporting, blocking, the word check and agreeing to the community rules.
class SafetyService {
  SafetyService._();
  static SupabaseClient get _db => Supabase.instance.client;

  // ───────────────────────── report ─────────────────────────

  static const reasons = [
    'Harassment or bullying',
    'Hate speech',
    'Sexual or violent content',
    'Spam or scam',
    'Pretending to be someone else',
    'Copyright problem',
    'Something else',
  ];

  /// Saves the report, then emails it to us. The saved report is what counts,
  /// so nobody waits for the email and a failed one doesn't fail the report.
  static Future<void> report({
    required ReportKind kind,
    required String id,
    required String reason,
    String details = '',
  }) async {
    await _db.rpc('report_content', params: {
      'p_kind': kind.name,
      'p_id': id,
      'p_reason': reason,
      'p_details': details,
    });
    unawaited(_tellUs(
      'Report: ${kind.name}, $reason',
      'Kind: ${kind.name}\nId: $id\nReason: $reason\n'
          'Details: ${details.trim().isEmpty ? 'none' : details.trim()}',
    ));
  }

  static Future<void> _tellUs(String subject, String message) async {
    try {
      await SupportService.send(
        type: SupportRequestType.contact,
        subject: subject,
        message: '$message\n\nSee the "reports" table in Supabase.',
      );
    } catch (e) {
      debugPrint('REPORT EMAIL ERROR: $e');
    }
  }

  // ───────────────────────── block ─────────────────────────

  /// The people this account blocked. The server already leaves out their
  /// comments; this is for what the phone has saved.
  static final blockedIds = ValueNotifier<Set<String>>(const {});

  static Future<List<BlockedPerson>> loadBlocked() async {
    final rows = await _db.rpc('my_blocked_people') as List;
    final people = [
      for (final r in rows.cast<Map>())
        BlockedPerson(
          r['id'] as String,
          (r['username'] as String?) ?? 'Reader',
          r['avatar_url'] as String?,
        ),
    ];
    blockedIds.value = {for (final p in people) p.id};
    return people;
  }

  static Future<void> block(String userId) async {
    await _db.rpc('block_user', params: {'p_user': userId});
    blockedIds.value = {...blockedIds.value, userId};
    // Apple asks that a block also reaches us, not only the blocker's phone
    unawaited(
        _tellUs('Blocked: user', 'Someone blocked this user.\nId: $userId'));
  }

  static Future<void> unblock(String userId) async {
    await _db.rpc('unblock_user', params: {'p_user': userId});
    blockedIds.value = {...blockedIds.value}..remove(userId);
  }

  // ───────────────────────── word check ─────────────────────────

  static const blockedWordsMessage =
      'That has a word that isn\'t allowed here. Please change it.';

  /// True when the server refused a text because of the word check.
  static bool isBlockedWords(Object error) =>
      error.toString().contains('blocked_words');

  // ───────────────────────── community rules ─────────────────────────

  /// Raise this when the terms change in a way people must agree to again.
  static const termsVersion = 2; // 2: the app shows ads

  static Map<String, dynamic> get termsAccepted =>
      {'terms_version': termsVersion};

  static bool get hasAcceptedTerms {
    final v = _db.auth.currentUser?.userMetadata?['terms_version'];
    return v is num && v >= termsVersion;
  }

  static Future<void> acceptTerms() =>
      _db.auth.updateUser(UserAttributes(data: termsAccepted));
}
