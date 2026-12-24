import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/buttons/selectable_chip.dart';

/// Female / Male / Prefer not to say. Values stored in profiles.gender:
/// 'female' | 'male' | 'prefer_not_to_say' (null = nothing chosen).
/// Tapping the selected chip again clears it, so it's never forced.
class GenderSelector extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  final double chipHeight;

  const GenderSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.chipHeight = 44,
  });

  static const options = <List<String>>[
    ['female', 'Female'],
    ['male', 'Male'],
    ['prefer_not_to_say', 'Prefer not to say'],
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final o in options)
          SelectableChip(
            label: o[1],
            height: chipHeight,
            selected: value == o[0],
            onTap: () => onChanged(value == o[0] ? null : o[0]),
          ),
      ],
    );
  }
}
