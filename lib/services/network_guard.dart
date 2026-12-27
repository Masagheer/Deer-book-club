import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class NetworkGuard {
  static SnackBar offlineSnackBar({
    String message = 'You\'re not connected to the internet.',
  }) {
    return SnackBar(
      content: Text(
        message,
        style: GoogleFonts.figtree(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: const Color(0xFFE74265),
    );
  }

  /// Tests set this to skip the real lookup.
  @visibleForTesting
  static bool? debugOnline;

  static Future<bool> get hasInternet async {
    if (debugOnline != null) return debugOnline!;
    try {
      final result = await InternetAddress.lookup('example.com');
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    }
  }

  static Future<bool> ensureOnline(BuildContext context, {
    String message = 'You\'re not connected to the internet.',
  }) async {
    final online = await hasInternet;

    if (!online && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        offlineSnackBar(message: message),
      );
    }

    return online;
  }
}
