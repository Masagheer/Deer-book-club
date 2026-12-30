import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class AccountBasicInfoCard extends StatelessWidget{
  final String username;
  final String email;
  final String? bio;
  final String? avatarUrl;
  final String? avatarFilePath;

  const AccountBasicInfoCard({
    super.key,
    required this.username,
    required this.email,
    this.bio,
    this.avatarUrl,
    this.avatarFilePath,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // AVATAR: cached uploaded file, else URL / bundled default ('pfp3')
        avatarFilePath != null && File(avatarFilePath!).existsSync()
            ? ClipOval(
                child: Image.file(
                  File(avatarFilePath!),
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      UserAvatar(avatarUrl: avatarUrl, size: 100),
                ),
              )
            : UserAvatar(avatarUrl: avatarUrl, size: 100),

        const SizedBox(height: 12),

        // TITLE
        Text(
          username,
          style: GoogleFonts.breeSerif(
            fontSize: 18,
            color: context.colors.text,
          ),
        ),

        const SizedBox(height: 2),

        // CREATOR
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              email,
              style: GoogleFonts.breeSerif(
                fontSize: 12,
              ),
            ),
          ],
        ),

        const SizedBox(height: 30),

        // BIO
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 18),

          child: Text(
            bio ?? '',
            textAlign: TextAlign.center,
            style: GoogleFonts.breeSerif(
              fontSize: 12,
              color: context.colors.text,
            ),
          ),
        ),

        const SizedBox(height: 30),
      ],
    );
  }

}

class BookclubThumbnail extends StatelessWidget{
  final String imageUrl;
  final String bookclubName;

  const BookclubThumbnail({
    required this.imageUrl,
    required this.bookclubName,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // COVER IMAGE
        Container(
          width: 50,
          height: 50,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
          ),
          clipBehavior: Clip.antiAlias,
          child: imageUrl.isNotEmpty
          ? Image(
              image: netImage(imageUrl),
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  Image.asset('assets/default_bookclub.png', fit: BoxFit.cover),
            )
          : Image.asset('assets/default_bookclub.png', fit: BoxFit.cover),
        ),

        const SizedBox(height: 12),

        // TITLE
        Text(
          bookclubName,
          style: GoogleFonts.breeSerif(
            fontSize: 12,
            color: context.colors.text,
          ),
        ),
      ],
    );
  }
}
