import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/board_theme.dart';
import '../../../shared/widgets/board/chess_board.dart';
import '../piece_demos.dart';

/// A board that plays a [PieceDemo] on a loop: the piece's possible moves
/// are shown as dots, then it moves to the next square.
///
/// Tapping the board steps forward by hand. When the system asks for reduced
/// motion, the demo doesn't play by itself; tapping still works.
class PieceDemoBoard extends StatefulWidget {
  const PieceDemoBoard({super.key, required this.demo, this.theme = BoardTheme.defaultTheme});

  final PieceDemo demo;
  final BoardTheme theme;

  /// Time each position stays on screen while auto-playing.
  static const stepInterval = Duration(milliseconds: 1500);

  /// Demo moves slide slower than game moves so they are easy to follow.
  static const slideDuration = Duration(milliseconds: 450);

  @override
  State<PieceDemoBoard> createState() => _PieceDemoBoardState();
}

class _PieceDemoBoardState extends State<PieceDemoBoard> {
  int _step = 0;
  int _animationId = 0;
  BoardMoveAnimation? _animation;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final autoPlay = !MediaQuery.disableAnimationsOf(context);
    if (autoPlay && _timer == null) {
      _timer = Timer.periodic(PieceDemoBoard.stepInterval, (_) => _next());
    } else if (!autoPlay) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _next() {
    if (!mounted) return;
    setState(() {
      if (_step < widget.demo.steps) {
        final movement = widget.demo.movementTo(_step + 1);
        final captured = widget.demo.positionAfter(_step)[movement.to];
        _step++;
        _animation = BoardMoveAnimation(
          id: ++_animationId,
          movements: [movement],
          captured: captured,
          capturedOn: captured == null ? null : movement.to,
        );
      } else {
        // Back to the start (captured pieces reappear) without sliding.
        _step = 0;
        _animation = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final demo = widget.demo;
    final position = demo.positionAfter(_step);
    final square = demo.squareAfter(_step);
    final last = _step == 0 ? null : demo.movementTo(_step);

    return Semantics(
      label: '${demo.name} demonstration board. Tap to show the next move.',
      child: ChessBoard(
        position: position,
        theme: widget.theme,
        showCoordinates: false,
        animationDuration: PieceDemoBoard.slideDuration,
        moveAnimation: _animation,
        highlights: BoardHighlights(
          selected: square,
          lastMoveFrom: last?.from,
          legalTargets: demoTargets(position, square),
        ),
        onSquareTap: (_) => _next(),
      ),
    );
  }
}
