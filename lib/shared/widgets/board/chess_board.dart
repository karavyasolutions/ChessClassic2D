import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../../chess/models/board_position.dart';
import '../../../chess/models/chess_move.dart';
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

  @override
  bool operator ==(Object other) =>
      other is BoardHighlights &&
      other.selected == selected &&
      other.lastMoveFrom == lastMoveFrom &&
      other.lastMoveTo == lastMoveTo &&
      other.check == check &&
      other.hintFrom == hintFrom &&
      other.hintTo == hintTo &&
      other.legalTargets.length == legalTargets.length &&
      other.legalTargets.containsAll(legalTargets);

  @override
  int get hashCode => Object.hash(selected, lastMoveFrom, lastMoveTo, check, hintFrom, hintTo, legalTargets.length);
}

/// Pieces to slide into place after a move. A new [id] starts a new
/// animation; the board shows [movements] gliding from their start squares.
@immutable
class BoardMoveAnimation {
  const BoardMoveAnimation({required this.id, required this.movements, this.captured, this.capturedOn});

  final int id;
  final List<PieceMovement> movements;

  /// A piece taken by this move: it fades and shrinks on [capturedOn] while
  /// the capturing piece slides in.
  final Piece? captured;
  final Square? capturedOn;
}

/// A square 8x8 chessboard that sizes itself to the largest square fitting
/// its constraints.
///
/// Without callbacks it is a static picture (splash, previews). With
/// [onSquareTap] / [onDragStart] / [onDrop] it takes tap-to-move and
/// drag-and-drop input; every touch goes through [BoardGeometry], so input
/// matches the drawing in both orientations.
class ChessBoard extends StatefulWidget {
  const ChessBoard({
    super.key,
    required this.position,
    this.orientation = Side.white,
    this.highlights = BoardHighlights.none,
    this.theme = BoardTheme.defaultTheme,
    this.showCoordinates = true,
    this.showBorder = true,
    this.moveAnimation,
    this.animationDuration = moveDuration,
    this.onSquareTap,
    this.onDragStart,
    this.onDrop,
  });

  final BoardPosition position;
  final Side orientation;
  final BoardHighlights highlights;
  final BoardTheme theme;
  final bool showCoordinates;
  final bool showBorder;
  final BoardMoveAnimation? moveAnimation;

  /// How long a [moveAnimation] slide takes.
  final Duration animationDuration;

  final ValueChanged<Square>? onSquareTap;

  /// Asked when a drag begins on a square; return `true` to pick the piece up.
  final bool Function(Square square)? onDragStart;

  /// A dragged piece was released over [to] (`null` = outside the board).
  final void Function(Square from, Square? to)? onDrop;

  bool get interactive => onSquareTap != null || onDragStart != null;

  static const moveDuration = Duration(milliseconds: 200);

  /// How long a king shakes when it is put in check.
  static const shakeDuration = Duration(milliseconds: 450);

  @override
  State<ChessBoard> createState() => _ChessBoardState();
}

class _ChessBoardState extends State<ChessBoard> with TickerProviderStateMixin {
  late final AnimationController _slide = AnimationController(vsync: this, duration: widget.animationDuration);
  late final CurvedAnimation _curve = CurvedAnimation(parent: _slide, curve: Curves.easeOutCubic);

  /// Shakes the king on [BoardHighlights.check] after the move has landed.
  late final AnimationController _shake = AnimationController(vsync: this, duration: ChessBoard.shakeDuration);

  /// Piece being taken by the current slide, and where.
  Piece? _captured;
  Square? _capturedOn;

  /// Movements currently sliding (destination squares are drawn moving).
  List<PieceMovement> _sliding = const [];

  /// The last piece the user dropped by hand: it must not slide again.
  PieceMovement? _justDropped;

  Square? _dragFrom;
  Offset? _dragPoint;
  Square? _dragOver;

