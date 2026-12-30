import 'package:flutter/material.dart';

import 'package:deer_bookclub_app/services/account_switcher.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Pops in when one of your OTHER accounts has unread notifications.
class OtherAccountsDot extends StatelessWidget {
  const OtherAccountsDot({super.key});

  @override
  Widget build(BuildContext context) {
    final switcher = AccountSwitcher.instance;
    return ValueListenableBuilder<Map<String, int>>(
      valueListenable: switcher.unread,
      builder: (context, counts, _) => AnimatedScale(
        scale: switcher.othersUnread(counts) > 0 ? 1 : 0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        child: Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: kBrandPink,
            shape: BoxShape.circle,
            border: Border.all(color: context.colors.page, width: 2),
          ),
        ),
      ),
    );
  }
}
