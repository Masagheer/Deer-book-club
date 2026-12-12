import 'dart:io';
import 'package:flutter/material.dart';

/// How avatars are stored in profiles.avatar_url (no schema change needed):
///   null / ''          -> not chosen yet, shown as the first default
///   'pfp1' .. 'pfp6'   -> bundled default (lives in the app, NOT in Supabase Storage)
///   'https://...'      -> custom upload (Supabase Storage public URL)
class AvatarRef {
  static const defaults = ['pfp1', 'pfp2', 'pfp3', 'pfp4', 'pfp5', 'pfp6'];
  static const fallbackId = 'pfp1';

  static bool isDefault(String? v) => v != null && defaults.contains(v);
  static bool isCustom(String? v) => v != null && v.startsWith('http');
  static String assetPath(String id) => 'assets/pfp_defaults/$id.png';
}

/// Use this ANYWHERE an avatar is shown (profile, members list, comments...).
/// It understands default ids, uploaded URLs and local files.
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

  Widget _image() {
    if (file != null) {
      return Image.file(file!, fit: BoxFit.cover, gaplessPlayback: true);
    }
    final v = avatarUrl;
    if (AvatarRef.isDefault(v)) {
      return Image.asset(AvatarRef.assetPath(v!), fit: BoxFit.cover);
    }
    if (AvatarRef.isCustom(v)) {
      return Image.network(
        v!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }
    return _fallback();
  }

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox(width: size, height: size, child: _image()),
    );
  }
}