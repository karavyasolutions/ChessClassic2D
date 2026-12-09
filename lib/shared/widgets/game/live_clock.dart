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

  /// What is on screen, so ticks that change nothing don't rebuild.
  String? _shown;
  bool? _shownActive;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(LiveClock.refresh, (_) {
      final text = formatClock(widget.clock.remaining(widget.side));
      final active = widget.clock.runningSide == widget.side;
      // Rebuild only when the text or the running state changes: about
      // once a second, ten times a second only in the last 10 seconds.
      if (text != _shown || active != _shownActive) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.clock.remaining(widget.side);
    _shown = formatClock(remaining);
    _shownActive = widget.clock.runningSide == widget.side;
    // Own layer: the clock's repaints don't repaint the board or bars.
    return RepaintBoundary(
      child: ClockDisplay(remaining: remaining, active: _shownActive!),
    );
  }
}
