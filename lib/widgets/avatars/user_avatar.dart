import 'dart:io';
import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';

/// How avatars are stored in profiles.avatar_url (no schema change needed):
///   null / ''          -> nothing chosen, shown as the first default (pfp1)
///   'pfp1' .. 'pfp6'   -> bundled default (lives in the app, NOT in Storage)
///   'https://...'      -> custom upload (Supabase Storage public URL)
class AvatarRef {
  static const defaults = ['pfp1', 'pfp2', 'pfp3', 'pfp4', 'pfp5', 'pfp6'];
  static const fallbackId = 'pfp1';

  static bool isDefault(String? v) => v != null && defaults.contains(v);
  static bool isCustom(String? v) => v != null && v.startsWith('http');
  static String assetPath(String id) => 'assets/pfp_defaults/$id.png';

  /// For widgets I can't edit that take the avatar as a plain String and
  /// treat "not http" as an asset path: turns 'pfp3' into its asset path and
  /// leaves everything else untouched.
  static String? displayValue(String? v) => isDefault(v) ? assetPath(v!) : v;
}

/// ONE place that turns any stored avatar value into an image.
/// Understands: default ids, https URLs, local file paths, asset paths, null.
ImageProvider avatarProvider(String? value) {
  AssetImage fallback() =>
      AssetImage(AvatarRef.assetPath(AvatarRef.fallbackId));

  if (value == null || value.isEmpty) return fallback();
  if (AvatarRef.isDefault(value)) return AssetImage(AvatarRef.assetPath(value));
  if (value.startsWith('http')) return netImage(value);
  if (value.startsWith('/')) {
    final f = File(value);
    return f.existsSync() ? FileImage(f) : fallback();
  }
  return AssetImage(value); // e.g. 'assets/pfp.png'
}

/// Use this ANYWHERE a circular avatar is shown.
class UserAvatar extends StatelessWidget {
  final String? avatarUrl; // value of profiles.avatar_url
  final File? file; // a local (just cropped) image wins over avatarUrl
  final double size;

  const UserAvatar({
    super.key,
    this.avatarUrl,
    this.file,
    this.size = 40,
  });

  Widget _fallback() => Image.asset(
        AvatarRef.assetPath(AvatarRef.fallbackId),
        fit: BoxFit.cover,
      );

  @override
  Widget build(BuildContext context) {
    final Widget image = file != null
        ? Image.file(file!, fit: BoxFit.cover, gaplessPlayback: true)
        : Image(
            image: avatarProvider(avatarUrl),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => _fallback(),
          );

    return ClipOval(
      child: SizedBox(width: size, height: size, child: image),
    );
  }
}