  @override
  void didUpdateWidget(ChessBoard old) {
    super.didUpdateWidget(old);
    _slide.duration = widget.animationDuration;
    final animation = widget.moveAnimation;
    if (animation != null && animation.id != old.moveAnimation?.id) {
      final toSlide = animation.movements.where((m) => m != _justDropped).toList();
      _justDropped = null;
      _captured = animation.captured;
      _capturedOn = animation.capturedOn;
      // A dropped piece doesn't slide, but its capture still fades out.
      if (toSlide.isNotEmpty || _captured != null) {
        _sliding = toSlide;
        _slide.forward(from: 0);
      }
    }
    final check = widget.highlights.check;
    if (check != null && check != old.highlights.check && !MediaQuery.disableAnimationsOf(context)) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _slide.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _endDrag(BoardGeometry geometry) {
    final from = _dragFrom;
    final over = _dragPoint == null ? null : geometry.squareAt(_dragPoint!);
    setState(() {
      _dragFrom = null;
      _dragPoint = null;
      _dragOver = null;
    });
    if (from == null) return;
    if (over != null && over != from) _justDropped = PieceMovement(from, over);
    widget.onDrop?.call(from, over);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxSide = constraints.biggest.shortestSide;
        final theme = widget.theme;
        final framed = widget.showBorder && theme.frame != null;
        // Wide frames (wood, marble) carry the coordinates; others are a
        // thin edge.
        final wideFrame = framed && theme.hasWideFrame;
        final border = wideFrame
            ? (maxSide * theme.frameWidth).floorToDouble()
            : framed
            ? (maxSide / 160).clamp(1.0, 3.0)
            : 0.0;
        final coordinatesOnFrame = widget.showCoordinates && wideFrame;
        // Whole-pixel square size keeps every square identical.
        final squareSize = ((maxSide - border * 2) / 8).floorToDouble();
        final boardSize = squareSize * 8;
        final geometry = BoardGeometry(size: boardSize, orientation: widget.orientation);
        // Rounded corners scale down on small boards (previews).
        final radius = widget.theme.radius.clamp(0.0, boardSize * 0.04);

        Widget board = SizedBox.square(
          dimension: boardSize,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(radius),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (theme.texture != null)
                          // The checker pattern is symmetric under a half
                          // turn, so a flipped board needs no flipped image.
                          Image.asset(
                            theme.texture!,
                            key: const ValueKey('board-texture'),
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.medium,
                            gaplessPlayback: true,
                            excludeFromSemantics: true,
                            // While loading (or if missing) the flat colours show.
                            frameBuilder: (context, child, frame, sync) =>
                                frame == null && !sync ? _FlatSquares(geometry: geometry, theme: theme) : child,
                            errorBuilder: (context, error, stack) => _FlatSquares(geometry: geometry, theme: theme),
                          ),
                        CustomPaint(
                          painter: _BoardPainter(
                            geometry: geometry,
                            theme: theme,
                            highlights: widget.highlights,
                            occupied: widget.position.pieces.keys.toSet(),
                            showCoordinates: widget.showCoordinates && !coordinatesOnFrame,
                            dragOver: _dragOver,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_captured != null && _capturedOn != null) _capturedGhost(geometry),
              ..._pieces(geometry),
              if (_dragFrom != null && _dragPoint != null) _floatingPiece(geometry),
            ],
          ),
        );

        if (widget.interactive) board = _withInput(board, geometry);

        Widget framedBoard = Container(
          padding: EdgeInsets.all(border),
          decoration: widget.showBorder
              ? BoxDecoration(
                  color: theme.frame,
                  image: framed && theme.frameTexture != null
                      ? DecorationImage(image: AssetImage(theme.frameTexture!), fit: BoxFit.cover)
                      : null,
                  borderRadius: BorderRadius.circular(radius + border),
                  boxShadow: [BoxShadow(color: theme.glow, blurRadius: 28, spreadRadius: 1)],
                )
              : null,
          child: board,
        );
        if (coordinatesOnFrame) {
          framedBoard = CustomPaint(
            foregroundPainter: _FrameCoordinatesPainter(geometry: geometry, border: border, theme: theme),
            child: framedBoard,
          );
        }

        // Own layer: banner, clock and button animations around the board
        // don't repaint its squares and pieces.
        return RepaintBoundary(child: Center(child: framedBoard));
      },
    );
  }

  Widget _withInput(Widget board, BoardGeometry geometry) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // The piece follows the finger from the touch point, not from where
      // the drag slop was exceeded.
      dragStartBehavior: DragStartBehavior.down,
      onTapUp: (d) {
        final square = geometry.squareAt(d.localPosition);
        if (square != null) widget.onSquareTap?.call(square);
      },
      onPanStart: (d) {
        final square = geometry.squareAt(d.localPosition);
        if (square == null || widget.position[square] == null) return;
        if (!(widget.onDragStart?.call(square) ?? false)) return;
        setState(() {
          _dragFrom = square;
          _dragPoint = d.localPosition;
          _dragOver = square;
        });
      },
      onPanUpdate: (d) {
        if (_dragFrom == null) return;
        final over = geometry.squareAt(d.localPosition);
        setState(() {
          _dragPoint = d.localPosition;
          _dragOver = over;
        });
      },
      onPanEnd: (_) => _endDrag(geometry),
      onPanCancel: () {
        if (_dragFrom != null) _endDrag(geometry);
      },
      child: board,
    );
  }

  Iterable<Widget> _pieces(BoardGeometry geometry) sync* {
    final inset = geometry.squareSize * 0.04;
    for (final entry in widget.position.pieces.entries) {
      final square = entry.key;
      final piece = PieceView(piece: entry.value, size: geometry.squareSize, set: widget.theme.pieceSet);
      final key = ValueKey('${square.name}-${entry.value.fenChar}');
      final sliding = _sliding.where((m) => m.to == square).firstOrNull;

      if (sliding != null && _slide.isAnimating) {
        final begin = geometry.rectOf(sliding.from);
        final end = geometry.rectOf(square);
        yield AnimatedBuilder(
          key: key,
          animation: _curve,
          builder: (context, child) =>
              Positioned.fromRect(rect: Rect.lerp(begin, end, _curve.value)!.deflate(inset), child: child!),
          child: piece,
        );
      } else if (square == widget.highlights.check && entry.value.kind == PieceKind.king) {
        yield Positioned.fromRect(
          key: key,
          rect: geometry.rectOf(square).deflate(inset),
          child: AnimatedBuilder(
            animation: _shake,
            builder: (context, child) =>
                Transform.translate(offset: Offset(_shakeOffset(_shake.value) * geometry.squareSize, 0), child: child),
            child: piece,
          ),
        );
      } else {
        yield Positioned.fromRect(
          key: key,
          rect: geometry.rectOf(square).deflate(inset),
          // The piece being dragged leaves a faint ghost behind.
          child: Opacity(opacity: square == _dragFrom ? 0.3 : 1, child: piece),
        );
      }
    }
  }

  /// Side-to-side wobble that fades out: 3 swings, at most 12% of a square.
  static double _shakeOffset(double t) {
    if (t == 0 || t == 1) return 0;
    return math.sin(t * 3 * 2 * math.pi) * (1 - t) * 0.12;
  }

  /// The taken piece shrinking and fading under the arriving one.
  Widget _capturedGhost(BoardGeometry geometry) {
    final rect = geometry.rectOf(_capturedOn!);
    return Positioned.fromRect(
      key: const ValueKey('captured-ghost'),
      rect: rect,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _slide,
          builder: (context, child) {
            final t = _slide.isAnimating ? _slide.value : 1.0;
            if (t >= 1) return const SizedBox.shrink();
            return Opacity(
              opacity: 1 - t,
              child: Transform.scale(scale: 1 - 0.45 * t, child: child),
            );
          },
          child: PieceView(piece: _captured!, size: geometry.squareSize, set: widget.theme.pieceSet),
        ),
      ),
    );
  }

  Widget _floatingPiece(BoardGeometry geometry) {
    final piece = widget.position[_dragFrom!]!;
    // Larger than a square and lifted above the finger so it stays visible.
    final size = geometry.squareSize * 1.5;
    final center = _dragPoint! - Offset(0, geometry.squareSize * 0.35);
    return Positioned(
      left: center.dx - size / 2,
      top: center.dy - size / 2,
      width: size,
      height: size,
      child: IgnorePointer(
        child: PieceView(piece: piece, size: size, set: widget.theme.pieceSet),
      ),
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
    this.dragOver,
  });

  final BoardGeometry geometry;
  final BoardTheme theme;
  final BoardHighlights highlights;
  final Set<Square> occupied;
  final bool showCoordinates;
  final Square? dragOver;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final s = geometry.squareSize;

    // Textured themes draw their squares as an image underneath.
    if (theme.texture == null) _paintSquares(canvas, geometry, theme, paint);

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
      // A red glow behind the king, strongest in the middle.
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [theme.check, theme.check.withValues(alpha: 0.85), theme.check.withValues(alpha: 0.25)],
            stops: const [0, 0.55, 1],
          ).createShader(rect),
      );
    }

    if (showCoordinates) _paintCoordinates(canvas, s);

    final dot = Paint()..color = theme.legalMove;
    final ring = Paint()
      ..color = theme.legalMove
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.07;
    for (final target in highlights.legalTargets) {
      final rect = geometry.rectOf(target);
      if (occupied.contains(target)) {
        canvas.drawCircle(rect.center, s * 0.45, ring);
      } else {
        canvas.drawCircle(rect.center, s * 0.16, dot);
      }
    }

    // Square under a dragged piece.
    if (dragOver != null) {
      canvas.drawRect(
        geometry.rectOf(dragOver!).deflate(s * 0.04),
        Paint()
          ..color = theme.dragTarget
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.08,
      );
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
      _text(
        canvas,
        bottom.fileName,
        fontSize,
        theme.labelOn(bottom.isLight),
        (size) => Offset(fileRect.right - size.width - pad, fileRect.bottom - size.height - pad / 2),
      );

      final rankRect = geometry.rectOf(left);
      _text(
        canvas,
        left.rankName,
        fontSize,
        theme.labelOn(left.isLight),
        (size) => Offset(rankRect.left + pad, rankRect.top + pad / 2),
      );
    }
  }

  void _text(Canvas canvas, String text, double fontSize, Color color, Offset Function(Size) at) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontFamily: 'Poppins', fontSize: fontSize, fontWeight: FontWeight.w600, color: color),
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
      old.dragOver != dragOver ||
      !_setEquals(old.occupied, occupied);

  static bool _setEquals(Set<Square> a, Set<Square> b) => a.length == b.length && a.containsAll(b);
}

