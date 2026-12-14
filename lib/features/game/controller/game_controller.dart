import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../chess/clock/chess_clock.dart';
import '../../../chess/clock/play_timer.dart';
import '../../../chess/engine/background_chess_engine.dart';
import '../../../chess/engine/chess_engine.dart';
import '../../../chess/models/chess_move.dart';
import '../../../chess/models/game_outcome.dart';
import '../../../chess/models/piece.dart';
import '../../../chess/models/square.dart';
import '../../../chess/rules/bishop_rules.dart';
import '../../../chess/rules/chess_rules.dart';
import '../../../chess/rules/draw_rules.dart';
import '../../../core/constants/game_options.dart';
import '../../../core/services/haptics_service.dart';
import '../../../core/services/sound_service.dart';
import 'game_state.dart';

/// The rules implementation used by the whole app. Replace the library by
/// overriding or changing this one provider.
final chessRulesProvider = Provider<ChessRules>((ref) => const BishopRules());

/// The computer opponent. Replaceable in the same way as the rules.
final chessEngineProvider = Provider<ChessEngine>((ref) {
  final engine = BackgroundChessEngine();
  ref.onDispose(engine.dispose);
  return engine;
});

/// Clock time source; `null` = the real monotonic clock. Tests override it.
final clockTimeSourceProvider = Provider<TimeSource?>((ref) => null);

/// Shortest time the computer appears to think, so instant replies don't
/// feel abrupt.
final minThinkTimeProvider = Provider<Duration>((ref) => const Duration(milliseconds: 400));

/// One controller per game screen, keyed by its [GameConfig].
final gameControllerProvider =
    NotifierProvider.autoDispose.family<GameController, GameState, GameConfig>(GameController.new);

/// Engine settings for each difficulty (PDF §4).
EngineStrength strengthFor(Difficulty difficulty) => switch (difficulty) {
      Difficulty.beginner => EngineStrength.beginner,
      Difficulty.easy => EngineStrength.easy,
      Difficulty.medium => EngineStrength.medium,
      Difficulty.hard => EngineStrength.hard,
    };

/// Why the game is paused. Each reason is lifted separately, so returning
/// from the background doesn't restart a game whose menu is open.
enum PauseReason { background, menu }

/// The computer's answer to a draw offer.
enum DrawAnswer { accepted, declined, cancelled }

/// Runs a game: turns player input into legal moves, asks the computer for
/// its moves, and keeps the clocks.
///
/// All chess decisions go through [RulesGame]; this class never checks
/// piece movement itself, and every computer move is re-validated before it
/// is played.
class GameController extends Notifier<GameState> {
  GameController(this.config);

  final GameConfig config;

  late RulesGame _game;
  late ChessEngine _engine;
  ChessClock? _clock;
  Timer? _flagTimer;

  late PlayTimer _playTimer;

  /// Endings decided outside the board: timeout, resignation, agreement.
  GameOutcome? _forcedOutcome;

  /// Increases with every engine request; replies to older ones are ignored.
  int _engineRequest = 0;
  final Set<PauseReason> _pauses = {};
  final Random _random = Random();

  HintSuggestion? _hint;
  bool _hintLoading = false;
  bool _drawOfferPending = false;
  int _drawOfferBlockedUntil = 0;

  /// Engine settings for hints: a solid move, no deliberate mistakes.
  static const hintStrength = EngineStrength(depth: 5, timeMs: 1000);

  /// Engine settings for judging a draw offer.
  static const drawJudgeStrength = EngineStrength(depth: 4, timeMs: 700);

  /// Half-moves before the player may offer another draw after a refusal.
  static const drawOfferCooldown = 6;

  /// Whether the computer accepts a draw, given its own evaluation
  /// (centipawns, positive = good for the computer) after [plies] half-moves.
  /// It takes a draw when clearly worse, or when the game is level and has
  /// gone on for at least 20 moves.
  static bool acceptsDraw({required int computerScoreCp, required int plies}) =>
      computerScoreCp <= -150 || (plies >= 40 && computerScoreCp <= 25);

  /// The game clock, or `null` for untimed games. Widgets read the live
  /// remaining time from it.
  ChessClock? get clock => _clock;

  /// Time played so far; stops when the game ends or is paused.
  Duration get elapsed => _playTimer.elapsed;

