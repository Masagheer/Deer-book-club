import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../homepage.dart';
import 'set_new_password_page.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/go_back_button.dart';

// Verify email
class VerifyEmailPage extends StatefulWidget {
  final String email;
  final OtpType type; // OtpType.signup or OtpType.recovery

  const VerifyEmailPage({
    super.key,
    required this.email,
    this.type = OtpType.recovery,
  });

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPage();
}

class _VerifyEmailPage extends State<VerifyEmailPage> {
  final _supabase = Supabase.instance.client;
  final _pinController = TextEditingController();

  String _code = '';
  bool _loading = false;
  int _secondsLeft = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
      }
      setState(() => _secondsLeft--);
    });
  }

  String get _timerText =>
      '${_secondsLeft ~/ 60}:${(_secondsLeft % 60).toString().padLeft(2, '0')}';

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _verify(String code) async {
    if (_loading) return;
    if (code.length < 6) {
      _showMessage('Enter the 6-digit code from your email.');
      return;
    }

    setState(() => _loading = true);
    try {
      await _supabase.auth.verifyOTP(
        type: widget.type,
        email: widget.email,
        token: code,
      );

      if (!mounted) return;

      if (widget.type == OtpType.signup) {
        // Email confirmed and signed in -> go to the app
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const HomePage()),
          (route) => false,
        );
      } else {
        // Recovery: a session now exists, so they can set a new password
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const SetNewPassword()),
        );
      }
    } on AuthException catch (e) {
      _pinController.clear();
      _code = '';
      _showMessage(
        e.message.toLowerCase().contains('expired')
            ? 'That code has expired. Tap Resend Code.'
            : 'Invalid code. Please try again.',
      );
    } catch (e) {
      _showMessage('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0) return;
    try {
      if (widget.type == OtpType.signup) {
        await _supabase.auth.resend(type: OtpType.signup, email: widget.email);
      } else {
        await _supabase.auth.resetPasswordForEmail(widget.email);
      }
      _startTimer();
      _showMessage('A new code was sent.');
    } on AuthException catch (e) {
      _showMessage(e.message);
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
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 13),
              GoBackButton(
                label: "Go Back",
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(height: 25),

              // Heading & Subtitle
              HeadingAndSubtitle(
                heading: "Verify your Email",
                subtitle: "We sent a 6-digit code to ${widget.email}",
              ),
              const SizedBox(height: 60),

              Column(
                children: [
                  // Timer
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset('assets/timer.png', width: 25, height: 25),
                      const SizedBox(width: 3),
                      Text(
                        _timerText,
                        style: GoogleFonts.breeSerif(
                          color: const Color(0xFFE83E63),
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 60),

                  // OTP FIELD
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: PinCodeTextField(
                      appContext: context,
                      controller: _pinController,
                      length: 6,
                      keyboardType: TextInputType.number,
                      animationType: AnimationType.none,
                      enableActiveFill: true,
                      autoFocus: true,
                      textStyle: GoogleFonts.breeSerif(
                        fontSize: 13,
                        color: Colors.black,
                      ),
                      cursorColor: const Color(0xFFE83E63),
                      pinTheme: PinTheme(
                        shape: PinCodeFieldShape.box,
                        borderRadius: BorderRadius.circular(10),
                        fieldHeight: 52,
                        fieldWidth: 42,
                        borderWidth: 0.75,
                        activeColor: const Color.fromARGB(124, 230, 230, 230),
                        inactiveColor: const Color.fromARGB(124, 230, 230, 230),
                        selectedColor: const Color(0xFFE83E63),
                        activeFillColor: Colors.white,
                        inactiveFillColor: Colors.white,
                        selectedFillColor: Colors.white,
                      ),
                      onChanged: (value) => _code = value,
                      onCompleted: (value) => _verify(value),
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    "Didn’t receive OTP?",
                    style: GoogleFonts.figtree(
                      fontSize: 14,
                      color: Colors.black,
                    ),
                  ),

                  const SizedBox(height: 1),

                  GestureDetector(
                    onTap: _resend,
                    child: Text(
                      "Resend Code",
                      style: GoogleFonts.figtree(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _secondsLeft > 0
                            ? Colors.grey
                            : const Color(0xFFE83E63),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 40),

              // CTA Button
              GradientButton(
                label: _loading ? "Verifying..." : "Verify",
                onPressed: () => _verify(_code),
              ),
            ],
          ),
        ),
      ),
    );
  }
}