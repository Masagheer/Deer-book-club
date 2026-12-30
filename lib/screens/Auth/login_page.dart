import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'signup_page.dart';
import 'forget_password_page.dart';
import 'verify_email_page.dart';
import 'package:deer_bookclub_app/services/code_cooldown.dart';
import '../homepage.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/backgrounds/cozy_background.dart';
import 'package:deer_bookclub_app/widgets/animations/fade_slide_in.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  String? emailError;
  String? passwordError;
  bool _loading = false;

  // If a session already exists, skip straight to the homepage
  @override
  void initState() {
    super.initState();
    if (Supabase.instance.client.auth.currentSession != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const HomePage()),
          (route) => false,
        );
      });
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  bool validateFields() {
    setState(() {
      final email = emailController.text.trim();
      if (email.isEmpty) {
        emailError = "Email must not be empty";
      } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
        emailError = "Enter a valid email address";
      } else {
        emailError = null;
      }

      passwordError =
          passwordController.text.isEmpty ? "Enter your password" : null;
    });
    return emailError == null && passwordError == null;
  }

  Future<void> _login() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (!validateFields()) return;

    setState(() => _loading = true);
    final email = emailController.text.trim();

    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: passwordController.text,
      );

      if (response.session == null || !mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomePage()),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      final msg = e.message.toLowerCase();

      if (msg.contains('not confirmed')) {
        // Signed up but never verified: send a fresh code and continue there
        try {
          await CodeCooldown.send(
            OtpType.signup,
            email,
            () => Supabase.instance.client.auth
                .resend(type: OtpType.signup, email: email),
          );
        } catch (_) {}
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                VerifyEmailPage(email: email, type: OtpType.signup),
          ),
        );
      } else if (msg.contains('invalid login')) {
        setState(() => passwordError = "Incorrect email or password");
      } else {
        setState(() => passwordError = e.message);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(content: Text("Something went wrong.")));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CozyAuthScaffold(
      children: [
        const SizedBox(height: 30),

        FadeSlideIn(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Welcome back,",
                style: GoogleFonts.breeSerif(color: context.colors.text, fontSize: 28),
              ),
              Text(
                "Sign in to continue",
                style: GoogleFonts.figtree(
                  color: context.colors.textFaint,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 60),

        FadeSlideIn(
          delayMs: 100,
          child: Column(
            children: [
              CustomInputField(
                label: "Email",
                textController: emailController,
                enableError: emailError != null,
                errorMessage: emailError,
              ),
              const SizedBox(height: 12),
              CustomInputField(
                label: "Password",
                textController: passwordController,
                obscureText: true,
                enableError: passwordError != null,
                errorMessage: passwordError,
              ),
            ],
          ),
        ),

        FadeSlideIn(
          delayMs: 180,
          child: Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const ForgetPassword()),
                );
              },
              child: Text(
                "Forgot Password?",
                style: GoogleFonts.figtree(color: context.colors.text, fontSize: 14),
              ),
            ),
          ),
        ),

        const SizedBox(height: 40),

        FadeSlideIn(
          delayMs: 260,
          child: GradientButton(
            label: _loading ? "Signing in..." : "Login",
            onPressed: _login,
          ),
        ),

        const SizedBox(height: 50),

        FadeSlideIn(
          delayMs: 340,
          child: Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: () {
                // replace (not push) so login/signup don't stack up
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const SignUpPage()),
                );
              },
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: "I'm a new user, ",
                      style: GoogleFonts.figtree(
                        color: context.colors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    TextSpan(
                      text: "Sign Up",
                      style: GoogleFonts.figtree(
                        color: context.colors.accent,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}