  @override
  GameState build() {
    // Read once: providers can't be read inside onDispose.
    _engine = ref.read(chessEngineProvider);
    ref.onDispose(() {
      _flagTimer?.cancel();
      _stopEngine();
    });
    return _start();
  }

  /// Whether a human may move [side]'s pieces.
  bool humanControls(Side side) => !config.vsComputer || side == config.humanSide;

  /// A tap on [square]: select a piece, move the selected piece there, or
  /// clear the selection.
  void tapSquare(Square square) {
    if (!_acceptsInput) return;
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
    if (!_acceptsInput || !_canPickUp(square)) return false;
    if (state.selected != square) _select(square);
    return true;
  }

  /// A piece dragged from [from] was released over [to] (`null` = off the
  /// board). Illegal drops leave the piece where it was, still selected.
  void drop(Square from, Square? to) {
    if (!_acceptsInput || to == null || to == from) return;
    if (!_attemptMove(from, to)) _select(from);
  }

  /// Calculates a legal hint and applies it after [beforeApply] accepts the
  /// associated purchase. [onAborted] rolls back that purchase if a move
  /// cancels the hint while the balance update is pending.
  Future<bool> requestHint({
    Future<bool> Function()? beforeApply,
    Future<void> Function()? onAborted,
  }) async {
    if (!state.canRequestHint) return false;
    final requestId = ++_engineRequest;
    _hintLoading = true;
    state = state.copyWith(hintLoading: true);

    EngineMove? reply;
    try {
      reply = await _engine.bestMove(_request(hintStrength));
    } catch (e) {
      debugPrint('Hint failed: $e');
    }
    // A move, pause or the end of the game cancelled the hint.
    if (!ref.mounted || requestId != _engineRequest) return false;
    _hintLoading = false;

    final move = reply == null ? null : _validated(reply.uci, _game.legalMoves);
    final san = move == null ? null : _game.sanOf(move);
    if (move == null || san == null) {
      state = state.copyWith(hintLoading: false);
      return false;
    }
    bool applied;
    try {
      applied = beforeApply == null || await beforeApply();
    } catch (error) {
      debugPrint('Failed to apply hint purchase: $error');
      if (ref.mounted && requestId == _engineRequest) state = state.copyWith(hintLoading: false);
      return false;
    }
    if (!applied) {
      if (ref.mounted && requestId == _engineRequest) state = state.copyWith(hintLoading: false);
      return false;
    }
    // A move/end may cancel the request while the balance write is pending.
    // Restore the charge so no coins are lost without displaying a hint.
    if (!ref.mounted || requestId != _engineRequest || state.isOver) {
      await onAborted?.call();
      return false;
    }
    _hint = HintSuggestion(move, san);
    state = state.copyWith(hint: () => _hint, hintLoading: false);
    return true;
  }

  /// The player gives up. Against the computer the player resigns; in a
  /// two-player game the side to move does.
  void resign() {
    if (!state.canResign) return;
    final loser = config.vsComputer ? config.humanSide : _game.turn;
    _end(GameOutcome.win(loser.opposite, GameEndReason.resignation));
  }

  /// Both players agreed to a draw (two-player games).
  void agreeDraw() {
    if (!state.canOfferDraw) return;
    _end(const GameOutcome.draw(GameEndReason.agreement));
  }

  /// Offers the computer a draw. It thinks briefly about the position and
  /// answers with [acceptsDraw]. After a refusal the player must wait
  /// [drawOfferCooldown] half-moves before offering again.
  Future<DrawAnswer> offerDraw() async {
    if (!config.vsComputer || !state.canOfferDraw) return DrawAnswer.cancelled;
    final requestId = ++_engineRequest;
    _drawOfferPending = true;
    state = state.copyWith(drawOfferPending: true, selected: () => null);

    EngineMove? reply;
    try {
      reply = await _engine.bestMove(_request(drawJudgeStrength));
    } catch (e) {
      debugPrint('Draw evaluation failed: $e');
    }
    if (!ref.mounted || requestId != _engineRequest || state.isOver) return DrawAnswer.cancelled;
    _drawOfferPending = false;

    // The score is for the side to move, which is the player.
    final plies = _game.history.length;
    if (reply != null && acceptsDraw(computerScoreCp: -reply.scoreCp, plies: plies)) {
      _end(const GameOutcome.draw(GameEndReason.agreement));
      return DrawAnswer.accepted;
    }
    _drawOfferBlockedUntil = plies + drawOfferCooldown;
    state = state.copyWith(drawOfferPending: false, drawOfferBlockedUntil: _drawOfferBlockedUntil);
    return DrawAnswer.declined;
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
    _flagTimer?.cancel();
    _stopEngine();
    state = _start();
  }

