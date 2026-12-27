import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/screens/public_profile_page.dart';

/// Opened by the deep link deerbookclub://user/<id>. It is the same profile
/// page everyone sees, so it simply shows PublicProfilePage.
class OtherAccountDetailsPage extends StatelessWidget {
  final String userId;

  const OtherAccountDetailsPage({super.key, required this.userId});

  @override
  Widget build(BuildContext context) => PublicProfilePage(userId: userId);
}
