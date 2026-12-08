import 'piece.dart';
import 'square.dart';

/// Piece placement only — what the board widget needs to draw.
///
/// This is not a rules engine: it knows nothing about legality, castling or
/// turn order. Game state lives in the rules adapter (Phase 2).
class BoardPosition {
  const BoardPosition(this.pieces);

  static const startFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

  /// Reads the placement field of a FEN string (other fields are ignored).
  factory BoardPosition.fromFen(String fen) {
    final placement = fen.trim().split(' ').first;
    final rows = placement.split('/');
    if (rows.length != 8) throw FormatException('FEN needs 8 ranks: $fen');

    final pieces = <Square, Piece>{};
    for (var i = 0; i < 8; i++) {
      final rank = 7 - i;
      var file = 0;
      for (final c in rows[i].split('')) {
        final empty = int.tryParse(c);
        if (empty != null) {
          file += empty;
        } else {
          if (file > 7) throw FormatException('Rank overflow in FEN: $fen');
          pieces[Square(file, rank)] = Piece.fromFenChar(c);
          file++;
        }
      }
      if (file != 8) throw FormatException('Rank ${rank + 1} has $file files: $fen');
    }
    return BoardPosition(Map.unmodifiable(pieces));
  }

  static final initial = BoardPosition.fromFen(startFen);

  final Map<Square, Piece> pieces;

  Piece? operator [](Square square) => pieces[square];

  Square? kingOf(Side side) {
    for (final e in pieces.entries) {
      if (e.value.kind == PieceKind.king && e.value.side == side) return e.key;
    }
    return null;
  }
}