  bool get _paused => _pauses.isNotEmpty;

  /// Stops the clocks and the computer (game menu open, app in the
  /// background). A hint or draw offer in progress is dropped.
  void pause([PauseReason reason = PauseReason.background]) {
    if (state.isOver || !_pauses.add(reason) || _pauses.length > 1) return;
    _clock?.pause();
    _playTimer.stop();
    _flagTimer?.cancel();
    _stopEngine();
    state = _snapshot();
  }

  /// Lifts one [pause] reason. Play continues once none is left; the
  /// computer restarts its search if it was thinking.
  void resume([PauseReason reason = PauseReason.background]) {
    if (!_pauses.remove(reason) || _paused) return;
    if (!state.isOver) {
      _clock?.resume();
      _playTimer.start();
      _scheduleFlagCheck();
    }
    state = _snapshot();
    _maybeComputerMove();
  }

  // ------------------------------------------------------------ internals

  GameState _start() {
    _game = ref.read(chessRulesProvider).newGame(fen: config.startFen);
    _forcedOutcome = null;
    _pauses.clear();
    _hint = null;
    _hintLoading = false;
    _drawOfferPending = false;
    _drawOfferBlockedUntil = 0;
    final now = ref.read(clockTimeSourceProvider);
    _playTimer = PlayTimer(now: now);
    final initial = config.timeControl.initial;
    _clock = initial == null
        ? null
        : ChessClock(
            initial: initial,
            increment: config.timeControl.increment,
            now: now,
          );
    // The clock of the side to move starts with the game.
    if (_game.outcome == null) {
      _clock?.start(_game.turn);
      _playTimer.start();
      _scheduleFlagCheck();
    }
    // The computer may move first (human playing Black).
    Future.microtask(_maybeComputerMove);
    return _snapshot();
  }

  bool get _acceptsInput =>
      !state.isOver && !_paused && state.promotion == null && !_drawOfferPending && humanControls(state.turn);

  bool _canPickUp(Square square) {
    final piece = state.board[square];
    return piece != null && piece.side == state.turn && humanControls(piece.side) && state.canMoveFrom(square);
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
    if (state.isOver) return;
    final mover = _game.turn;
    // A move made after the flag fell doesn't count.
    if (_clock?.isFlagged(mover) ?? false) {
      _flag(mover);
      return;
    }
    // Moving makes a hint out of date; stop one still being worked out.
    if (_hintLoading) _stopEngine();
    final record = _game.play(move);
    if (record == null) return;
    _hint = null;

    if (_game.outcome != null) {
      _clock?.stop();
      _playTimer.stop();
      _flagTimer?.cancel();
    } else {
      _clock?.switchAfterMove(mover);
      _scheduleFlagCheck();
    }
    state = _snapshot();

    final haptics = ref.read(hapticsProvider);
    final sounds = ref.read(soundsProvider);
    if (state.isOver) {
      haptics.alert();
      sounds.play(_endSound(state.outcome!));
    } else if (record.givesCheck) {
      haptics.alert();
      sounds.play(GameSound.check);
    } else if (record.isCapture) {
      haptics.capture();
      sounds.play(GameSound.capture);
    } else {
      haptics.move();
      sounds.play(GameSound.move);
    }
    _maybeComputerMove();
  }

  // ---------------------------------------------------------------- clock

  void _scheduleFlagCheck() {
    _flagTimer?.cancel();
    final clock = _clock;
    final side = clock?.runningSide;
    if (clock == null || side == null) return;
    _flagTimer = Timer(clock.remaining(side) + const Duration(milliseconds: 5), () {
      if (!ref.mounted) return;
      if (clock.isFlagged(side)) {
        _flag(side);
      } else {
        _scheduleFlagCheck();
      }
    });
  }

  /// [side] ran out of time: the opponent wins, or it's a draw if the
  /// opponent could never checkmate (FIDE 6.9).
  void _flag(Side side) {
    final winner = side.opposite;
    _end(DrawRules.hasMatingMaterial(_game.board, winner)
        ? GameOutcome.win(winner, GameEndReason.timeout)
        : const GameOutcome.draw(GameEndReason.timeout));
  }

