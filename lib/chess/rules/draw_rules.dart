import '../models/board_position.dart';
import '../models/piece.dart';
import '../models/square.dart';

/// Library-independent draw rules (FIDE Laws of Chess, articles 5.2 and 9).
///
/// Implemented here rather than taken from the rules library because the
/// library's versions are looser than FIDE: it misses same-coloured bishops
/// and counts positions as different when an en-passant capture was not
/// actually possible.
abstract final class DrawRules {
  /// Half-moves without a capture or pawn move that end the game.
  static const fiftyMoveHalfMoves = 100;

  static const repetitionCount = 3;

  /// True when neither side can possibly checkmate (a "dead position"):
  ///
  /// * king against king;
  /// * king and one bishop or one knight against a lone king;
  /// * kings and bishops only, with every bishop on the same square colour.
  ///
  /// King and knight against king and knight is *not* dead: a mate exists if
  /// one side blunders, so play continues (as FIDE requires).
  static bool isInsufficientMaterial(BoardPosition board) {
    final minors = <Square, Piece>{};
    for (final entry in board.pieces.entries) {
      switch (entry.value.kind) {
        case PieceKind.king:
          continue;
        case PieceKind.bishop || PieceKind.knight:
          minors[entry.key] = entry.value;
        case PieceKind.pawn || PieceKind.rook || PieceKind.queen:
          return false;
      }
    }
    if (minors.length <= 1) return true;
    final allBishops = minors.values.every((p) => p.kind == PieceKind.bishop);
    if (!allBishops) return false;
    final colours = minors.keys.map((s) => s.isLight).toSet();
    return colours.length == 1;
  }

  /// Could [side] ever checkmate, with the opponent's help? Decides a
  /// timeout (FIDE 6.9): a flag-fall loses, unless the opponent could never
  /// mate, in which case it is a draw.
  ///
  /// False for a lone king, and for a single minor piece (or bishops all on
  /// one colour) when the defender has nothing that could box its own king in.
  static bool hasMatingMaterial(BoardPosition board, Side side) {
    final own = <Square, Piece>{};
    final theirs = <Square, Piece>{};
    for (final e in board.pieces.entries) {
      if (e.value.kind == PieceKind.king) continue;
      (e.value.side == side ? own : theirs)[e.key] = e.value;
    }
    if (own.isEmpty) return false;
    if (theirs.isNotEmpty) return true;
    if (own.length == 1 && own.values.single.kind != PieceKind.pawn) {
      return own.values.single.kind == PieceKind.rook || own.values.single.kind == PieceKind.queen;
    }
    final bishopsOnly = own.values.every((p) => p.kind == PieceKind.bishop);
    if (bishopsOnly) return own.keys.map((s) => s.isLight).toSet().length > 1;
    return true;
  }

  /// Identifies a position for repetition (FIDE 9.2.3): same pieces on the
  /// same squares, same side to move, same castling rights, and the same
  /// en-passant possibility. [enPassantPossible] must say whether an
  /// en-passant capture is actually legal, not just whether the FEN has a
  /// target square.
  static String repetitionKey(String fen, {required bool enPassantPossible}) {
    final fields = fen.trim().split(RegExp(r'\s+'));
    final placement = fields[0];
    final turn = fields.length > 1 ? fields[1] : 'w';
    final castling = fields.length > 2 ? fields[2] : '-';
    final ep = enPassantPossible && fields.length > 3 ? fields[3] : '-';
    return '$placement $turn $castling $ep';
  }

  /// The FEN half-move clock (moves since the last capture or pawn move).
  static int halfMoveClock(String fen) {
    final fields = fen.trim().split(RegExp(r'\s+'));
    return fields.length > 4 ? int.tryParse(fields[4]) ?? 0 : 0;
  }
}
