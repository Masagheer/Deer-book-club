import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/screens/homepage.dart';
import 'package:deer_bookclub_app/services/profile_cache_service.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import 'package:deer_bookclub_app/widgets/theme/brand_colors.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'bookclub/club_basics_page.dart';
import 'bookclub/discover_bookclubs_page.dart';
import 'bookclub/join_bookclub_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Leaves onboarding for the homepage.
void goToHome(BuildContext context) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const HomePage()),
    (route) => false,
  );
}

/// After the profile is set up: "Welcome!" and what brings you here.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin {
  String _name = '';
  String? _avatar;

  /// Kept here, so leaving "create" and coming back continues the same club.
  final _draft = ClubDraft();

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void initState() {
    super.initState();
    _name = (Supabase.instance.client.auth.currentUser
            ?.userMetadata?['username'] as String?) ??
        '';
    _load();
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) _intro.forward();
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final db = Supabase.instance.client;
    final uid = db.auth.currentUser?.id;
    if (uid == null) return;

    void show(Map<String, dynamic>? p) {
      if (p == null || !mounted) return;
      setState(() {
        _name = (p['username'] as String?) ?? _name;
        _avatar = (p['avatar_url'] as String?) ?? _avatar;
      });
    }

    try {
      show(await ProfileCacheService.load(uid)); // instant, works offline
      show(await db
          .from('profiles')
          .select('username, avatar_url')
          .eq('id', uid)
          .maybeSingle());
    } catch (e) {
      debugPrint('WELCOME PROFILE ERROR: $e');
    }
  }

  Widget _enter(double s, double e, Widget child) =>
      StaggeredEntrance(parent: _intro, start: s, end: e, child: child);

  void _open(Widget page) => Navigator.push(context, SlideRoute(page: page));

  Widget _avatarRing() => ScaleTransition(
        scale: CurvedAnimation(
          parent: _intro,
          curve: const Interval(0, 0.5, curve: Curves.easeOutBack),
        ),
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.colors.page,
            border: Border.all(color: context.colors.accent, width: 2),
            boxShadow: [
              BoxShadow(
                color: kBrandPink.withValues(alpha: 0.18),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: UserAvatar(avatarUrl: _avatar, size: 118),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.page,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 40, 22, 12),
                  child: Column(
                    children: [
                      _avatarRing(),
                      const SizedBox(height: 22),
                      _enter(
                        0.2,
                        0.6,
                        Text(
                          _name.isEmpty ? 'Welcome!' : 'Welcome, $_name!',
                          textAlign: TextAlign.center,
                          style:
                              GoogleFonts.breeSerif(fontSize: 30, height: 1.15),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _enter(
                        0.26,
                        0.66,
                        Text(
                          'Your profile is ready. What brings you to Deer Bookclub?',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.figtree(
                              fontSize: 15.5,
                              height: 1.35,
                              color: context.colors.textSoft),
                        ),
                      ),
                      const SizedBox(height: 30),
                      _enter(
                        0.34,
                        0.76,
                        OptionCard(
                          leading: const IconTile(
                            icon: Icons.auto_stories_rounded,
                            background: Color(0xFFC52C4F),
                            foreground: Colors.white,
                          ),
                          title: 'Create a bookclub',
                          subtitle: 'Name it, set it up and invite your people',
                          onTap: () => _open(ClubBasicsPage(draft: _draft)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _enter(
                        0.42,
                        0.84,
                        OptionCard(
                          leading: const IconTile(
                            icon: Icons.group_rounded,
                            background: kBrandPink,
                            foreground: Colors.white,
                          ),
                          title: 'Join a bookclub',
                          subtitle: 'Search for a bookclub you already know',
                          onTap: () => _open(const JoinBookclubPage()),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _enter(
                        0.5,
                        0.92,
                        OptionCard(
                          leading: IconTile(
                            icon: Icons.explore_rounded,
                            background: context.colors.blush,
                            foreground: context.colors.accentDeep,
                          ),
                          title: 'Discover bookclubs',
                          subtitle: 'See bookclubs that match your taste',
                          onTap: () => _open(const DiscoverBookclubsPage()),
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 16),
                      _enter(
                        0.6,
                        1,
                        PressableTextButton(
                          label: 'I\'m just here to read for now',
                          onPressed: () => goToHome(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
