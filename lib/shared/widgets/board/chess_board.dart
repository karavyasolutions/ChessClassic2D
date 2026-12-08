import 'package:flutter/widgets.dart';

import '../../../chess/models/board_position.dart';
import '../../../chess/models/piece.dart';
import '../../../chess/models/square.dart';
import '../../../core/theme/board_theme.dart';
import 'board_geometry.dart';
import 'piece_view.dart';

/// Highlights drawn under the pieces.
@immutable
class BoardHighlights {
  const BoardHighlights({
    this.selected,
    this.lastMoveFrom,
    this.lastMoveTo,
    this.check,
    this.legalTargets = const {},
    this.hintFrom,
    this.hintTo,
  });

  final Square? selected;
  final Square? lastMoveFrom;
  final Square? lastMoveTo;

  /// Square of a king in check (drawn red).
  final Square? check;

  /// Legal destinations of the selected piece (dots / capture rings).
  final Set<Square> legalTargets;

  final Square? hintFrom;
  final Square? hintTo;

  static const none = BoardHighlights();
}

/// A square 8x8 chessboard that sizes itself to the largest square fitting
/// its constraints.
///
/// Phase 1 renders positions and highlights. Tap / drag input is added in
/// Phase 2 on top of [BoardGeometry], which already maps touches to squares.
class ChessBoard extends StatelessWidget {
  const ChessBoard({
    super.key,
    required this.position,
    this.orientation = Side.white,
    this.highlights = BoardHighlights.none,
    this.theme = BoardTheme.classic,
    this.showCoordinates = true,
    this.showBorder = true,
  });

  final BoardPosition position;
  final Side orientation;
  final BoardHighlights highlights;
  final BoardTheme theme;
  final bool showCoordinates;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxSide = constraints.biggest.shortestSide;
        final border = showBorder ? (maxSide / 160).clamp(1.0, 3.0) : 0.0;
        // Whole-pixel square size keeps every square identical.
        final squareSize = ((maxSide - border * 2) / 8).floorToDouble();
        final boardSize = squareSize * 8;
        final geometry = BoardGeometry(size: boardSize, orientation: orientation);

        return Center(
          child: Container(
            padding: EdgeInsets.all(border),
            color: showBorder ? theme.border : null,
            child: SizedBox.square(
              dimension: boardSize,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _BoardPainter(
                          geometry: geometry,
                          theme: theme,
                          highlights: highlights,
                          occupied: position.pieces.keys.toSet(),
                          showCoordinates: showCoordinates,
                        ),
                      ),
                    ),
                  ),
                  for (final entry in position.pieces.entries)
                    Positioned.fromRect(
                      key: ValueKey('${entry.key.name}-${entry.value.fenChar}'),
                      rect: geometry.rectOf(entry.key),
                      child: Padding(
                        padding: EdgeInsets.all(squareSize * 0.04),
                        child: PieceView(
                          piece: entry.value,
                          size: squareSize,
                          set: theme.pieceSet,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.geometry,
    required this.theme,
    required this.highlights,
    required this.occupied,
    required this.showCoordinates,
  });

  final BoardGeometry geometry;
  final BoardTheme theme;
  final BoardHighlights highlights;
  final Set<Square> occupied;
  final bool showCoordinates;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final s = geometry.squareSize;

    for (final square in Square.all) {
      paint.color = square.isLight ? theme.lightSquare : theme.darkSquare;
      canvas.drawRect(geometry.rectOf(square), paint);
    }

    void fill(Square? square, Color color) {
      if (square == null) return;
      canvas.drawRect(geometry.rectOf(square), Paint()..color = color);
    }

    fill(highlights.lastMoveFrom, theme.lastMove);
    fill(highlights.lastMoveTo, theme.lastMove);
    fill(highlights.hintFrom, theme.hint);
    fill(highlights.hintTo, theme.hint);
    fill(highlights.selected, theme.selected);
    if (highlights.check != null) {
      final rect = geometry.rectOf(highlights.check!);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [theme.check, theme.check.withValues(alpha: 0.75)],
          ).createShader(rect),
      );
    }

    if (showCoordinates) _paintCoordinates(canvas, s);

    final dot = Paint()..color = theme.legalMove;
    final ring = Paint()
      ..color = theme.legalMove
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.08;
    for (final target in highlights.legalTargets) {
      final rect = geometry.rectOf(target);
      if (occupied.contains(target)) {
        canvas.drawCircle(rect.center, s * 0.44, ring);
      } else {
        canvas.drawCircle(rect.center, s * 0.16, dot);
      }
    }
  }

  void _paintCoordinates(Canvas canvas, double s) {
    final fontSize = (s * 0.2).clamp(7.0, 14.0);
    final pad = s * 0.05;
    for (var i = 0; i < 8; i++) {
      // Files along the bottom row, ranks along the left column.
      final bottom = geometry.orientation == Side.white ? Square(i, 0) : Square(7 - i, 7);
      final left = geometry.orientation == Side.white ? Square(0, i) : Square(7, 7 - i);

      final fileRect = geometry.rectOf(bottom);
      _text(canvas, bottom.fileName, fontSize, theme.labelOn(bottom.isLight),
          (size) => Offset(fileRect.right - size.width - pad, fileRect.bottom - size.height - pad / 2));

      final rankRect = geometry.rectOf(left);
      _text(canvas, left.rankName, fontSize, theme.labelOn(left.isLight),
          (size) => Offset(rankRect.left + pad, rankRect.top + pad / 2));
    }
  }

  void _text(Canvas canvas, String text, double fontSize, Color color, Offset Function(Size) at) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, at(painter.size));
    painter.dispose();
  }

  @override
  bool shouldRepaint(_BoardPainter old) =>
      old.geometry.size != geometry.size ||
      old.geometry.orientation != geometry.orientation ||
      old.theme != theme ||
      old.highlights != highlights ||
      old.showCoordinates != showCoordinates ||
      !_setEquals(old.occupied, occupied);

  static bool _setEquals(Set<Square> a, Set<Square> b) => a.length == b.length && a.containsAll(b);
}
