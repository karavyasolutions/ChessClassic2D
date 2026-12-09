import 'package:flutter/foundation.dart';

import '../../../chess/models/board_position.dart';
import '../../../chess/models/chess_move.dart';
import '../../../chess/models/game_outcome.dart';
import '../../../chess/models/piece.dart';
import '../../../chess/models/square.dart';
import '../../../core/constants/game_options.dart';

/// A pawn move waiting for the player to pick the promotion piece.
@immutable
class PendingPromotion {
  const PendingPromotion(this.from, this.to, this.side);

  final Square from;
  final Square to;
  final Side side;
}

/// A suggested move for the player, shown on the board.
@immutable
class HintSuggestion {
  const HintSuggestion(this.move, this.san);

  final ChessMove move;

  /// The move in standard notation, e.g. `Nf3`.
  final String san;
}

/// Immutable snapshot of a game, rebuilt after every change. Widgets read
/// this; only [GameController] creates it.
@immutable
class GameState {
  const GameState({
    required this.config,
    required this.board,
    required this.turn,
    required this.inCheck,
    required this.history,
    required this.legalMoves,
    this.outcome,
    this.selected,
    this.promotion,
    this.thinking = false,
    this.paused = false,
    this.hint,
    this.hintLoading = false,
    this.hintsUsed = 0,
    this.drawOfferPending = false,
    this.drawOfferBlockedUntil = 0,
  });

  final GameConfig config;
  final BoardPosition board;
  final Side turn;

  /// The side to move is in check.
  final bool inCheck;

  final List<MoveRecord> history;

  /// Legal moves in this position, grouped by the square they start from.
  final Map<Square, List<ChessMove>> legalMoves;

  final GameOutcome? outcome;

  /// Square of the piece the player has picked up.
  final Square? selected;

  final PendingPromotion? promotion;

  /// The computer is choosing its move.
  final bool thinking;

  /// Clocks are stopped (game menu open or app in the background).
  final bool paused;

  /// The move suggested by the last hint, until the player moves.
  final HintSuggestion? hint;

  /// The engine is working out a hint.
  final bool hintLoading;

  final int hintsUsed;

  /// The computer is deciding whether to accept a draw offer.
  final bool drawOfferPending;

  /// After a declined offer, no new offer until the game reaches this many
  /// half-moves.
  final int drawOfferBlockedUntil;

  bool get isOver => outcome != null;

  /// A human may move the side to move (not the computer's turn).
  bool get humanToMove => !config.vsComputer || turn == config.humanSide;

  /// Hints allowed per game: `null` = unlimited, `0` = none. Two-player
  /// games have no hints.
  int? get hintLimit => config.vsComputer ? config.difficulty!.hintLimit : 0;

  bool get hintsAllowed => hintLimit != 0;

  /// Hints still available; `null` = unlimited.
  int? get hintsLeft {
    final limit = hintLimit;
    return limit == null ? null : (limit - hintsUsed).clamp(0, limit);
  }

  bool get _canAct => !isOver && !paused && promotion == null && !drawOfferPending;

  bool get canRequestHint =>
      _canAct && hintsAllowed && hintsLeft != 0 && humanToMove && !hintLoading && hint == null;

  bool get canOfferDraw => _canAct && humanToMove && history.length >= drawOfferBlockedUntil;

  bool get canResign => _canAct;

  MoveRecord? get lastMove => history.isEmpty ? null : history.last;

  /// Square of the king in check, for the red highlight.
  Square? get checkSquare => inCheck ? board.kingOf(turn) : null;

  /// Destinations of the selected piece.
  Set<Square> get targets =>
      selected == null ? const {} : {for (final m in legalMoves[selected] ?? const <ChessMove>[]) m.to};

  bool canMoveFrom(Square square) => legalMoves.containsKey(square);

  /// Opponent pieces [side] has captured, cheapest first.
  List<Piece> capturedBy(Side side) {
    final pieces = [
      for (final r in history)
        if (r.side == side && r.captured != null) r.captured!,
    ];
    pieces.sort((a, b) => a.kind.index.compareTo(b.kind.index));
    return pieces;
  }

  /// Material lead of [side] in pawns (0 if level or behind).
  int materialLead(Side side) {
    var balance = 0;
    for (final piece in board.pieces.values) {
      final value = pieceValue(piece.kind);
      balance += piece.side == side ? value : -value;
    }
    return balance > 0 ? balance : 0;
  }

  static int pieceValue(PieceKind kind) => switch (kind) {
        PieceKind.pawn => 1,
        PieceKind.knight || PieceKind.bishop => 3,
        PieceKind.rook => 5,
        PieceKind.queen => 9,
        PieceKind.king => 0,
      };

  GameState copyWith({
    Square? Function()? selected,
    PendingPromotion? Function()? promotion,
    bool? thinking,
    bool? paused,
    HintSuggestion? Function()? hint,
    bool? hintLoading,
    int? hintsUsed,
    bool? drawOfferPending,
    int? drawOfferBlockedUntil,
  }) =>
      GameState(
        config: config,
        board: board,
        turn: turn,
        inCheck: inCheck,
        history: history,
        legalMoves: legalMoves,
        outcome: outcome,
        selected: selected == null ? this.selected : selected(),
        promotion: promotion == null ? this.promotion : promotion(),
        thinking: thinking ?? this.thinking,
        paused: paused ?? this.paused,
        hint: hint == null ? this.hint : hint(),
        hintLoading: hintLoading ?? this.hintLoading,
        hintsUsed: hintsUsed ?? this.hintsUsed,
        drawOfferPending: drawOfferPending ?? this.drawOfferPending,
        drawOfferBlockedUntil: drawOfferBlockedUntil ?? this.drawOfferBlockedUntil,
      );
}
