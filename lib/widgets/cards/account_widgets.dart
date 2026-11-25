import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
        // COVER IMAGE
        Container(
          width: 100,
          height: 100,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
          ),
          clipBehavior: Clip.antiAlias,
          child: avatarFilePath != null && File(avatarFilePath!).existsSync()
              ? Image.file(
                  File(avatarFilePath!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/pfp.png',
                    fit: BoxFit.cover,
                  ),
                )
              : avatarUrl != null && avatarUrl!.isNotEmpty
              ? Image.network(
                  avatarUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/pfp.png',
                    fit: BoxFit.cover,
                  ),
                )
              : Image.asset(
                  'assets/pfp.png',
                  fit: BoxFit.cover,
                ),
        ),

        const SizedBox(height: 12),

        // TITLE
        Text(
          username,
          style: GoogleFonts.breeSerif(
            fontSize: 18,
            color: Colors.black,
          ),
        ),

        const SizedBox(height: 2),

        // CREATOR
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            // CircleAvatar(
            //   radius: 12,
            //   backgroundImage:
            //       AssetImage('assets/pfp.png'),
            // ),

            // const SizedBox(width: 8),

            Text(
              email,
              style: GoogleFonts.breeSerif(
                fontSize: 12,
              ),
            ),

            // const SizedBox(width: 6),

            // SvgPicture.asset(
            //   "assets/svgs/badge.svg",
            //   width: 12,
            // ),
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
              color: Colors.black,
            ),
          ),
        ),

        const SizedBox(height: 30),

        // INVITE LINK
        // InviteLink(),

        // const SizedBox(height: 20),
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
          ? Image.network(
              imageUrl,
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
            color: Colors.black,
          ),
        ),
      ],
    );
  }
}