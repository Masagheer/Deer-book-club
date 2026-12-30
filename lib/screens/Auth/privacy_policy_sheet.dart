import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/common/tap_target.dart';
import 'auth_widgets.dart';
import 'legal_text.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// The community rules and the privacy policy, one tab each. Slides up over the
/// page. Returns true when the person pressed "I agree".
///
/// [mustAgree]: agreeing is the only way out.
/// [readOnly]: only for reading (Account Settings), so there is nothing to agree to.
Future<bool?> showPrivacyPolicySheet(
  BuildContext context, {
  bool mustAgree = false,
  bool readOnly = false,
  bool startOnPrivacy = false,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: !mustAgree,
    enableDrag: !mustAgree,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => PopScope(
      canPop: !mustAgree,
      child: _PrivacyPolicySheet(
        mustAgree: mustAgree,
        readOnly: readOnly,
        startOnPrivacy: startOnPrivacy,
      ),
    ),
  );
}

class _PrivacyPolicySheet extends StatefulWidget {
  final bool mustAgree, readOnly, startOnPrivacy;
  const _PrivacyPolicySheet({
    required this.mustAgree,
    required this.readOnly,
    required this.startOnPrivacy,
  });

  @override
  State<_PrivacyPolicySheet> createState() => _PrivacyPolicySheetState();
}

class _PrivacyPolicySheetState extends State<_PrivacyPolicySheet> {
  late bool _privacy = widget.startOnPrivacy;

  Widget _tab(String label, bool privacy) {
    final on = _privacy == privacy;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _privacy = privacy),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                  color: on ? context.colors.accent : context.colors.fieldBorder, width: on ? 2 : 1),
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.figtree(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: on ? context.colors.accent : context.colors.textHint,
            ),
          ),
        ),
      ),
    );
  }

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
                    if (widget.mustAgree)
                      const SizedBox(width: 48)
                    else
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

              Row(
                children: [
                  _tab('Community Rules', false),
                  _tab('Privacy Policy', true),
                ],
              ),

              Expanded(
                child: SingleChildScrollView(
                  key: ValueKey(_privacy), // each tab starts at the top
                  padding: EdgeInsets.fromLTRB(24, 20, 24, 130 + bottomInset),
                  child: _PolicyText(privacy: _privacy),
                ),
              ),
            ],
          ),

          // Floating "I agree" button over a white fade
          if (!widget.readOnly)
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
  final bool privacy;
  const _PolicyText({required this.privacy});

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
          'LAST UPDATED: ${kLegalUpdated.toUpperCase()}',
          style: GoogleFonts.figtree(
            fontSize: 11,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w600,
            color: context.colors.textHint,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          privacy ? 'Privacy Policy' : 'Community Rules',
          style: GoogleFonts.breeSerif(fontSize: 32, color: context.colors.text),
        ),
        const SizedBox(height: 12),
        _p(context, privacy ? kPrivacyIntro : kTermsIntro),
        for (final s in privacy ? kPrivacy : kTerms) ...[
          Padding(
            padding: const EdgeInsets.only(top: 26, bottom: 8),
            child: Text(
              s.title,
              style: GoogleFonts.breeSerif(fontSize: 20, color: context.colors.text),
            ),
          ),
          _p(context, s.body),
        ],
      ],
    );
  }
}
