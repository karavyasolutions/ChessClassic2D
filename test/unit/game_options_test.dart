import 'dart:math';

import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/shared/widgets/game/clock_display.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Difficulty help rules (agreed spec)', () {
    test('undo only on Beginner and Easy', () {
      expect(Difficulty.values.where((d) => d.allowsUndo), [Difficulty.beginner, Difficulty.easy]);
    });

    test('hints: unlimited Beginner/Easy, 3 on Medium, none on Hard', () {
      expect(Difficulty.beginner.hintLimit, isNull);
      expect(Difficulty.easy.hintLimit, isNull);
      expect(Difficulty.medium.hintLimit, 3);
      expect(Difficulty.hard.hintLimit, 0);
      expect(Difficulty.hard.allowsHints, isFalse);
    });

    test('only Beginner forces legal-move dots', () {
      expect(Difficulty.values.where((d) => d.forcesLegalMoves), [Difficulty.beginner]);
    });
  });

  test('ColorChoice resolves fixed sides and randomises both ways', () {
    expect(ColorChoice.white.resolve(), Side.white);
    expect(ColorChoice.black.resolve(), Side.black);
    final random = Random(42);
    final sides = {for (var i = 0; i < 50; i++) ColorChoice.random.resolve(random)};
    expect(sides, {Side.white, Side.black});
  });

  test('time controls', () {
    expect(TimeControl.defaultValue.initial, const Duration(minutes: 10));
    expect(TimeControl.none.isTimed, isFalse);
    expect(TimeControl.values.where((t) => t.isTimed), hasLength(TimeControl.values.length - 1));
  });

  test('clock formatting', () {
    expect(formatClock(const Duration(minutes: 10)), '10:00');
    expect(formatClock(const Duration(minutes: 3, seconds: 5)), '3:05');
    expect(formatClock(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
    expect(formatClock(const Duration(seconds: 9, milliseconds: 450)), '0:09.4');
    expect(formatClock(const Duration(seconds: -3)), '0:00.0');
  });
}
