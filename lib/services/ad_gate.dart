import 'dart:async';

import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdGate {
  /// Off until real ads are connected. The app stores refuse apps that show an
  /// empty "Your ad shows here" screen, so nothing is shown until then.
  static const bool ready = false;

  /// Shows an ad and returns when the user continues.
  /// If the ad can't load, this must still return, so a failed ad never blocks anyone.
  static Future<void> show(BuildContext context) async {
    if (!ready) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, __, ___) => const _AdScreen(),
    );
  }
}

class _AdScreen extends StatefulWidget {
  const _AdScreen();

  @override
  State<_AdScreen> createState() => _AdScreenState();
}

class _AdScreenState extends State<_AdScreen> {
  int _left = 4;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left = (_left - 1).clamp(0, 99));
      if (_left == 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _left == 0,
      child: Material(
        color: Colors.transparent,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Advertisement',
                        style: GoogleFonts.figtree(
                            color: Colors.white70, fontSize: 12)),
                    _left > 0
                        ? Text('Continue in $_left',
                            style: GoogleFonts.figtree(
                                color: Colors.white70, fontSize: 13))
                        : GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: context.colors.brand,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text('Continue',
                                  style: GoogleFonts.figtree(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: Container(
                    width: 300,
                    height: 250,
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24),
                    ),
                    alignment: Alignment.center,
                    child: Text('Your ad shows here',
                        style: GoogleFonts.figtree(color: Colors.white54)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}