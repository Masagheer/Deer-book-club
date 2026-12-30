import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/services/profile_cache_service.dart';

/// All profile writes in one place. Used by onboarding and account settings,
/// so the avatar upload / bio rules exist exactly once.
class ProfileService {
  ProfileService._();

  static SupabaseClient get _db => Supabase.instance.client;

  /// profiles_bio_len allows 60 characters.
  static const bioMaxLength = 60;

  static final _usernameRe = RegExp(r'^[A-Za-z0-9_.]+$');

  /// What is wrong with a username, or null. The same rules at sign-up and in
  /// settings.
  static String? validateUsername(String raw) {
    final u = raw.trim();
    if (u.isEmpty) return 'Username must not be empty';
    if (u.length < 3) return 'Username must be at least 3 characters';
    if (u.length > 20) return 'Username must be 20 characters or less';
    if (!_usernameRe.hasMatch(u)) {
      return 'Use only letters, numbers, "." and "_"';
    }
    return null;
  }

  /// Uploads a (cropped) image to the `avatars` bucket and returns the public
  /// URL with a version number so every device refreshes its cache.
  static Future<String> uploadAvatar(File file) async {
    final user = _db.auth.currentUser;
    if (user == null) throw const AuthException('Not signed in');

    final path = '${user.id}.jpg';
    await _db.storage.from('avatars').upload(
          path,
          file,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
            cacheControl: '604800', // a week: a new picture gets a new URL
          ),
        );

    return '${_db.storage.from('avatars').getPublicUrl(path)}'
        '?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Writes exactly the keys in [updates] (null values clear a column) and
  /// keeps the local profile cache in sync. Pass [avatarFile] together with an
  /// uploaded avatar_url to cache the picture on this device.
  static Future<void> applyUpdates(
    Map<String, dynamic> updates, {
    File? avatarFile,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) throw const AuthException('Not signed in');
    if (updates.isEmpty) return;

    await _db.from('profiles').update(updates).eq('id', user.id);

    final avatar = updates['avatar_url'];
    if (avatarFile != null && avatar is String && avatar.startsWith('http')) {
      await ProfileCacheService.cacheAvatarFromFile(user.id, avatar, avatarFile);
    }

    // Only merge into an EXISTING cache; a partial cache would hide fields
    // (like username) on the next load.
    final cached = await ProfileCacheService.load(user.id);
    if (cached != null) {
      cached.addAll(updates);
      await ProfileCacheService.save(user.id, cached);
    }
  }

  /// Onboarding: writes ONLY what the user provided, nothing gets cleared.
  ///  - [avatar]: 'pfp1'..'pfp6' or an uploaded image URL
  ///  - [gender]: 'female' | 'male' | 'prefer_not_to_say'
  ///  - [bio]: blank => not written (stays null)
  static Future<void> updateProfile({
    String? avatar,
    File? avatarFile,
    String? gender,
    String? bio,
  }) {
    final updates = <String, dynamic>{};
    if (avatar != null) updates['avatar_url'] = avatar;
    if (gender != null) updates['gender'] = gender;
    final clean = cleanBio(bio);
    if (clean != null) updates['bio'] = clean;
    return applyUpdates(updates, avatarFile: avatarFile);
  }

  /// Onboarding step 2: stable ids like 'cozy-mystery', 'enemies-to-lovers'.
  /// Needs profiles.interests (text[]) — see profile_interests.sql.
  static Future<void> saveInterests(List<String> ids) =>
      applyUpdates({'interests': ids});

  /// Trims, turns blank into null and caps at [bioMaxLength] code points
  /// (the same way Postgres char_length counts, so emojis are safe).
  static String? cleanBio(String? raw) {
    final t = raw?.trim() ?? '';
    if (t.isEmpty) return null;
    final runes = t.runes;
    if (runes.length <= bioMaxLength) return t;
    return String.fromCharCodes(runes.take(bioMaxLength));
  }
}