import '../../chess/models/board_position.dart';
import '../../chess/models/chess_move.dart';
import '../../chess/models/piece.dart';
import '../../chess/models/square.dart';
import '../result/game_result.dart';

/// Step-by-step view of a finished game for the Review screen.
///
/// Positions are indexed by half-move ("ply"): 0 is the starting position,
/// `ply` is the position after the ply-th move. Each position is read from
/// the FEN the rules library recorded when the move was played, so the review
/// shows exactly what was on the board.
class GameReview {
  GameReview(this.result)
      : _startFen = result.config.startFen ?? BoardPosition.startFen,
        _positions = List.filled(result.moves.length + 1, null);

  final GameResult result;
  final String _startFen;
  final List<BoardPosition?> _positions;

  List<MoveRecord> get moves => result.moves;

  /// Index of the final position.
  int get lastPly => moves.length;

  BoardPosition positionAt(int ply) => _positions[ply] ??=
      BoardPosition.fromFen(ply == 0 ? _startFen : moves[ply - 1].fenAfter);

  /// The move that led to position [ply] (`null` for the start).
  MoveRecord? moveAt(int ply) => ply == 0 ? null : moves[ply - 1];

  List<String> get _startFields => _startFen.split(' ');

  /// The first move of the game was Black's (game set up from a position).
  bool get _blackStarts => _startFields.length > 1 && _startFields[1] == 'b';

  int get _firstMoveNumber => _startFields.length > 5 ? int.tryParse(_startFields[5]) ?? 1 : 1;

  /// Half-moves counted from a White move, so even = White.
  int _slot(int ply) => ply - 1 + (_blackStarts ? 1 : 0);

  /// Side that played the move leading to position [ply] (ply ≥ 1).
  Side moverAt(int ply) => _slot(ply).isEven ? Side.white : Side.black;

  /// Move number in the usual notation (ply ≥ 1): 1. e4 e5 are both move 1.
  int moveNumberAt(int ply) => _firstMoveNumber + _slot(ply) ~/ 2;

  /// Side to move in position [ply].
  Side sideToMoveAt(int ply) => ply == 0
      ? (_blackStarts ? Side.black : Side.white)
      : moverAt(ply).opposite;

  /// Text under the board, as in the mockup: "Move 18  Qd4". Black's moves
  /// get an ellipsis: "Move 18  … Nf6".
  String labelAt(int ply) {
    final move = moveAt(ply);
    if (move == null) return 'Start position';
    final dots = moverAt(ply) == Side.black ? '… ' : '';
    return 'Move ${moveNumberAt(ply)}  $dots${move.san}';
  }

  /// Short label for the move list: "1. e4", "e5" (or "1… e5" when a game
  /// starts with Black).
  String chipLabelAt(int ply) {
    final san = moveAt(ply)!.san;
    if (moverAt(ply) == Side.white) return '${moveNumberAt(ply)}. $san';
    return ply == 1 ? '${moveNumberAt(ply)}… $san' : san;
  }

  /// Square of the king in check in position [ply], for the red highlight.
  Square? checkSquareAt(int ply) {
    final move = moveAt(ply);
    if (move == null || !move.givesCheck) return null;
    return positionAt(ply).kingOf(sideToMoveAt(ply));
  }
}
