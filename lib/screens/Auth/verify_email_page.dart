import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'set_new_password_page.dart';
import 'package:deer_bookclub_app/services/code_cooldown.dart';
import 'package:deer_bookclub_app/screens/Onboarding/profile_setup_page.dart';
import 'package:deer_bookclub_app/widgets/popups/bottom_sheet_popup.dart';
import 'package:deer_bookclub_app/widgets/headers/page_heading.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/go_back_button.dart';
import 'package:deer_bookclub_app/widgets/backgrounds/cozy_background.dart';
import 'package:deer_bookclub_app/widgets/animations/fade_slide_in.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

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
  bool _verified = false; // true once OTP succeeded: no second verify / popup
  bool _navigated = false; // popup actions navigate exactly once
  bool _resending = false; // one request at a time, however fast they tap
  DateTime? _resendAt; // null until the saved wait has been read
  int _secondsLeft = CodeCooldown.wait.inSeconds;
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

  /// Counts down whatever is left of the saved wait for this email, so
  /// reopening the page carries on from where it was.
  Future<void> _startTimer() async {
    final left = await CodeCooldown.remaining(widget.type, widget.email);
    if (!mounted) return;
    _timer?.cancel();
    _resendAt = CodeCooldown.now.add(left);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _tick();
  }

  // Reads the clock instead of counting ticks: ticks stop while the app is in
  // the background, which is where people go to find the code.
  void _tick() {
    final ms = _resendAt!.difference(CodeCooldown.now).inMilliseconds;
    final left = ms <= 0 ? 0 : (ms / 1000).ceil();
    if (left == 0) _timer?.cancel();
    setState(() => _secondsLeft = left);
  }

  bool get _canResend => _secondsLeft == 0 && !_resending;

  String get _timerText =>
      '${_secondsLeft ~/ 60}:${(_secondsLeft % 60).toString().padLeft(2, '0')}';

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // Shown ONLY after verifyOTP succeeded. Done, the X and tapping outside all
  // call _goToProfileSetup (the popup also guarantees it runs once).
  void _showVerifiedPopup() {
    SuccessBottomSheetPopup(
      context,
      title: 'Successful!',
      paragraph: 'Your email has been verified successfully',
      buttonText: 'Done',
      showCloseButton: true,
      dismissOnOutsideTap: true,
      onPressed: _goToProfileSetup,
    );
  }

  void _goToProfileSetup() {
    if (_navigated || !mounted) return;
    _navigated = true;

    // Removes this page AND the popup route, so back can't return to the OTP.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const ProfileSetupPage()),
      (route) => false,
    );
  }

  Future<void> _verify(String code) async {
    if (_loading || _verified) return;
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
      _verified = true;

      if (widget.type == OtpType.signup) {
        // Email confirmed and signed in -> success popup -> profile setup
        _showVerifiedPopup();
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
    if (!_canResend) return;
    setState(() => _resending = true);
    try {
      final sent = await CodeCooldown.send(widget.type, widget.email, () async {
        if (widget.type == OtpType.signup) {
          await _supabase.auth
              .resend(type: OtpType.signup, email: widget.email);
        } else {
          await _supabase.auth.resetPasswordForEmail(widget.email);
        }
      });
      if (sent) _showMessage('A new code was sent.');
    } on AuthException catch (e) {
      _showMessage(CodeCooldown.isRefusal(e)
          ? 'Too many codes requested. Please wait a little.'
          : e.message);
    } catch (_) {
      _showMessage('Something went wrong. Please try again.');
    } finally {
      await _startTimer();
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
            heading: "Verify your Email",
            subtitle: "We sent a 6-digit code to ${widget.email}",
          ),
        ),
        const SizedBox(height: 50),

        FadeSlideIn(
          delayMs: 100,
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                // Timer
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/timer.png',
                        width: 25, height: 25, color: context.colors.brand),
                    const SizedBox(width: 3),
                    Text(
                      _timerText,
                      style: GoogleFonts.breeSerif(
                        color: context.colors.accent,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 50),

                // OTP FIELD
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: PinCodeTextField(
                    appContext: context,
                    controller: _pinController,
                    autoDisposeControllers: false, // dispose() above does it
                    length: 6,
                    keyboardType: TextInputType.number,
                    animationType: AnimationType.none,
                    enableActiveFill: true,
                    autoFocus: true,
                    textStyle: GoogleFonts.breeSerif(
                      fontSize: 13,
                      color: context.colors.text,
                    ),
                    cursorColor: context.colors.accent,
                    pinTheme: PinTheme(
                      shape: PinCodeFieldShape.box,
                      borderRadius: BorderRadius.circular(10),
                      fieldHeight: 52,
                      fieldWidth: 42,
                      borderWidth: 0.75,
                      activeColor: const Color.fromARGB(124, 230, 230, 230),
                      inactiveColor: const Color.fromARGB(124, 230, 230, 230),
                      selectedColor: context.colors.brand,
                      activeFillColor: context.colors.field,
                      inactiveFillColor: context.colors.field,
                      selectedFillColor: context.colors.field,
                    ),
                    onChanged: (value) => _code = value,
                    onCompleted: (value) => _verify(value),
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  "Didn’t receive OTP?",
                  style: GoogleFonts.figtree(fontSize: 14, color: context.colors.text),
                ),

                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _resend,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Text(
                      _resending ? "Sending..." : "Resend Code",
                      style: GoogleFonts.figtree(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _canResend
                            ? context.colors.accent
                            : context.colors.textHint,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        FadeSlideIn(
          delayMs: 200,
          child: GradientButton(
            label: _loading ? "Verifying..." : "Verify",
            onPressed: () => _verify(_code),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}