import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../chess/models/chess_move.dart';
import '../../../chess/models/piece.dart';
import '../../../chess/models/square.dart';
import '../../../chess/rules/bishop_rules.dart';
import '../../../chess/rules/chess_rules.dart';
import '../../../core/constants/game_options.dart';
import '../../../core/services/haptics_service.dart';
import 'game_state.dart';

/// The rules implementation used by the whole app. Replace the library by
/// overriding or changing this one provider.
final chessRulesProvider = Provider<ChessRules>((ref) => const BishopRules());

/// One controller per game screen, keyed by its [GameConfig].
final gameControllerProvider =
    NotifierProvider.autoDispose.family<GameController, GameState, GameConfig>(GameController.new);

/// Turns player input (taps, drags, promotion choices) into legal moves and
/// publishes a new [GameState] after each one.
///
/// All chess decisions go through [RulesGame]; this class never checks
/// piece movement itself.
class GameController extends Notifier<GameState> {
  GameController(this.config);

  final GameConfig config;

  late RulesGame _game;

  @override
  GameState build() {
    _game = ref.read(chessRulesProvider).newGame(fen: config.startFen);
    return _snapshot();
  }

  /// Whether a human may move [side]'s pieces.
  ///
  /// Two players: both sides. Against the computer the engine arrives in
  /// Phase 3; until then the player moves both sides so games can be tested.
  bool humanControls(Side side) => true;

  /// A tap on [square]: select a piece, move the selected piece there, or
  /// clear the selection.
  void tapSquare(Square square) {
    if (state.isOver || state.promotion != null) return;
    final selected = state.selected;
    if (selected != null && state.targets.contains(square)) {
      _attemptMove(selected, square);
      return;
    }
    if (selected == square) {
      _select(null);
    } else if (_canPickUp(square)) {
      _select(square);
      ref.read(hapticsProvider).tap();
    } else {
      _select(null);
    }
  }

  /// Start of a drag on [square]. Returns whether that piece may be dragged.
  bool startDrag(Square square) {
    if (state.isOver || state.promotion != null || !_canPickUp(square)) return false;
    if (state.selected != square) _select(square);
    return true;
  }

  /// A piece dragged from [from] was released over [to] (`null` = off the
  /// board). Illegal drops leave the piece where it was, still selected.
  void drop(Square from, Square? to) {
    if (to == null || to == from) return;
    if (!_attemptMove(from, to)) _select(from);
  }

  /// Finishes a pending promotion with the chosen piece.
  void promote(PieceKind kind) {
    final pending = state.promotion;
    if (pending == null) return;
    _play(ChessMove(pending.from, pending.to, promotion: kind));
  }

  /// The player closed the promotion picker: the pawn stays where it was.
  void cancelPromotion() {
    if (state.promotion == null) return;
    state = state.copyWith(promotion: () => null, selected: () => null);
  }

  /// Starts the same game again from the beginning.
  void restart() {
    _game = ref.read(chessRulesProvider).newGame(fen: config.startFen);
    state = _snapshot();
  }

  bool _canPickUp(Square square) {
    final piece = state.board[square];
    return piece != null &&
        piece.side == state.turn &&
        humanControls(piece.side) &&
        state.canMoveFrom(square);
  }

  /// Returns false if no legal move goes from [from] to [to].
  bool _attemptMove(Square from, Square to) {
    final moves = _game.movesBetween(from, to);
    if (moves.isEmpty) return false;
    if (moves.length > 1) {
      // Only promotions have several moves between the same two squares.
      state = state.copyWith(
        selected: () => from,
        promotion: () => PendingPromotion(from, to, state.turn),
      );
      return true;
    }
    _play(moves.single);
    return true;
  }

  void _play(ChessMove move) {
    final record = _game.play(move);
    if (record == null) return;
    state = _snapshot();
    final haptics = ref.read(hapticsProvider);
    if (record.givesCheck || state.isOver) {
      haptics.alert();
    } else if (record.isCapture) {
      haptics.capture();
    } else {
      haptics.move();
    }
  }

  void _select(Square? square) => state = state.copyWith(selected: () => square);

  GameState _snapshot() {
    final grouped = <Square, List<ChessMove>>{};
    for (final move in _game.legalMoves) {
      (grouped[move.from] ??= []).add(move);
    }
    return GameState(
      config: config,
      board: _game.board,
      turn: _game.turn,
      inCheck: _game.inCheck,
      history: _game.history,
      legalMoves: grouped,
      outcome: _game.outcome,
    );
  }
}
