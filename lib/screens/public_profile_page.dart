import 'package:flutter/material.dart';

import 'package:deer_bookclub_app/screens/profile/profile_controller.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/profile/profile_view.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Someone else's profile (or your own, opened from a link).
class PublicProfilePage extends StatefulWidget {
  final String userId;
  const PublicProfilePage({super.key, required this.userId});

  @override
  State<PublicProfilePage> createState() => _PublicProfilePageState();
}

class _PublicProfilePageState extends State<PublicProfilePage> {
  late final ProfileController _profile = ProfileController(widget.userId);

  @override
  void initState() {
    super.initState();
    _profile.load();
  }

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          ProfileView(
            controller: _profile,
            topInset: 84,
            bottomInset: 40,
          ),
          GoBackHeaderTab(
            pageName: 'Profile',
            goBackLabel: 'Go Back',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
