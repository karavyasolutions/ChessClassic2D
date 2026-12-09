import 'package:flutter/widgets.dart';

import '../../../chess/models/board_position.dart';
import '../../../chess/models/piece.dart';
import '../../../core/theme/board_theme.dart';
import 'chess_board.dart';
import 'piece_view.dart';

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
/// Pieces fade and rise in when [animate] is true. Drawn in the player's
/// chosen [theme], so the art matches their board.
class BoardIllustration extends StatelessWidget {
  const BoardIllustration({super.key, required this.pieces, this.animate = true, this.theme = BoardTheme.defaultTheme});

  final List<IllustrationPiece> pieces;
  final bool animate;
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
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: animate ? 0 : 1, end: 1),
                    duration: Duration(milliseconds: 500 + i * 180),
                    curve: Curves.easeOutBack,
                    builder: (context, t, child) => Opacity(
                      opacity: t.clamp(0, 1),
                      child: Transform.translate(offset: Offset(0, (1 - t) * 24), child: child),
                    ),
                    child: PieceView(piece: p.piece, size: size * p.scale, set: theme.pieceSet),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
