import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/club_draft.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:deer_bookclub_app/screens/homepage.dart';
import 'package:deer_bookclub_app/widgets/animations/staggered_entrance.dart';
import 'package:deer_bookclub_app/widgets/avatars/club_avatar.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/pressable_text_button.dart';
import 'package:deer_bookclub_app/widgets/cards/option_card.dart';
import '../welcome_page.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

/// Leaves the steps with a club open: the homepage underneath, the club on top.
void goToClub(BuildContext context, String clubId) {
  final nav = Navigator.of(context);
  nav.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const HomePage()),
    (route) => false,
  );
  nav.push(MaterialPageRoute(
      builder: (_) => BookclubDetailsPage(bookclubId: clubId)));
}

/// "Your bookclub is ready!"
class ClubReadyPage extends StatefulWidget {
  final ClubDraft draft;
  const ClubReadyPage({super.key, required this.draft});

  @override
  State<ClubReadyPage> createState() => _ClubReadyPageState();
}

class _ClubReadyPageState extends State<ClubReadyPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..forward();

  @override
  void initState() {
    super.initState();
    widget.draft.finished = true;
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Widget _sparkle(double left, double top, double size, double at) => Positioned(
        left: left,
        top: top,
        child: ScaleTransition(
          scale: CurvedAnimation(
            parent: _intro,
            curve: Interval(at, (at + 0.35).clamp(0, 1).toDouble(),
                curve: Curves.easeOutBack),
          ),
          child: Icon(Icons.auto_awesome_rounded,
              size: size, color: context.colors.accent.withValues(alpha: 0.75)),
        ),
      );

  Widget _enter(double s, double e, Widget child) =>
      StaggeredEntrance(parent: _intro, start: s, end: e, child: child);

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return Scaffold(
      backgroundColor: context.colors.page,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 10),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        SizedBox(
                          width: 230,
                          height: 190,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              ScaleTransition(
                                scale: CurvedAnimation(
                                  parent: _intro,
                                  curve: const Interval(0, 0.5,
                                      curve: Curves.easeOutBack),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                      color: context.colors.pinkTint, shape: BoxShape.circle),
                                  child: ClubAvatar(
                                      imageUrl: d.imageUrl, size: 140),
                                ),
                              ),
                              _sparkle(8, 26, 30, 0.35),
                              _sparkle(200, 10, 22, 0.45),
                              _sparkle(204, 140, 26, 0.55),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        _enter(
                          0.3,
                          0.7,
                          Text('Your bookclub is ready!',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.breeSerif(
                                  fontSize: 30, height: 1.15)),
                        ),
                        const SizedBox(height: 8),
                        _enter(
                          0.38,
                          0.78,
                          Text(
                            '${d.name} is open. Pick your first book together and start reading.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.figtree(
                                fontSize: 15.5,
                                height: 1.4,
                                color: context.colors.textSoft),
                          ),
                        ),
                        const SizedBox(height: 26),
                        _enter(
                          0.46,
                          0.86,
                          const InfoNote(
                            icon: Icons.settings_outlined,
                            title: 'You can change everything later',
                            body:
                                'Your share link, privacy, rules and members are all in the bookclub\'s settings.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              GradientButton(
                label: 'Go to my bookclub',
                onPressed: () => goToClub(context, d.id!),
              ),
              PressableTextButton(
                label: 'Take me home',
                onPressed: () => goToHome(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
