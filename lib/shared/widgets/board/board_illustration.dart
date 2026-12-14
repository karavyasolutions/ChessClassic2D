import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../chess/models/board_position.dart';
import '../../../chess/models/piece.dart';
import '../../../core/theme/board_theme.dart';
import 'chess_board.dart';
import 'piece_view.dart';

/// Whether decorative pieces may loop their idle float. The loop never ends,
/// so widget tests override this to false to let `pumpAndSettle` finish.
final idleAnimationsProvider = Provider<bool>((ref) => true);

/// A large decorative piece placed on a [BoardIllustration].
class IllustrationPiece {
  const IllustrationPiece(this.piece, this.alignment, this.scale);

  final Piece piece;

  /// Where the piece's centre sits on the board (-1..1).
  final Alignment alignment;

  /// Piece size as a fraction of the board size.
  final double scale;
}

/// Empty board with oversized pieces standing on it (Splash and Home art).
/// Pieces fade and rise in when [animate] is true. [floatPieces] adds a gentle
/// idle motion for decorative pieces. Drawn in the player's chosen [theme].
class BoardIllustration extends StatelessWidget {
  const BoardIllustration({super.key, required this.pieces, this.animate = true, this.floatPieces = false, this.theme = BoardTheme.defaultTheme});

  final List<IllustrationPiece> pieces;
  final bool animate;
  final bool floatPieces;
  final BoardTheme theme;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.maxWidth;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ChessBoard(position: const BoardPosition({}), theme: theme, showCoordinates: false),
              ),
              for (final (i, p) in pieces.indexed)
                Align(
                  alignment: p.alignment,
                  child: _IllustrationPieceView(
                    piece: p.piece,
                    size: size * p.scale,
                    set: theme.pieceSet,
                    animate: animate,
                    float: floatPieces,
                    delay: i * 180,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _IllustrationPieceView extends ConsumerStatefulWidget {
  const _IllustrationPieceView({required this.piece, required this.size, required this.set, required this.animate, required this.float, required this.delay});

  final Piece piece;
  final double size;
  final String set;
  final bool animate;
  final bool float;
  final int delay;

  @override
  ConsumerState<_IllustrationPieceView> createState() => _IllustrationPieceViewState();
}

class _IllustrationPieceViewState extends ConsumerState<_IllustrationPieceView> with SingleTickerProviderStateMixin {
  bool _didStartFloat = false;
  late final AnimationController _floatController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didStartFloat &&
        widget.float &&
        !MediaQuery.disableAnimationsOf(context) &&
        ref.read(idleAnimationsProvider)) {
      _didStartFloat = true;
      Future<void>.delayed(Duration(milliseconds: 900 + widget.delay), () {
        if (mounted) _floatController.repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final piece = PieceView(piece: widget.piece, size: widget.size, set: widget.set);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: widget.animate ? 0 : 1, end: 1),
      duration: Duration(milliseconds: 500 + widget.delay),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.translate(offset: Offset(0, (1 - t) * 24), child: child),
      ),
      child: widget.float
          ? AnimatedBuilder(
              animation: _floatController,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, -4 * Curves.easeInOut.transform(_floatController.value)),
                child: child,
              ),
              child: piece,
            )
          : piece,
    );
  }
}
