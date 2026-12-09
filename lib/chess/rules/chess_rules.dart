import '../models/board_position.dart';
import '../models/chess_move.dart';
import '../models/game_outcome.dart';
import '../models/piece.dart';
import '../models/square.dart';

/// Chess rules, independent of any rules library.
///
/// The app talks only to this interface; `BishopRules` implements it with the
/// MIT-licensed `bishop` package. Swapping the library means writing another
/// implementation and changing one provider — no UI or game code changes.
abstract interface class ChessRules {
  /// Starts a game from [fen], or the standard position when `null`.
  ///
  /// Throws [FormatException] if [fen] is not a legal chess position.
  RulesGame newGame({String? fen});
}

/// One game in progress: the current position plus its history.
///
/// Mutable: [play] and [undo] change it. Callers that need immutable
/// snapshots (the UI state) copy the values they need.
abstract interface class RulesGame {
  /// Position the game started from.
  String get startFen;

  /// Current position.
  String get fen;
  BoardPosition get board;
  Side get turn;

  /// The side to move is in check.
  bool get inCheck;

  /// Every legal move in the current position (empty once the game is over).
  List<ChessMove> get legalMoves;

  /// Moves played so far, oldest first.
  List<MoveRecord> get history;

  /// How the game ended by the rules of the board (checkmate, stalemate,
  /// repetition, fifty-move rule, insufficient material), or `null` while it
  /// is still going. Resignation, agreement and timeout are decided by the
  /// game controller, not by the position.
  GameOutcome? get outcome;

  /// Plays [move]. Returns `null` (and changes nothing) if the move is
  /// illegal or the game is over.
  MoveRecord? play(ChessMove move);

  /// Takes back the last move. Returns it, or `null` if there is none.
  /// (Used by tests; players can't take moves back.)
  MoveRecord? undo();

  /// [move] in standard notation (`Nf3`, `exd5`, `O-O`, `e8=Q+`) without
  /// playing it, or `null` if it is illegal here.
  String? sanOf(ChessMove move);
}

extension RulesGameQueries on RulesGame {
  /// Legal moves of the piece on [square].
  Iterable<ChessMove> movesFrom(Square square) => legalMoves.where((m) => m.from == square);

  /// Legal moves from [from] to [to]: none, one, or four (a promotion).
  List<ChessMove> movesBetween(Square from, Square to) =>
      legalMoves.where((m) => m.from == from && m.to == to).toList();
}
