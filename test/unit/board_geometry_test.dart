import 'dart:ui';

import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/models/square.dart';
import 'package:chess_game/shared/widgets/board/board_geometry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const white = BoardGeometry(size: 320, orientation: Side.white);
  const black = BoardGeometry(size: 320, orientation: Side.black);

  test('white orientation: a1 bottom-left, h8 top-right', () {
    expect(white.rectOf(Square.parse('a1')), const Rect.fromLTWH(0, 280, 40, 40));
    expect(white.rectOf(Square.parse('h8')), const Rect.fromLTWH(280, 0, 40, 40));
  });

  test('black orientation: h8 bottom-left, a1 top-right', () {
    expect(black.rectOf(Square.parse('h8')), const Rect.fromLTWH(0, 280, 40, 40));
    expect(black.rectOf(Square.parse('a1')), const Rect.fromLTWH(280, 0, 40, 40));
  });

  test('touch mapping round-trips every square in both orientations', () {
    for (final g in [white, black]) {
      for (final square in Square.all) {
        final rect = g.rectOf(square);
        expect(g.squareAt(rect.center), square);
        expect(g.squareAt(rect.topLeft), square, reason: 'edge belongs to its square');
        expect(g.squareAt(rect.bottomRight - const Offset(0.01, 0.01)), square);
      }
    }
  });

  test('points outside the board map to null', () {
    expect(white.squareAt(const Offset(-1, 10)), isNull);
    expect(white.squareAt(const Offset(10, 320)), isNull);
    expect(white.squareAt(const Offset(320, 0)), isNull);
  });

  test('squares tile the board exactly with no gaps or overlaps', () {
    const g = BoardGeometry(size: 333, orientation: Side.white);
    var area = 0.0;
    for (final s in Square.all) {
      area += g.rectOf(s).width * g.rectOf(s).height;
    }
    expect(area, closeTo(333 * 333, 0.001));
  });
}
