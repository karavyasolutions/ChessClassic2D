import 'package:chess_game/chess/clock/chess_clock.dart';
import 'package:chess_game/chess/models/piece.dart';
import 'package:flutter_test/flutter_test.dart';

/// Clock tests with fake time: no real waiting, exact results.
void main() {
  late Duration now;
  Duration fake() => now;

  setUp(() => now = Duration.zero);

  ChessClock clock({int minutes = 5, int incrementSeconds = 0}) => ChessClock(
        initial: Duration(minutes: minutes),
        increment: Duration(seconds: incrementSeconds),
        now: fake,
      );

  test('only the running side loses time', () {
    final c = clock()..start(Side.white);
    now += const Duration(seconds: 7);
    expect(c.remaining(Side.white), const Duration(minutes: 4, seconds: 53));
    expect(c.remaining(Side.black), const Duration(minutes: 5));
    expect(c.runningSide, Side.white);
  });

  test('a move stops the mover, adds increment, starts the opponent', () {
    final c = clock(minutes: 3, incrementSeconds: 2)..start(Side.white);
    now += const Duration(seconds: 10);
    c.switchAfterMove(Side.white);
    expect(c.remaining(Side.white), const Duration(minutes: 2, seconds: 52));
    expect(c.runningSide, Side.black);

    now += const Duration(seconds: 4);
    expect(c.remaining(Side.white), const Duration(minutes: 2, seconds: 52), reason: 'white is frozen');
    expect(c.remaining(Side.black), const Duration(minutes: 2, seconds: 56));
  });

  test('pause freezes both clocks; resume continues the same side', () {
    final c = clock()..start(Side.black);
    now += const Duration(seconds: 30);
    c.pause();
    expect(c.isPaused, isTrue);
    now += const Duration(hours: 2); // e.g. app in the background
    expect(c.remaining(Side.black), const Duration(minutes: 4, seconds: 30));
    c.resume();
    expect(c.runningSide, Side.black);
    now += const Duration(seconds: 30);
    expect(c.remaining(Side.black), const Duration(minutes: 4));
  });

  test('pause and resume are safe to repeat', () {
    final c = clock()..start(Side.white);
    c.pause();
    c.pause();
    c.resume();
    c.resume();
    expect(c.runningSide, Side.white);
  });

  test('time runs out at zero and never goes negative', () {
    final c = clock(minutes: 1)..start(Side.white);
    now += const Duration(seconds: 59, milliseconds: 999);
    expect(c.isFlagged(Side.white), isFalse);
    now += const Duration(milliseconds: 1);
    expect(c.isFlagged(Side.white), isTrue);
    now += const Duration(seconds: 10);
    expect(c.remaining(Side.white), Duration.zero);
  });

  test('no drift: many short moves add up exactly', () {
    final c = clock(minutes: 10)..start(Side.white);
    var side = Side.white;
    for (var i = 0; i < 1000; i++) {
      now += const Duration(milliseconds: 333);
      c.switchAfterMove(side);
      side = side.opposite;
    }
    // 500 moves each × 333 ms = 166.5 s per side.
    expect(c.remaining(Side.white), const Duration(minutes: 10) - const Duration(milliseconds: 166500));
    expect(c.remaining(Side.black), const Duration(minutes: 10) - const Duration(milliseconds: 166500));
  });

  test('stop freezes the clock for good', () {
    final c = clock()..start(Side.white);
    now += const Duration(seconds: 5);
    c.stop();
    now += const Duration(seconds: 50);
    expect(c.remaining(Side.white), const Duration(minutes: 4, seconds: 55));
    c.resume();
    expect(c.isRunning, isFalse);
  });

  test('snapshot and restore give the same times, paused', () {
    final c = clock(minutes: 15, incrementSeconds: 10)..start(Side.white);
    now += const Duration(seconds: 20);
    c.switchAfterMove(Side.white);
    now += const Duration(seconds: 45);

    final json = c.snapshot().toJson();
    final restored = ChessClock.restore(ClockSnapshot.fromJson(json), now: fake);
    expect(restored.remaining(Side.white), const Duration(minutes: 14, seconds: 50));
    expect(restored.remaining(Side.black), const Duration(minutes: 14, seconds: 15));
    expect(restored.increment, const Duration(seconds: 10));
    expect(restored.isPaused, isTrue);

    now += const Duration(minutes: 5); // time passes while the game is closed
    expect(restored.remaining(Side.black), const Duration(minutes: 14, seconds: 15));
    restored.resume();
    expect(restored.runningSide, Side.black);
  });
}
