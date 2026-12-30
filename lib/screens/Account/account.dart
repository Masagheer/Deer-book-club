import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/controllers/library_edit_controller.dart';
import 'package:deer_bookclub_app/screens/homepage.dart';
import 'package:deer_bookclub_app/screens/profile/profile_controller.dart';
import 'package:deer_bookclub_app/services/account_switcher.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar_controller.dart';
import 'package:deer_bookclub_app/widgets/headers/account_header.dart';
import 'package:deer_bookclub_app/widgets/profile/profile_view.dart';
import 'account_settings.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Your own profile (TikTok-style): see widgets/profile/profile_view.dart.
class AccountDetailsPage extends StatefulWidget {
  const AccountDetailsPage({super.key});

  @override
  State<AccountDetailsPage> createState() => _AccountDetailsState();
}

class _AccountDetailsState extends State<AccountDetailsPage> {
  int selectedIndex = 1;
  late final ProfileController _profile = ProfileController(
    Supabase.instance.client.auth.currentUser?.id ?? '',
  );

  @override
  void initState() {
    super.initState();
    _profile.load();
    AccountSwitcher.instance.refreshUnread();
  }

  @override
  void dispose() {
    _profile.dispose();
    super.dispose();
  }

  Future<void> _openSettings() async {
    final online = await NetworkGuard.ensureOnline(
      context,
      message: 'You\'re not connected to the internet.',
    );
    if (!online || !mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AccountSettingsPage()),
    );
    if (mounted) _profile.refresh(); // picks up a new picture, name or bio
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: Stack(
        children: [
          ProfileView(
            controller: _profile,
            topInset: 96,
            bottomInset: 150, // keeps the last row above the navbar
            onEditProfile: _openSettings,
          ),
          CurvedNavbar(
            controller: LibraryEditController(),
            selectedIndex: selectedIndex,
            onChanged: (index) => setState(() => selectedIndex = index),
            onUploadBook: () {},
          ),
          AccountHeader(
            onBack: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HomePage()),
            ),
            onSettings: _openSettings,
          ),
        ],
      ),
    );
  }
}
