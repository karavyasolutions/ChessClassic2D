import 'dart:ui';

import '../../../chess/models/piece.dart';
import '../../../chess/models/square.dart';

/// Converts between board squares and pixel positions for a board of
/// [size] x [size] logical pixels seen from [orientation]'s side.
///
/// Rendering, tapping and dragging all use this one class, so touch
/// coordinates always match what is drawn — including when flipped.
class BoardGeometry {
  const BoardGeometry({required this.size, required this.orientation});

  final double size;

  /// Side shown at the bottom of the board.
  final Side orientation;

  double get squareSize => size / 8;

  bool get _flipped => orientation == Side.black;

  /// Column (0 = left) at which [square] is drawn.
  int columnOf(Square square) => _flipped ? 7 - square.file : square.file;

  /// Row (0 = top) at which [square] is drawn.
  int rowOf(Square square) => _flipped ? square.rank : 7 - square.rank;

  Rect rectOf(Square square) => Rect.fromLTWH(
        columnOf(square) * squareSize,
        rowOf(square) * squareSize,
        squareSize,
        squareSize,
      );

  /// Square under [point], or `null` if the point is outside the board.
  Square? squareAt(Offset point) {
    if (point.dx < 0 || point.dy < 0 || point.dx >= size || point.dy >= size) return null;
    final column = (point.dx / squareSize).floor().clamp(0, 7);
    final row = (point.dy / squareSize).floor().clamp(0, 7);
    final file = _flipped ? 7 - column : column;
    final rank = _flipped ? row : 7 - row;
    return Square(file, rank);
  }
}
