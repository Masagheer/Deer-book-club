import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';
import 'auth_widgets.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Slides up from the bottom over the auth page; drag down, tap the X, tap the
/// dimmed area or press "I agree" to slide it back down.
Future<bool?> showPrivacyPolicySheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => const _PrivacyPolicySheet(),
  );
}

class _PrivacyPolicySheet extends StatelessWidget {
  const _PrivacyPolicySheet();

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return FractionallySizedBox(
      heightFactor: 0.94, // leaves a peek of the auth page above
      child: Stack(
        children: [
          Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.handle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 10),

              // Header: close button + "Legal"
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    TapTarget(
                      minSize: 48,
                      onTap: () => Navigator.of(context).pop(false),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: context.colors.softFill,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.close_rounded,
                            size: 20, color: context.colors.text),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          'Legal',
                          style: GoogleFonts.figtree(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: context.colors.text,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48), // balances the close button
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(24, 12, 24, 130 + bottomInset),
                  child: const _PolicyText(),
                ),
              ),
            ],
          ),

          // Floating "I agree" button over a white fade
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: EdgeInsets.fromLTRB(22, 36, 22, 20 + bottomInset),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    context.colors.sheet.withValues(alpha: 0),
                    context.colors.sheet,
                  ],
                  stops: const [0, 0.4],
                ),
              ),
              child: AnimatedGradientButton(
                label: 'I agree',
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicyText extends StatelessWidget {
  const _PolicyText();

  Widget _h(BuildContext context, String t) => Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 8),
        child: Text(
          t,
          style: GoogleFonts.breeSerif(fontSize: 20, color: context.colors.text),
        ),
      );

  Widget _p(BuildContext context, String t) => Text(
        t,
        style: GoogleFonts.figtree(
          fontSize: 14.5,
          height: 1.6,
          color: context.colors.textSoft,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'LAST UPDATED: DECEMBER 2026',
          style: GoogleFonts.figtree(
            fontSize: 11,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w600,
            color: context.colors.textHint,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Privacy Policy',
          style: GoogleFonts.breeSerif(fontSize: 32, color: context.colors.text),
        ),
        const SizedBox(height: 12),
        _p(context, 'At Deer Bookclub, we believe reading together should feel safe '
            'and cozy. This policy explains what we collect, how we use it '
            'and the choices you have.'),

        _h(context, '1. Information we collect'),
        _p(context, 'Account details you give us when you sign up, such as your '
            'username, email address and password. Optional profile details '
            'like your bio, avatar and Goodreads link. Your bookclub '
            'activity, such as the clubs you join, your reading progress and '
            'messages you post. Basic device information, including your '
            'time zone, so reading times show correctly.'),

        _h(context, '2. How we use your information'),
        _p(context, 'To create and secure your account, run your bookclubs, show '
            'your profile to other members, send verification codes and '
            'important service emails, and improve the app. We only use '
            'what we need to do these things.'),

        _h(context, '3. Data protection & security'),
        _p(context, 'Your data is stored with our backend provider and encrypted in '
            'transit. Passwords are never stored in plain text. No system '
            'is perfectly secure, but we work to protect your information '
            'and limit who can access it.'),

        _h(context, '4. Sharing of information'),
        _p(context, 'We do not sell your personal data. Your username, bio and '
            'avatar are visible to other members. Your email address is not '
            'shown to them. We share data with trusted service providers '
            'only to operate the app, and only under confidentiality '
            'obligations, or when the law requires it.'),

        _h(context, '5. Your rights & choices'),
        _p(context, 'You can review and edit your profile at any time, and you can '
            'ask us to delete your account and associated data. When an '
            'account is deleted, your profile and personal details are '
            'removed.'),

        _h(context, '6. Contact us'),
        _p(context, 'Questions about this policy? Reach out through the Help section '
            'in the app and we will get back to you.'),
      ],
    );
  }
}
