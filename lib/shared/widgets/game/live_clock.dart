import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../chess/clock/chess_clock.dart';
import '../../../chess/models/piece.dart';
import 'clock_display.dart';

/// Shows [side]'s time from a running [ChessClock].
///
/// The timer here only triggers repaints; the time shown is always read
/// from the clock's timestamps, so a late or skipped tick can't make it
/// wrong.
class LiveClock extends StatefulWidget {
  const LiveClock({super.key, required this.clock, required this.side});

  final ChessClock clock;
  final Side side;

  static const refresh = Duration(milliseconds: 100);

  @override
  State<LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<LiveClock> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(LiveClock.refresh, (_) {
      // Only the running side's display changes.
      if (widget.clock.runningSide == widget.side) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClockDisplay(
      remaining: widget.clock.remaining(widget.side),
      active: widget.clock.runningSide == widget.side,
    );
  }
}
