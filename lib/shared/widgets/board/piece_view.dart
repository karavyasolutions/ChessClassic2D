import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../chess/models/piece.dart';
import '../../../core/constants/app_assets.dart';

/// Draws one chess piece from the active piece set.
class PieceView extends StatelessWidget {
  const PieceView({super.key, required this.piece, required this.size, this.set = 'classic'});

  final Piece piece;
  final double size;
  final String set;

  @override
  Widget build(BuildContext context) {
    // The SVGs use a square canvas for alignment, but their silhouettes leave
    // quite a bit of horizontal space unused. Widen the artwork consistently
    // so every piece set reads more clearly on the board.
    return Transform.scale(
      alignment: Alignment.center,
      scaleX: 1.22,
      child: SvgPicture.asset(
        AppAssets.piece(piece, set: set),
        width: size,
        height: size,
        fit: BoxFit.contain,
        semanticsLabel: '${piece.side.label} ${piece.kind.label}',
      ),
    );
  }
}

/// Loads every piece of [set] into the SVG cache so the first board draw
/// doesn't pop pieces in one by one. Called from the splash screen.
Future<void> precachePieces({String set = 'classic'}) async {
  final futures = <Future<void>>[];
  for (final side in Side.values) {
    for (final kind in PieceKind.values) {
      final loader = SvgAssetLoader(AppAssets.piece(Piece(side, kind), set: set));
      futures.add(
        svg.cache.putIfAbsent(loader.cacheKey(null), () => loader.loadBytes(null)),
      );
    }
  }
  await Future.wait(futures);
}
