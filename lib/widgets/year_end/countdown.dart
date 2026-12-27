import 'dart:async';

import 'package:flutter/material.dart';

import 'package:deer_bookclub_app/models/year_end.dart';

/// Rebuilds every second with the time left, and calls [onDone] once at zero.
class Countdown extends StatefulWidget {
  final YearEndRound round;
  final DateTime until;
  final Widget Function(BuildContext context, String left) builder;
  final VoidCallback? onDone;

  const Countdown({
    super.key,
    required this.round,
    required this.until,
    required this.builder,
    this.onDone,
  });

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  Timer? _tick;
  bool _done = false;

  Duration get _left => widget.until.difference(widget.round.now);

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {});
      if (!_done && _left <= Duration.zero) {
        _done = true;
        widget.onDone?.call();
      }
    });
  }

  @override
  void didUpdateWidget(Countdown old) {
    super.didUpdateWidget(old);
    if (old.until != widget.until) _done = false;
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, yearEndCountdown(_left));
}
