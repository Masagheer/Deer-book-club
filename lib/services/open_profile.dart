import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/screens/public_profile_page.dart';

void openProfile(BuildContext context, String? userId) {
  if (userId == null || userId.isEmpty) return;
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => PublicProfilePage(userId: userId)),
  );
}