  /// Ends the game off the board (timeout, resignation, agreement).
  void _end(GameOutcome outcome) {
    _forcedOutcome = outcome;
    _flagTimer?.cancel();
    _clock?.stop();
    _playTimer.stop();
    _stopEngine();
    _hint = null;
    state = _snapshot();
    ref.read(hapticsProvider).alert();
    ref.read(soundsProvider).play(_endSound(outcome));
  }

  /// Victory fanfare when the person holding the phone wins (or anyone wins
  /// a two-player game), a falling figure when the computer wins.
  GameSound _endSound(GameOutcome outcome) {
    final winner = outcome.winner;
    if (winner == null) return GameSound.draw;
    if (config.vsComputer && winner != config.humanSide) return GameSound.lose;
    return GameSound.win;
  }

  // --------------------------------------------------------------- engine

  void _stopEngine() {
    _engineRequest++;
    _hintLoading = false;
    _drawOfferPending = false;
    _engine.cancel();
  }

  /// FENs of the positions before the current one, for repetition checks.
  List<String> _earlierPositions() {
    final history = _game.history;
    return [_game.startFen, for (var i = 0; i < history.length - 1; i++) history[i].fenAfter];
  }

  /// A request for the current position (hints and draw offers).
  EngineRequest _request(EngineStrength strength) =>
      EngineRequest(fen: _game.fen, strength: strength, history: _earlierPositions());

  Future<void> _maybeComputerMove() async {
    if (!ref.mounted || !config.vsComputer || _paused || state.isOver || humanControls(state.turn)) return;
    if (state.thinking) return;
    final requestId = ++_engineRequest;
    state = state.copyWith(thinking: true);

    final request = EngineRequest(
      fen: _game.fen,
      strength: strengthFor(config.difficulty!),
      history: _earlierPositions(),
      timeBudgetMs: _thinkBudgetMs(),
      seed: _random.nextInt(1 << 30),
    );

    EngineMove? reply;
    try {
      final results = await Future.wait<Object?>([
        _engine.bestMove(request),
        Future<void>.delayed(ref.read(minThinkTimeProvider)),
      ]);
      reply = results.first as EngineMove?;
    } catch (e) {
      debugPrint('Engine failed: $e');
    }
    // The game moved on (restart, pause, timeout, screen closed): drop it.
    if (!ref.mounted || requestId != _engineRequest || state.isOver || _paused) return;

    final legal = _game.legalMoves;
    if (legal.isEmpty) return;
    var move = reply == null ? null : _validated(reply.uci, legal);
    if (move == null) {
      debugPrint('Engine move ${reply?.uci} rejected; playing a random legal move');
      move = legal[_random.nextInt(legal.length)];
    }
    state = state.copyWith(thinking: false);
    _play(move);
  }

  /// The engine's move if the rules accept it.
  static ChessMove? _validated(String uci, List<ChessMove> legal) {
    try {
      final move = ChessMove.parse(uci);
      return legal.contains(move) ? move : null;
    } on FormatException {
      return null;
    }
  }

  /// Thinking time the clock allows: about 1/30 of the remaining time plus
  /// most of the increment.
  int? _thinkBudgetMs() {
    final clock = _clock;
    if (clock == null) return null;
    final left = clock.remaining(_game.turn).inMilliseconds;
    final budget = left ~/ 30 + clock.increment.inMilliseconds * 3 ~/ 4;
    return max(100, budget);
  }

  void _select(Square? square) => state = state.copyWith(selected: () => square);

  GameState _snapshot() {
    final outcome = _forcedOutcome ?? _game.outcome;
    final grouped = <Square, List<ChessMove>>{};
    if (outcome == null) {
      for (final move in _game.legalMoves) {
        (grouped[move.from] ??= []).add(move);
      }
    }
    return GameState(
      config: config,
      board: _game.board,
      turn: _game.turn,
      inCheck: _game.inCheck,
      history: _game.history,
      legalMoves: grouped,
      outcome: outcome,
      paused: _paused,
      hint: _hint,
      hintLoading: _hintLoading,
      drawOfferPending: _drawOfferPending,
      drawOfferBlockedUntil: _drawOfferBlockedUntil,
    );
  }
}
