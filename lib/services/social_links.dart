import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

enum SocialPlatform {
  whatsapp, discord, instagram, x, telegram, tiktok, youtube, facebook,
  reddit, twitch, snapchat, threads, linkedin, goodreads, other,
}

class SocialInfo {
  final String label;
  final FaIconData? fa; // null = use the generic link icon
  final Color color;
  const SocialInfo(this.label, this.fa, this.color);

  /// Builds the right widget (FaIcon for brands, Icon for the fallback).
  Widget icon(double size) => fa != null
      ? FaIcon(fa, size: size, color: color)
      : Icon(Icons.link_rounded, size: size, color: color);
}

class SocialLinks {
  /// Returns a clean https/http URL, or null if the text isn't a valid link.
  /// "discord.gg/abc" becomes "https://discord.gg/abc".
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

  static bool _is(String host, List<String> domains) =>
      domains.any((d) => host == d || host.endsWith('.$d'));

  static SocialPlatform detect(String url) {
    final host = (Uri.tryParse(url)?.host ?? '').toLowerCase();
    if (_is(host, ['wa.me', 'whatsapp.com'])) return SocialPlatform.whatsapp;
    if (_is(host, ['discord.gg', 'discord.com', 'discordapp.com'])) return SocialPlatform.discord;
    if (_is(host, ['instagram.com', 'instagr.am'])) return SocialPlatform.instagram;
    if (_is(host, ['x.com', 'twitter.com'])) return SocialPlatform.x;
    if (_is(host, ['t.me', 'telegram.me', 'telegram.org'])) return SocialPlatform.telegram;
    if (_is(host, ['tiktok.com'])) return SocialPlatform.tiktok;
    if (_is(host, ['youtube.com', 'youtu.be'])) return SocialPlatform.youtube;
    if (_is(host, ['facebook.com', 'fb.com', 'fb.me'])) return SocialPlatform.facebook;
    if (_is(host, ['reddit.com', 'redd.it'])) return SocialPlatform.reddit;
    if (_is(host, ['twitch.tv'])) return SocialPlatform.twitch;
    if (_is(host, ['snapchat.com'])) return SocialPlatform.snapchat;
    if (_is(host, ['threads.net', 'threads.com'])) return SocialPlatform.threads;
    if (_is(host, ['linkedin.com'])) return SocialPlatform.linkedin;
    if (_is(host, ['goodreads.com'])) return SocialPlatform.goodreads;
    return SocialPlatform.other;
  }

  static SocialInfo info(SocialPlatform p) {
    switch (p) {
      case SocialPlatform.whatsapp:
        return const SocialInfo('WhatsApp', FontAwesomeIcons.whatsapp, Color(0xFF25D366));
      case SocialPlatform.discord:
        return const SocialInfo('Discord', FontAwesomeIcons.discord, Color(0xFF5865F2));
      case SocialPlatform.instagram:
        return const SocialInfo('Instagram', FontAwesomeIcons.instagram, Color(0xFFE4405F));
      case SocialPlatform.x:
        return const SocialInfo('X', FontAwesomeIcons.xTwitter, Color(0xFF000000));
      case SocialPlatform.telegram:
        return const SocialInfo('Telegram', FontAwesomeIcons.telegram, Color(0xFF26A5E4));
      case SocialPlatform.tiktok:
        return const SocialInfo('TikTok', FontAwesomeIcons.tiktok, Color(0xFF000000));
      case SocialPlatform.youtube:
        return const SocialInfo('YouTube', FontAwesomeIcons.youtube, Color(0xFFFF0000));
      case SocialPlatform.facebook:
        return const SocialInfo('Facebook', FontAwesomeIcons.facebook, Color(0xFF1877F2));
      case SocialPlatform.reddit:
        return const SocialInfo('Reddit', FontAwesomeIcons.reddit, Color(0xFFFF4500));
      case SocialPlatform.twitch:
        return const SocialInfo('Twitch', FontAwesomeIcons.twitch, Color(0xFF9146FF));
      case SocialPlatform.snapchat:
        return const SocialInfo('Snapchat', FontAwesomeIcons.snapchat, Color(0xFFF7B500));
      case SocialPlatform.threads:
        return const SocialInfo('Threads', FontAwesomeIcons.threads, Color(0xFF000000));
      case SocialPlatform.linkedin:
        return const SocialInfo('LinkedIn', FontAwesomeIcons.linkedin, Color(0xFF0A66C2));
      case SocialPlatform.goodreads:
        return const SocialInfo('Goodreads', FontAwesomeIcons.goodreads, Color(0xFF553B08));
      case SocialPlatform.other:
        return const SocialInfo('Link', null, Color(0xFFE74265));
    }
  }
}