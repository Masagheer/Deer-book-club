import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

// The pieces a person's profile and a bookclub's page are both made of, so
// they always look the same.

/// "12 / Read". Three of these sit in a Row under the name.
class ProfileStat extends StatelessWidget {
  final String value;
  final String label;
  final VoidCallback? onTap;
  const ProfileStat(this.value, this.label, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) => Flexible(
        // 96 wide, less on very narrow phones
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 96,
            child: Column(
              children: [
                Text(value,
                    maxLines: 1, style: GoogleFonts.breeSerif(fontSize: 18)),
                const SizedBox(height: 1),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        GoogleFonts.figtree(fontSize: 13, color: context.colors.textHint)),
              ],
            ),
          ),
        ),
      );
}

class ProfileStatDivider extends StatelessWidget {
  const ProfileStatDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 22, color: context.colors.divider);
}

/// The buttons under the stats. [filled] is the pink one, for the main action.
class ProfilePill extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  const ProfilePill(this.label, this.onTap, {super.key, this.filled = false});

  @override
  Widget build(BuildContext context) => Material(
        color: filled ? kBrandPink : context.colors.softFill,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: SizedBox(
            height: 42,
            child: Center(
              child: Text(label,
                  style: GoogleFonts.figtree(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: filled ? Colors.white : null)),
            ),
          ),
        ),
      );
}

/// One tab's scrolling area. Kept alive, so swiping between tabs is instant
/// and each tab remembers where you were.
class ProfileTabScroll extends StatefulWidget {
  final List<Widget> slivers;
  final double bottomInset;
  const ProfileTabScroll(
      {super.key, required this.slivers, required this.bottomInset});

  @override
  State<ProfileTabScroll> createState() => _ProfileTabScrollState();
}

class _ProfileTabScrollState extends State<ProfileTabScroll>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return CustomScrollView(
      slivers: [
        SliverOverlapInjector(
          handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
        ),
        ...widget.slivers,
        SliverToBoxAdapter(child: SizedBox(height: widget.bottomInset)),
      ],
    );
  }
}

/// The row of icons that stays at the top while the tab under it scrolls.
class ProfileTabsDelegate extends SliverPersistentHeaderDelegate {
  final TabController tabs;

  /// The name is read out by screen readers.
  final List<({IconData icon, double size, String name})> items;
  ProfileTabsDelegate(this.tabs, this.items);

  static const double _h = 46;

  @override
  double get minExtent => _h;
  @override
  double get maxExtent => _h;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return _TabRow(tabs, items);
  }

  @override
  bool shouldRebuild(covariant ProfileTabsDelegate old) =>
      old.tabs != tabs || old.items != items;
}

/// Its own widget, so it follows light and dark mode by itself. A pinned row
/// is otherwise only drawn again when the page scrolls.
class _TabRow extends StatelessWidget {
  final TabController tabs;
  final List<({IconData icon, double size, String name})> items;
  const _TabRow(this.tabs, this.items);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.page,
        border: Border(bottom: BorderSide(color: context.colors.fieldBorder)),
      ),
      child: TabBar(
        controller: tabs,
        indicatorColor: context.colors.text,
        indicatorWeight: 2,
        indicatorSize: TabBarIndicatorSize.label,
        labelColor: context.colors.text,
        unselectedLabelColor: context.colors.textHint,
        dividerColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        tabs: [
          for (final t in items)
            Tab(icon: Icon(t.icon, size: t.size, semanticLabel: t.name)),
        ],
      ),
    );
  }
}
