import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:deer_bookclub_app/screens/Auth/set_new_password_page.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/buttons/go_back_button.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class CheckResetPasswordPage extends StatefulWidget {
  const CheckResetPasswordPage({super.key});

  @override
  State<CheckResetPasswordPage> createState() => _CheckResetPasswordPageState();
}

class _CheckResetPasswordPageState extends State<CheckResetPasswordPage> {
  late final StreamSubscription<AuthState> _authSubscription;

  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    _authSubscription =
        Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        final session = data.session;

        print("RESET AUTH EVENT: ${data.event}");
        print("RESET SESSION: $session");

        if (data.event == AuthChangeEvent.passwordRecovery &&
            session != null) {
          _goToSetNewPassword();
        }
      },
      onError: (error, stackTrace) {
        debugPrint("RESET AUTH ERROR: $error");
      },
    );
  }

  void _goToSetNewPassword() {
    if (_hasNavigated || !mounted) return;

    _hasNavigated = true;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const SetNewPassword(),
      ),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 13),

              GoBackButton(
                label: "Go Back",
                onPressed: () {
                  Navigator.pop(context);
                },
              ),

              const SizedBox(height: 25),

              HeadingAndSubtitle(
                heading: "Check your Mailbox",
                subtitle:
                    "We sent you a password reset link. Click it to reset your password.",
              ),

              const SizedBox(height: 60),

              // You can add your email illustration here.

            ],
          ),
        ),
      ),
    );
  }
}