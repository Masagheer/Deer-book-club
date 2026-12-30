import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/discovery_options.dart';
import 'package:deer_bookclub_app/models/interest_catalog.dart';
import 'package:deer_bookclub_app/widgets/Fields/field_label.dart';
import 'package:deer_bookclub_app/widgets/Fields/select_field.dart';
import 'package:deer_bookclub_app/widgets/interests/interest_chips.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Language, location and interests of a public club. Used in onboarding and
/// in the club's settings.
class ClubDiscoveryEditor extends StatelessWidget {
  final String? language;
  final String? country;
  final InterestSelection interests;
  final ValueChanged<String?> onLanguage;
  final ValueChanged<String?> onCountry;

  const ClubDiscoveryEditor({
    super.key,
    required this.language,
    required this.country,
    required this.interests,
    required this.onLanguage,
    required this.onCountry,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectField(
            label: 'Primary language',
            sheetTitle: 'Choose a language',
            sheetSubtitle: 'The language your bookclub talks and reads in.',
            options: kLanguages,
            value: language,
            onChanged: onLanguage,
          ),
          const SizedBox(height: 18),
          SelectField(
            label: 'Location (optional)',
            sheetTitle: 'Choose a location',
            sheetSubtitle:
                'This helps readers nearby find you. It never stops anyone from joining.',
            options: kLocations,
            value: country,
            onChanged: onCountry,
          ),
          const SizedBox(height: 22),
          const FieldLabel('What does your bookclub read?'),
          const SizedBox(height: 4),
          Text(
            'We suggest your bookclub to readers who like the same things.',
            style: GoogleFonts.figtree(fontSize: 13, color: context.colors.textHint),
          ),
          const SizedBox(height: 12),
          InterestChips(selection: interests, chipHeight: 42),
        ],
      );
}
