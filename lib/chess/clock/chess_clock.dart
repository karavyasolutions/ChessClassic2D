import '../models/piece.dart';

/// Monotonic time since some fixed point. Injected so tests can fake time.
typedef TimeSource = Duration Function();

/// A two-sided chess clock with Fischer increment.
///
/// Time is never counted down by a timer. The clock stores each side's
/// committed remaining time plus the moment the running side started;
/// the live value is always `remaining - (now - startedAt)`. Display
/// timers only repaint, so dropped frames, slow devices or a sleeping
/// app can't make the clock drift.
class ChessClock {
  ChessClock({
    required Duration initial,
    this.increment = Duration.zero,
    TimeSource? now,
  })  : _now = now ?? _stopwatchSource(),
        _remaining = {Side.white: initial, Side.black: initial};

  /// Rebuilds a clock from [snapshot]. It comes back paused: call [resume]
  /// to restart the side that was running.
  ChessClock.restore(ClockSnapshot snapshot, {TimeSource? now})
      : _now = now ?? _stopwatchSource(),
        increment = snapshot.increment,
        _remaining = {Side.white: snapshot.white, Side.black: snapshot.black},
        _pausedSide = snapshot.running;

  final Duration increment;
  final TimeSource _now;
  final Map<Side, Duration> _remaining;

  Side? _running;
  Duration _runningSince = Duration.zero;

  /// Side to restart on [resume].
  Side? _pausedSide;

  Side? get runningSide => _running;
  bool get isRunning => _running != null;
  bool get isPaused => _running == null && _pausedSide != null;

  /// Live remaining time of [side] (never negative).
  Duration remaining(Side side) {
    var left = _remaining[side]!;
    if (_running == side) left -= _now() - _runningSince;
    return left.isNegative ? Duration.zero : left;
  }

  bool isFlagged(Side side) => remaining(side) == Duration.zero;

  /// Starts [side]'s clock (stopping the other one without increment).
  void start(Side side) {
    _commit();
    _pausedSide = null;
    _running = side;
    _runningSince = _now();
  }

  /// [mover] finished a move: stop their clock, add the increment, and
  /// start the opponent's.
  void switchAfterMove(Side mover) {
    if (_running == mover) _commit();
    _remaining[mover] = _remaining[mover]! + increment;
    start(mover.opposite);
  }

  /// Freezes both clocks, remembering who was running.
  void pause() {
    if (_running == null) return;
    final side = _running;
    _commit();
    _pausedSide = side;
  }

  /// Restarts the side that was running when paused.
  void resume() {
    final side = _pausedSide;
    if (side == null || _running != null) return;
    start(side);
  }

  /// Stops for good (game over).
  void stop() {
    _commit();
    _pausedSide = null;
  }

  /// Exact values to save; restoring gives back the same times.
  ClockSnapshot snapshot() => ClockSnapshot(
        white: remaining(Side.white),
        black: remaining(Side.black),
        increment: increment,
        running: _running ?? _pausedSide,
      );

  /// Moves the running side's elapsed time into its committed total.
  void _commit() {
    final side = _running;
    if (side == null) return;
    final left = _remaining[side]! - (_now() - _runningSince);
    _remaining[side] = left.isNegative ? Duration.zero : left;
    _running = null;
  }

  static TimeSource _stopwatchSource() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }
}

/// Saved clock state (for saved games in Phase 5).
class ClockSnapshot {
  const ClockSnapshot({
    required this.white,
    required this.black,
    required this.increment,
    this.running,
  });

  factory ClockSnapshot.fromJson(Map<String, Object?> json) => ClockSnapshot(
        white: Duration(milliseconds: json['whiteMs']! as int),
        black: Duration(milliseconds: json['blackMs']! as int),
        increment: Duration(milliseconds: json['incrementMs']! as int),
        running: switch (json['running']) {
          'w' => Side.white,
          'b' => Side.black,
          _ => null,
        },
      );

  final Duration white;
  final Duration black;
  final Duration increment;

  /// Side whose clock was running (or paused while running).
  final Side? running;

  Map<String, Object?> toJson() => {
        'whiteMs': white.inMilliseconds,
        'blackMs': black.inMilliseconds,
        'incrementMs': increment.inMilliseconds,
        'running': running?.code,
      };
}
