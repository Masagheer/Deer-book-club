import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'verify_email_page.dart';
import 'package:deer_bookclub_app/services/code_cooldown.dart';
import 'package:deer_bookclub_app/widgets/buttons/go_back_button.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/backgrounds/cozy_background.dart';
import 'package:deer_bookclub_app/widgets/animations/fade_slide_in.dart';

// Forget Password Page
class ForgetPassword extends StatefulWidget {
  /// The signed-in person's email, when changing the password from settings.
  /// Null = ask for it.
  final String? email;
  const ForgetPassword({super.key, this.email});

  @override
  State<ForgetPassword> createState() => _ForgetPasswordState();
}

class _ForgetPasswordState extends State<ForgetPassword> {
  late final emailController = TextEditingController(text: widget.email);

  String? emailError;
  bool _loading = false;

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  bool validateFields() {
    final email = emailController.text.trim();
    setState(() {
      if (email.isEmpty) {
        emailError = "Email must not be empty";
      } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        emailError = "Enter a valid email address";
      } else {
        emailError = null;
      }
    });
    return emailError == null;
  }

  Future<bool> resetPassword() async {
    final email = emailController.text.trim();
    try {
      // Sends the 6-digit code (needs {{ .Token }} in the Reset Password template).
      // Asked again too soon, it sends nothing and the last code still works.
      await CodeCooldown.send(
        OtpType.recovery,
        email,
        () => Supabase.instance.client.auth.resetPasswordForEmail(email),
      );
      return true;
    } on AuthException catch (e) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
      return false;
    } catch (e) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Something went wrong.")),
      );
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final gap = MediaQuery.of(context).size.height * 0.2;
    final known = widget.email;

    return CozyAuthScaffold(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        const SizedBox(height: 13),
        GoBackButton(
          label: "Go Back",
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(height: 25),

        FadeSlideIn(
          child: HeadingAndSubtitle(
            heading: known == null ? "Enter your Email" : "Change your password",
            subtitle: known == null
                ? "Enter the email linked to your account"
                : "We'll send a code to $known, then you can choose a new password",
          ),
        ),
        SizedBox(height: gap),

        if (known == null) ...[
          FadeSlideIn(
            delayMs: 100,
            child: CustomInputField(
              textController: emailController,
              label: "Email",
              enableError: emailError != null,
              errorMessage: emailError,
            ),
          ),
          const SizedBox(height: 10),
        ],

        FadeSlideIn(
          delayMs: 180,
          child: GradientButton(
            label: _loading ? "Sending..." : (known == null ? "Enter" : "Send code"),
            onPressed: () async {
              if (_loading || !validateFields()) return;
              FocusScope.of(context).unfocus();

              setState(() => _loading = true);
              final success = await resetPassword();
              if (mounted) setState(() => _loading = false);

              if (!success || !mounted) return;

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => VerifyEmailPage(
                    email: emailController.text.trim(),
                    type: OtpType.recovery,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}