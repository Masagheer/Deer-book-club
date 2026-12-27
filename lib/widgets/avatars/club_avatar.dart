import 'dart:io';
import 'package:flutter/material.dart';

/// Round bookclub picture with the default one as fallback.
class ClubAvatar extends StatelessWidget {
  final String? imageUrl;
  final double size;
  const ClubAvatar({super.key, this.imageUrl, this.size = 48});

  @override
  Widget build(BuildContext context) {
    Widget fallback() =>
        Image.asset('assets/default_bookclub.png', fit: BoxFit.cover);
    final url = imageUrl ?? '';
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: url.startsWith('http')
            ? Image.network(url,
                fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback())
            : url.startsWith('/')
                ? Image.file(File(url),
                    fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback())
                : fallback(),
      ),
    );
  }
}
