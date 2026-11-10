import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../homepage.dart';
import 'package:deer_bookclub_app/widgets/popups/bottom_sheet_popup.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/go_back_button.dart';
import 'package:deer_bookclub_app/widgets/backgrounds/cozy_background.dart';
import 'package:deer_bookclub_app/widgets/animations/fade_slide_in.dart';

// Set New password
class SetNewPassword extends StatefulWidget {
  const SetNewPassword({super.key});

  @override
  State<SetNewPassword> createState() => _SetNewPasswordState();
}

class _SetNewPasswordState extends State<SetNewPassword> {
  final passwordController = TextEditingController();

  String? passwordError;
  bool _loading = false;

  @override
  void dispose() {
    passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  bool validatePassword() {
    setState(() {
      passwordError = passwordController.text.length < 6
          ? "Password must be at least 6 characters"
          : null;
    });
    return passwordError == null;
  }

  Future<void> updatePassword() async {
    if (_loading) return;

    FocusScope.of(context).unfocus();

    if (!validatePassword()) return;

    setState(() => _loading = true);
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: passwordController.text),
      );

      if (!mounted) return;

      SuccessBottomSheetPopup(
        context,
        title: "Successful!",
        paragraph: "Your Password was updated\nsuccessfully",
        buttonText: "Done",
        onPressed: () {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const HomePage()),
            (route) => false,
          );
        },
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      // Server-side errors (e.g. same as old password, weak password)
      // show under the field too
      setState(() => passwordError = e.message);
    } catch (e) {
      _showMessage("Something went wrong.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gap = MediaQuery.of(context).size.height * 0.2;

    return CozyAuthScaffold(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        const SizedBox(height: 13),
        GoBackButton(
          label: "Go Back",
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(height: 25),

        const FadeSlideIn(
          child: HeadingAndSubtitle(
            heading: "Set new Password",
            subtitle: "Create a new password",
          ),
        ),
        SizedBox(height: gap),

        FadeSlideIn(
          delayMs: 100,
          child: CustomInputField(
            label: "Password",
            textController: passwordController,
            obscureText: true,
            enableError: passwordError != null,
            errorMessage: passwordError,
          ),
        ),
        const SizedBox(height: 10),

        FadeSlideIn(
          delayMs: 180,
          child: GradientButton(
            label: _loading ? "Updating..." : "Update Password",
            onPressed: updatePassword,
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}