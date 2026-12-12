import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/services/profile_cache_service.dart';

/// All profile writes in one place (onboarding now; account settings can use
/// it too so the avatar upload code only exists once).
class ProfileService {
  ProfileService._();

  static SupabaseClient get _db => Supabase.instance.client;

  /// profiles_bio_len allows 60 characters.
  static const bioMaxLength = 60;

  /// Uploads a (cropped) image to the `avatars` bucket and returns the public
  /// URL with a version number so every device refreshes its cache.
  /// Same logic as AccountSettingsPage._saveChanges.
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
            cacheControl: '60',
          ),
        );

    return '${_db.storage.from('avatars').getPublicUrl(path)}'
        '?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Updates ONLY the fields you pass, so nothing existing gets overwritten.
  ///  - [avatar]: 'pfp1'..'pfp6' (bundled default) or an uploaded image URL
  ///  - [avatarFile]: pass with an uploaded URL to cache it locally
  ///  - [gender]: 'female' | 'male' | 'prefer_not_to_say'
  ///  - [bio]: blank => not written (stays null)
  static Future<void> updateProfile({
    String? avatar,
    File? avatarFile,
    String? gender,
    String? bio,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) throw const AuthException('Not signed in');

    final updates = <String, dynamic>{};
    if (avatar != null) updates['avatar_url'] = avatar;
    if (gender != null) updates['gender'] = gender;
    final cleanBio = _cleanBio(bio);
    if (cleanBio != null) updates['bio'] = cleanBio;
    if (updates.isEmpty) return;

    await _db.from('profiles').update(updates).eq('id', user.id);

    // Keep the local cache in sync, but only if a cache already exists
    // (a partial cache would hide the username on the next load).
    if (avatar != null && avatarFile != null && avatar.startsWith('http')) {
      await ProfileCacheService.cacheAvatarFromFile(user.id, avatar, avatarFile);
    }
    final cached = await ProfileCacheService.load(user.id);
    if (cached != null) {
      cached.addAll(updates);
      await ProfileCacheService.save(user.id, cached);
    }
  }

  static String? _cleanBio(String? raw) {
    final t = raw?.trim() ?? '';
    if (t.isEmpty) return null;
    final runes = t.runes;
    if (runes.length <= bioMaxLength) return t;
    return String.fromCharCodes(runes.take(bioMaxLength));
  }
}