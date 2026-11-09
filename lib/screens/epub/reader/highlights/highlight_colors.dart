import 'package:flutter/material.dart';

import 'highlights.dart';

/// The row of color dots, used by the selection menu and the edit sheet.
class HighlightColorRow extends StatelessWidget {
  final ValueChanged<int> onPick;
  final int? selected;
  final double size;

  const HighlightColorRow({
    super.key,
    required this.onPick,
    this.selected,
    this.size = 28,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < kHighlightColors.length; i++)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onPick(i),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: kHighlightColors[i],
                  shape: BoxShape.circle,
                  border: selected == i
                      ? Border.all(color: Colors.white, width: 2.5)
                      : null,
                  boxShadow: selected == i
                      ? const [BoxShadow(color: Colors.black38, blurRadius: 4)]
                      : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}