import 'chess_clock.dart';

/// Measures how long a game has been played, for the Result screen.
///
/// Like [ChessClock] it is timestamp-based. Time while paused (game menu,
/// app in the background) doesn't count.
class PlayTimer {
  PlayTimer({TimeSource? now}) : _now = now ?? monotonicTimeSource();

  final TimeSource _now;
  Duration _total = Duration.zero;
  Duration? _since;

  bool get isRunning => _since != null;

  void start() => _since ??= _now();

  /// Stops counting; [start] continues from the same total.
  void stop() {
    final since = _since;
    if (since == null) return;
    _total += _now() - since;
    _since = null;
  }

  Duration get elapsed {
    final since = _since;
    return since == null ? _total : _total + (_now() - since);
  }
}