void _paintSquares(Canvas canvas, BoardGeometry geometry, BoardTheme theme, Paint paint) {
  for (final square in Square.all) {
    paint.color = square.isLight ? theme.lightSquare : theme.darkSquare;
    canvas.drawRect(geometry.rectOf(square), paint);
  }
}

/// Flat squares in the theme's average colours, shown until a texture loads.
class _FlatSquares extends StatelessWidget {
  const _FlatSquares({required this.geometry, required this.theme});

  final BoardGeometry geometry;
  final BoardTheme theme;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _FlatSquaresPainter(geometry, theme));
}

class _FlatSquaresPainter extends CustomPainter {
  _FlatSquaresPainter(this.geometry, this.theme);

  final BoardGeometry geometry;
  final BoardTheme theme;

  @override
  void paint(Canvas canvas, Size size) => _paintSquares(canvas, geometry, theme, Paint());

  @override
  bool shouldRepaint(_FlatSquaresPainter old) => old.theme != theme || old.geometry.size != geometry.size;
}

/// Files and ranks printed on a wide frame, centred on their squares, with a
/// dark shadow so they look engraved.
class _FrameCoordinatesPainter extends CustomPainter {
  _FrameCoordinatesPainter({required this.geometry, required this.border, required this.theme});

  final BoardGeometry geometry;
  final double border;
  final BoardTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final fontSize = (border * 0.62).clamp(7.0, 13.0);
    final color = theme.labelOn(true);
    for (var i = 0; i < 8; i++) {
      final file = geometry.orientation == Side.white ? Square(i, 0) : Square(7 - i, 7);
      final rank = geometry.orientation == Side.white ? Square(0, i) : Square(7, 7 - i);
      final fileRect = geometry.rectOf(file).shift(Offset(border, border));
      final rankRect = geometry.rectOf(rank).shift(Offset(border, border));
      _label(canvas, file.fileName, fontSize, color, Offset(fileRect.center.dx, size.height - border / 2));
      _label(canvas, rank.rankName, fontSize, color, Offset(border / 2, rankRect.center.dy));
    }
  }

  void _label(Canvas canvas, String text, double fontSize, Color color, Offset centre) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: color,
          shadows: const [Shadow(color: Color(0x99000000), offset: Offset(0, 1), blurRadius: 1)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, centre - Offset(painter.width / 2, painter.height / 2));
    painter.dispose();
  }

  @override
  bool shouldRepaint(_FrameCoordinatesPainter old) =>
      old.theme != theme ||
      old.border != border ||
      old.geometry.size != geometry.size ||
      old.geometry.orientation != geometry.orientation;
}
