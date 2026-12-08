import 'piece.dart';
import 'square.dart';

/// A move request: from-square, to-square and (for pawns reaching the last
/// rank) the promotion piece.
///
/// Castling is written as the king's move (`e1g1`), as in UCI.
class ChessMove {
  const ChessMove(this.from, this.to, {this.promotion});

  /// Parses UCI notation such as `e2e4` or `e7e8q`.
  factory ChessMove.parse(String uci) {
    if (uci.length != 4 && uci.length != 5) throw FormatException('Bad UCI move: $uci');
    return ChessMove(
      Square.parse(uci.substring(0, 2)),
      Square.parse(uci.substring(2, 4)),
      promotion: uci.length == 5 ? PieceKind.fromLetter(uci[4]) : null,
    );
  }

  final Square from;
  final Square to;
  final PieceKind? promotion;

  String get uci => '${from.name}${to.name}${promotion?.letter.toLowerCase() ?? ''}';

  @override
  bool operator ==(Object other) =>
      other is ChessMove && other.from == from && other.to == to && other.promotion == promotion;

  @override
  int get hashCode => Object.hash(from, to, promotion);

  @override
  String toString() => uci;
}

/// A piece sliding from one square to another as part of a move. Castling
/// produces two (king and rook); the board animates each one.
class PieceMovement {
  const PieceMovement(this.from, this.to);

  final Square from;
  final Square to;

  @override
  bool operator ==(Object other) => other is PieceMovement && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}

/// A move that has been played, with everything the UI, history and saved
/// games need. Produced by the rules adapter, never built by hand.
class MoveRecord {
  const MoveRecord({
    required this.move,
    required this.san,
    required this.piece,
    required this.fenAfter,
    this.captured,
    this.capturedOn,
    this.isCastling = false,
    this.isEnPassant = false,
    this.givesCheck = false,
    this.givesMate = false,
  });

  final ChessMove move;

  /// Standard Algebraic Notation, e.g. `Nxe5+`, `O-O`, `e8=Q#`.
  final String san;

  /// The piece that moved (a pawn for promotions).
  final Piece piece;

  /// Piece removed by this move, if any.
  final Piece? captured;

  /// Square the captured piece stood on (differs from [move.to] for
  /// en passant).
  final Square? capturedOn;

  final bool isCastling;
  final bool isEnPassant;
  final bool givesCheck;
  final bool givesMate;

  final String fenAfter;

  bool get isCapture => captured != null;
  bool get isPromotion => move.promotion != null;

  Side get side => piece.side;

  /// Pieces that slide on the board for this move.
  List<PieceMovement> get movements {
    final king = PieceMovement(move.from, move.to);
    if (!isCastling) return [king];
    final rank = move.from.rank;
    final kingside = move.to.file > move.from.file;
    return [
      king,
      kingside
          ? PieceMovement(Square(7, rank), Square(5, rank))
          : PieceMovement(Square(0, rank), Square(3, rank)),
    ];
  }

  @override
  String toString() => san;
}
