import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'verify_email_page.dart';
import 'package:deer_bookclub_app/widgets/buttons/go_back_button.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';

// Forget Password Page
class ForgetPassword extends StatefulWidget {
  const ForgetPassword({super.key});

  @override
  State<ForgetPassword> createState() => _ForgetPasswordState();
}

class _ForgetPasswordState extends State<ForgetPassword> {
  final emailController = TextEditingController();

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
    try {
      // Sends the 6-digit code (needs {{ .Token }} in the Reset Password template)
      await Supabase.instance.client.auth.resetPasswordForEmail(
        emailController.text.trim(),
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
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisAlignment: .start,
            crossAxisAlignment: .start,
            children: [
              const SizedBox(height: 13),
              GoBackButton(
                label: "Go Back",
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 25),

              // Heading & Subtitle
              HeadingAndSubtitle(
                heading: "Enter your Email",
                subtitle: "Enter the email linked to your account",
              ),
              const SizedBox(height: 180),

              // Email
              CustomInputField(
                textController: emailController,
                label: "Email",
                enableError: emailError != null,
                errorMessage: emailError,
              ),
              const SizedBox(height: 10),

              // CTA Button
              GradientButton(
                label: _loading ? "Sending..." : "Enter",
                onPressed: () async {
                  if (_loading || !validateFields()) return;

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
            ],
          ),
        ),
      ),
    );
  }
}