import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

enum SocialPlatform {
  instagram, discord, tiktok, goodreads, facebook, x, youtube,
  whatsapp, telegram, other,
}

class SocialInfo {
  final String label;
  final FaIconData? fa; // null = generic link icon
  final Color color;    // icon colour
  final Color tile;     // badge background
  final String baseUrl; // prefilled in the form
  const SocialInfo(this.label, this.fa, this.color, this.tile, this.baseUrl);

  Widget icon(double size) => fa != null
      ? FaIcon(fa, size: size, color: color)
      : Icon(Icons.link_rounded, size: size, color: color);
}

class SocialLinks {
  /// Clean http/https URL, or null. "discord.gg/abc" becomes "https://discord.gg/abc".
  static String? normalize(String input) {
    var t = input.trim();
    if (t.isEmpty || t.contains(RegExp(r'\s')) || t.length > 300) return null;
    if (!t.contains('://')) t = 'https://$t';
    final uri = Uri.tryParse(t);
    if (uri == null) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    if (!uri.host.contains('.')) return null;
    return uri.toString();
  }

  /// "https://www.instagram.com/deerbookclub/" becomes "instagram.com/deerbookclub"
  static String displayUrl(String url) {
    var t = url.replaceFirst(RegExp(r'^https?://'), '').replaceFirst(RegExp(r'^www\.'), '');
    if (t.endsWith('/')) t = t.substring(0, t.length - 1);
    return t;
  }

  static bool _is(String host, List<String> domains) =>
      domains.any((d) => host == d || host.endsWith('.$d'));

  static SocialPlatform detect(String url) {
    final host = (Uri.tryParse(url)?.host ?? '').toLowerCase();
    if (_is(host, ['instagram.com', 'instagr.am'])) return SocialPlatform.instagram;
    if (_is(host, ['discord.gg', 'discord.com', 'discordapp.com'])) return SocialPlatform.discord;
    if (_is(host, ['tiktok.com'])) return SocialPlatform.tiktok;
    if (_is(host, ['goodreads.com'])) return SocialPlatform.goodreads;
    if (_is(host, ['facebook.com', 'fb.com', 'fb.me'])) return SocialPlatform.facebook;
    if (_is(host, ['x.com', 'twitter.com'])) return SocialPlatform.x;
    if (_is(host, ['youtube.com', 'youtu.be'])) return SocialPlatform.youtube;
    if (_is(host, ['wa.me', 'whatsapp.com'])) return SocialPlatform.whatsapp;
    if (_is(host, ['t.me', 'telegram.me', 'telegram.org'])) return SocialPlatform.telegram;
    return SocialPlatform.other;
  }

  static SocialInfo info(SocialPlatform p) {
    switch (p) {
      case SocialPlatform.instagram:
        return const SocialInfo('Instagram', FontAwesomeIcons.instagram,
            Color(0xFFE4405F), Color(0xFFFFF1F1), 'https://www.instagram.com/');
      case SocialPlatform.discord:
        return const SocialInfo('Discord', FontAwesomeIcons.discord,
            Color(0xFF5865F2), Color(0xFFDDD2F0), 'https://discord.gg/');
      case SocialPlatform.tiktok:
        return const SocialInfo('TikTok', FontAwesomeIcons.tiktok,
            Color(0xFF000000), Color(0xFFF3F0F0), 'https://www.tiktok.com/');
      case SocialPlatform.goodreads:
        return const SocialInfo('Goodreads', FontAwesomeIcons.goodreadsG,
            Color(0xFF553B08), Color(0xFFFBE9B7), 'https://www.goodreads.com/');
      case SocialPlatform.facebook:
        return const SocialInfo('Facebook', FontAwesomeIcons.facebook,
            Color(0xFF1877F2), Color(0xFFE3EEFD), 'https://www.facebook.com/');
      case SocialPlatform.x:
        return const SocialInfo('X', FontAwesomeIcons.xTwitter,
            Color(0xFF000000), Color(0xFFF3F0F0), 'https://x.com/');
      case SocialPlatform.youtube:
        return const SocialInfo('YouTube', FontAwesomeIcons.youtube,
            Color(0xFFFF0000), Color(0xFFFDE5E5), 'https://www.youtube.com/');
      case SocialPlatform.whatsapp:
        return const SocialInfo('WhatsApp', FontAwesomeIcons.whatsapp,
            Color(0xFF25D366), Color(0xFFE2F7EA), 'https://chat.whatsapp.com/');
      case SocialPlatform.telegram:
        return const SocialInfo('Telegram', FontAwesomeIcons.telegram,
            Color(0xFF26A5E4), Color(0xFFE1F3FC), 'https://t.me/');
      case SocialPlatform.other:
        return const SocialInfo('Link', null,
            Color(0xFF3F9B6B), Color(0xFFE3F4EA), 'https://');
    }
  }

  /// Only ever launches http/https.
  static Future<bool> open(String url) async {
    final clean = normalize(url);
    if (clean == null) return false;
    try {
      return await launchUrl(Uri.parse(clean), mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}