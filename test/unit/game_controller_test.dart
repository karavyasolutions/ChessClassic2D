import 'dart:async';

import 'package:chess_game/chess/engine/chess_engine.dart';
import 'package:chess_game/chess/models/game_outcome.dart';
import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/models/square.dart';
import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/core/services/sound_service.dart';
import 'package:chess_game/features/game/controller/game_controller.dart';
import 'package:chess_game/features/settings/providers/settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart' show FakeSoundPlayer;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;
  late _ControlledEngine engine;
  late FakeSoundPlayer sounds;
  var now = Duration.zero;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'settings.vibration': false});
    final prefs = await SharedPreferences.getInstance();
    engine = _ControlledEngine();
    sounds = FakeSoundPlayer();
    now = Duration.zero;
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        chessEngineProvider.overrideWithValue(engine),
        soundPlayerProvider.overrideWithValue(sounds),
        clockTimeSourceProvider.overrideWithValue(() => now),
        minThinkTimeProvider.overrideWithValue(Duration.zero),
      ],
    );
    addTearDown(container.dispose);
  });

  GameConfig config({String? fen}) =>
      GameConfig(mode: GameMode.twoPlayers, timeControl: TimeControl.none, startFen: fen);

  /// Reads state and controller for [cfg], keeping the auto-dispose
  /// provider alive for the test.
  (GameController, ProviderSubscription) open(GameConfig cfg) {
    final provider = gameControllerProvider(cfg);
    final sub = container.listen(provider, (_, _) {});
    return (container.read(provider.notifier), sub);
  }

  Square sq(String name) => Square.parse(name);

  test('starts in the standard position with white to move', () {
    final cfg = config();
    final (_, sub) = open(cfg);
    final state = sub.read();
    expect(state.board.pieces, hasLength(32));
    expect(state.turn, Side.white);
    expect(state.selected, isNull);
    expect(state.history, isEmpty);
  });

  test('tap selects own piece, shows targets, second tap moves it', () {
    final cfg = config();
    final (c, sub) = open(cfg);
    c.tapSquare(sq('e2'));
    expect(sub.read().selected, sq('e2'));
    expect(sub.read().targets, {sq('e3'), sq('e4')});

    c.tapSquare(sq('e4'));
    final s = sub.read();
    expect(s.board[sq('e4')], const Piece(Side.white, PieceKind.pawn));
    expect(s.selected, isNull);
    expect(s.turn, Side.black);
    expect(s.lastMove?.san, 'e4');
  });

  test("cannot pick up the opponent's pieces or empty squares", () {
    final (c, sub) = open(config());
    c.tapSquare(sq('e7'));
    expect(sub.read().selected, isNull);
    c.tapSquare(sq('e4'));
    expect(sub.read().selected, isNull);
    // A piece with no legal moves can't be picked up either.
    c.tapSquare(sq('a1'));
    expect(sub.read().selected, isNull);
  });

  test('tapping the selected piece again deselects; tapping another switches', () {
    final (c, sub) = open(config());
    c.tapSquare(sq('g1'));
    c.tapSquare(sq('g1'));
    expect(sub.read().selected, isNull);
    c.tapSquare(sq('g1'));
    c.tapSquare(sq('b1'));
    expect(sub.read().selected, sq('b1'));
  });

  test('tapping an illegal square clears the selection and plays nothing', () {
    final (c, sub) = open(config());
    c.tapSquare(sq('e2'));
    c.tapSquare(sq('e5'));
    expect(sub.read().selected, isNull);
    expect(sub.read().history, isEmpty);
  });

  test('drag and drop: legal drop moves, illegal drop keeps piece selected', () {
    final (c, sub) = open(config());
    expect(c.startDrag(sq('e7')), isFalse, reason: "black's piece on white's turn");
    expect(c.startDrag(sq('g1')), isTrue);
    expect(sub.read().selected, sq('g1'));

    c.drop(sq('g1'), sq('g3'));
    expect(sub.read().history, isEmpty);
    expect(sub.read().selected, sq('g1'));

    c.drop(sq('g1'), null);
    expect(sub.read().history, isEmpty);

    c.drop(sq('g1'), sq('f3'));
    expect(sub.read().board[sq('f3')]?.kind, PieceKind.knight);
    expect(sub.read().turn, Side.black);
  });

  test('promotion waits for a choice, then plays it', () {
    final (c, sub) = open(config(fen: '8/P6k/8/8/8/8/8/K7 w - - 0 1'));
    c.tapSquare(sq('a7'));
    c.tapSquare(sq('a8'));
    var s = sub.read();
    expect(s.promotion, isNotNull);
    expect(s.promotion!.side, Side.white);
    expect(s.board[sq('a7')]?.kind, PieceKind.pawn, reason: 'board updates only after the choice');
    expect(s.history, isEmpty);

    // Further taps are ignored while choosing.
    c.tapSquare(sq('a1'));
    expect(sub.read().promotion, isNotNull);

    c.promote(PieceKind.knight);
    s = sub.read();
    expect(s.promotion, isNull);
    expect(s.board[sq('a8')], const Piece(Side.white, PieceKind.knight));
    expect(s.lastMove?.san, 'a8=N');
  });

  test('cancelling promotion leaves the pawn in place', () {
    final (c, sub) = open(config(fen: '8/P6k/8/8/8/8/8/K7 w - - 0 1'));
    c.drop(sq('a7'), sq('a8'));
    expect(sub.read().promotion, isNotNull);
    c.cancelPromotion();
    expect(sub.read().promotion, isNull);
    expect(sub.read().board[sq('a7')]?.kind, PieceKind.pawn);
    expect(sub.read().turn, Side.white);
  });

  test('captured pieces and material lead', () {
    final (c, sub) = open(config());
    for (final (from, to) in [('e2', 'e4'), ('d7', 'd5'), ('e4', 'd5'), ('d8', 'd5')]) {
      c.tapSquare(sq(from));
      c.tapSquare(sq(to));
    }
    final s = sub.read();
    expect(s.capturedBy(Side.white), [const Piece(Side.black, PieceKind.pawn)]);
    expect(s.capturedBy(Side.black), [const Piece(Side.white, PieceKind.pawn)]);
    expect(s.materialLead(Side.white), 0);
    expect(s.materialLead(Side.black), 0);
  });

  test('check is reported with the king square', () {
    final (c, sub) = open(config());
    for (final (from, to) in [('e2', 'e4'), ('d7', 'd6'), ('f1', 'b5')]) {
      c.tapSquare(sq(from));
      c.tapSquare(sq(to));
    }
    expect(sub.read().inCheck, isTrue);
    expect(sub.read().checkSquare, sq('e8'));
  });

  test('checkmate ends the game; no further input; restart resets', () {
    final (c, sub) = open(config());
    for (final (from, to) in [('f2', 'f3'), ('e7', 'e5'), ('g2', 'g4'), ('d8', 'h4')]) {
      c.tapSquare(sq(from));
      c.tapSquare(sq(to));
    }
    expect(sub.read().outcome, const GameOutcome.win(Side.black, GameEndReason.checkmate));
    expect(sub.read().legalMoves, isEmpty);

    c.tapSquare(sq('a2'));
    expect(sub.read().selected, isNull);
    expect(c.startDrag(sq('a2')), isFalse);

    c.restart();
    expect(sub.read().outcome, isNull);
    expect(sub.read().history, isEmpty);
  });

  group('against the computer', () {
    GameConfig computer({Side human = Side.white, TimeControl time = TimeControl.none}) =>
        GameConfig(mode: GameMode.computer, difficulty: Difficulty.medium, timeControl: time, humanSide: human);

    test('asks the engine after the human moves and plays its validated reply', () async {
      final (c, sub) = open(computer());
      c.tapSquare(sq('e2'));
      c.tapSquare(sq('e4'));
      await pumpEventQueue();
      expect(sub.read().thinking, isTrue);
      expect(engine.pending.single.request.fen, contains(' b '));
      expect(engine.pending.single.request.strength, EngineStrength.medium);
      expect(engine.pending.single.request.history, hasLength(1), reason: 'start position');

      engine.reply('e7e5');
      await pumpEventQueue();
      expect(sub.read().thinking, isFalse);
      expect(sub.read().board[sq('e5')]?.kind, PieceKind.pawn);
      expect(sub.read().turn, Side.white);
    });

    test("the human can't move while the computer is to move", () async {
      final (c, sub) = open(computer(human: Side.black));
      await pumpEventQueue();
      expect(engine.pending, hasLength(1), reason: 'computer (White) opens');
      c.tapSquare(sq('e2'));
      expect(sub.read().selected, isNull);
      expect(c.startDrag(sq('e7')), isFalse, reason: 'not your turn yet');
    });

    test('a reply that arrives after a restart is ignored', () async {
      final (c, sub) = open(computer(human: Side.black));
      await pumpEventQueue();
      final stale = engine.pending.single;
      c.restart();
      await pumpEventQueue();
      stale.complete('e2e4');
      await pumpEventQueue();
      expect(sub.read().history, isEmpty, reason: 'old search result dropped');
    });

    test('pause cancels the search; resume starts a new one', () async {
      final (c, sub) = open(computer(human: Side.black));
      await pumpEventQueue();
      c.pause();
      expect(engine.cancels, greaterThan(0));
      expect(sub.read().paused, isTrue);
      final before = engine.requests;
      c.resume();
      await pumpEventQueue();
      expect(engine.requests, before + 1);
      engine.reply('d2d4');
      await pumpEventQueue();
      expect(sub.read().board[sq('d4')]?.kind, PieceKind.pawn);
    });

    test('an engine failure still produces a legal move', () async {
      final (c, sub) = open(computer(human: Side.black));
      await pumpEventQueue();
      engine.pending.single.fail();
      await pumpEventQueue();
      expect(sub.read().history, hasLength(1));
      expect(sub.read().turn, Side.black);
    });

    test('time budget follows the clock', () async {
      open(computer(human: Side.black, time: TimeControl.blitz3plus2));
      await pumpEventQueue();
      // 180 s / 30 + 3/4 of 2 s = 7.5 s.
      expect(engine.pending.single.request.timeBudgetMs, 7500);
    });
  });

  group('clock', () {
    GameConfig timed({String? fen}) =>
        GameConfig(mode: GameMode.twoPlayers, timeControl: TimeControl.blitz3plus2, startFen: fen);

    test('starts with the game and switches on each move', () {
      final (c, _) = open(timed());
      expect(c.clock!.runningSide, Side.white);
      now += const Duration(seconds: 4);
      c.tapSquare(sq('e2'));
      c.tapSquare(sq('e4'));
      expect(c.clock!.runningSide, Side.black);
      expect(c.clock!.remaining(Side.white), const Duration(minutes: 2, seconds: 58));
    });

    test('a move after the flag fell loses on time', () {
      final (c, sub) = open(timed());
      now += const Duration(minutes: 3, seconds: 1);
      c.tapSquare(sq('e2'));
      c.tapSquare(sq('e4'));
      expect(sub.read().outcome, const GameOutcome.win(Side.black, GameEndReason.timeout));
      expect(sub.read().board[sq('e2')]?.kind, PieceKind.pawn, reason: 'move not played');
    });

    test("timeout is a draw if the opponent couldn't ever mate", () {
      // Black has a lone king: White losing on time is a draw.
      final (c, sub) = open(timed(fen: '4k3/8/8/8/8/8/4P3/4K3 w - - 0 1'));
      now += const Duration(minutes: 4);
      c.tapSquare(sq('e2'));
      c.tapSquare(sq('e3'));
      expect(sub.read().outcome, const GameOutcome.draw(GameEndReason.timeout));
    });

    test('clock stops when the game ends', () {
      final (c, _) = open(timed());
      for (final (from, to) in [('f2', 'f3'), ('e7', 'e5'), ('g2', 'g4'), ('d8', 'h4')]) {
        c.tapSquare(sq(from));
        c.tapSquare(sq(to));
      }
      expect(c.clock!.isRunning, isFalse);
    });

    test('untimed games have no clock', () {
      final (c, _) = open(config());
      expect(c.clock, isNull);
    });
  });

  group('sounds', () {
    void play(GameController c, List<(String, String)> moves) {
      for (final (from, to) in moves) {
        c.tapSquare(sq(from));
        c.tapSquare(sq(to));
      }
    }

    test('move, capture, check and the end of the game', () {
      final (c, _) = open(config());
      play(c, [('e2', 'e4'), ('d7', 'd5'), ('e4', 'd5')]);
      expect(sounds.played, [GameSound.move, GameSound.move, GameSound.capture]);

      sounds.played.clear();
      final (c2, _) = open(config());
      play(c2, [('e2', 'e4'), ('f7', 'f6'), ('d1', 'h5')]);
      expect(sounds.played.last, GameSound.check);
      play(c2, [('g7', 'g6'), ('h5', 'g6'), ('h7', 'g6')]);
      expect(sounds.played.last, GameSound.capture);

      sounds.played.clear();
      final (c3, _) = open(config());
      play(c3, [('f2', 'f3'), ('e7', 'e5'), ('g2', 'g4'), ('d8', 'h4')]);
      expect(sounds.played.last, GameSound.win, reason: 'two players: someone won');
      expect(sounds.played.where((s) => s == GameSound.check), isEmpty, reason: 'mate plays only the ending');
    });

    test('against the computer: losing and drawing have their own sounds', () {
      final (c, _) = open(GameConfig(mode: GameMode.computer, difficulty: Difficulty.easy, timeControl: TimeControl.none));
      c.resign();
      expect(sounds.played.last, GameSound.lose);

      final (c2, _) = open(config());
      c2.agreeDraw();
      expect(sounds.played.last, GameSound.draw);
    });

    test('nothing plays when Sound is off', () async {
      await container.read(settingsProvider.notifier).update((s) => s.copyWith(soundOn: false));
      final (c, _) = open(config());
      play(c, [('e2', 'e4')]);
      c.resign();
      expect(sounds.played, isEmpty);
    });
  });

  group('Phase 4', () {
    GameConfig vs(Difficulty d, {TimeControl time = TimeControl.none}) =>
        GameConfig(mode: GameMode.computer, difficulty: d, timeControl: time);

    /// Plays [from]-[to] for the human and the engine's reply [answer].
    Future<void> exchange(GameController c, String from, String to, String answer) async {
      c.tapSquare(sq(from));
      c.tapSquare(sq(to));
      await pumpEventQueue();
      engine.reply(answer);
      await pumpEventQueue();
    }

    group('hints', () {
      test('shows the engine move with its SAN', () async {
        final (c, sub) = open(vs(Difficulty.medium));
        final hint = c.requestHint();
        expect(sub.read().hintLoading, isTrue);
        expect(engine.pending.single.request.strength.randomMarginCp, 0, reason: 'hints play their best');
        engine.reply('g1f3');
        await hint;
        final s = sub.read();
        expect(s.hint?.move.uci, 'g1f3');
        expect(s.hint?.san, 'Nf3');
        expect(s.canRequestHint, isFalse, reason: 'one hint at a time');
      });

      test('moving clears the hint', () async {
        final (c, sub) = open(vs(Difficulty.easy));
        final hint = c.requestHint();
        engine.reply('e2e4');
        await hint;
        await exchange(c, 'd2', 'd4', 'd7d5');
        expect(sub.read().hint, isNull);
        expect(sub.read().canRequestHint, isTrue);
      });

      test('no per-game limit: a fourth hint in one game still works', () async {
        final (c, sub) = open(vs(Difficulty.medium));
        for (final (from, to, reply) in [('e2', 'e4', 'e7e5'), ('g1', 'f3', 'b8c6'), ('f1', 'c4', 'g8f6')]) {
          final hint = c.requestHint();
          engine.reply('a2a3');
          await hint;
          await exchange(c, from, to, reply);
        }
        expect(sub.read().canRequestHint, isTrue);
        final hint = c.requestHint();
        engine.reply('a2a3');
        expect(await hint, isTrue);
      });

      test('hints at every difficulty, including Hard; two players have none', () {
        for (final d in Difficulty.values) {
          final s = open(vs(d)).$2.read();
          expect(s.hintsAllowed, isTrue, reason: d.label);
          expect(s.canRequestHint, isTrue, reason: d.label);
        }
        expect(open(config()).$2.read().hintsAllowed, isFalse);
      });

      test('no hint while the computer is to move', () async {
        final (c, sub) = open(vs(Difficulty.beginner));
        c.tapSquare(sq('e2'));
        c.tapSquare(sq('e4'));
        await pumpEventQueue();
        expect(sub.read().canRequestHint, isFalse);
      });

      test('a move made while the hint is loading cancels it without using it up', () async {
        final (c, sub) = open(vs(Difficulty.medium));
        final hint = c.requestHint();
        c.tapSquare(sq('e2'));
        c.tapSquare(sq('e4'));
        await hint;
        expect(engine.cancels, greaterThan(0));
        expect(sub.read().hint, isNull);
        expect(sub.read().hintLoading, isFalse);
      });

      test('an invalid engine hint is ignored and not counted', () async {
        final (c, sub) = open(vs(Difficulty.medium));
        final hint = c.requestHint();
        engine.reply('e2e5');
        await hint;
        expect(sub.read().hint, isNull);
        expect(sub.read().canRequestHint, isTrue);
      });

      test('paid hint charges only after a valid hint is generated', () async {
        final (c, sub) = open(vs(Difficulty.medium));
        var charged = false;
        final hint = c.requestHint(beforeApply: () async {
          charged = true;
          return true;
        });
        engine.reply('e2e5');

        expect(await hint, isFalse);
        expect(charged, isFalse);
        expect(sub.read().hint, isNull);
      });

      test('rapid paid hint requests create only one engine request', () async {
        final (c, _) = open(vs(Difficulty.medium));
        final first = c.requestHint(beforeApply: () async => true);
        final second = await c.requestHint(beforeApply: () async => true);
        expect(second, isFalse);
        expect(engine.pending, hasLength(1));
        engine.reply('g1f3');
        expect(await first, isTrue);
      });
    });

    group('resign', () {
      test('against the computer the human loses, even on the computer\'s turn', () async {
        final (c, sub) = open(vs(Difficulty.easy, time: TimeControl.blitz5).withSide(Side.black));
        await pumpEventQueue();
        expect(sub.read().thinking, isTrue);
        c.resign();
        expect(sub.read().outcome, const GameOutcome.win(Side.white, GameEndReason.resignation));
        expect(c.clock!.isRunning, isFalse);
        expect(engine.cancels, greaterThan(0), reason: 'search stopped');
      });

      test('in a two-player game the side to move resigns', () {
        final (c, sub) = open(config());
        c.tapSquare(sq('e2'));
        c.tapSquare(sq('e4'));
        c.resign();
        expect(sub.read().outcome, const GameOutcome.win(Side.white, GameEndReason.resignation));
      });

      test('no moves are accepted afterwards', () {
        final (c, sub) = open(config());
        c.resign();
        c.tapSquare(sq('e2'));
        expect(sub.read().selected, isNull);
        expect(sub.read().canResign, isFalse);
      });
    });

    group('draw offers', () {
      test('two players can agree a draw', () {
        final (c, sub) = open(config());
        c.agreeDraw();
        expect(sub.read().outcome, const GameOutcome.draw(GameEndReason.agreement));
      });

      test('acceptance rule: clearly worse, or level after 20 moves', () {
        expect(GameController.acceptsDraw(computerScoreCp: -200, plies: 2), isTrue);
        expect(GameController.acceptsDraw(computerScoreCp: 0, plies: 10), isFalse);
        expect(GameController.acceptsDraw(computerScoreCp: 0, plies: 40), isTrue);
        expect(GameController.acceptsDraw(computerScoreCp: 120, plies: 80), isFalse);
      });

      test('the computer accepts when it is losing', () async {
        final (c, sub) = open(vs(Difficulty.medium));
        final answer = c.offerDraw();
        expect(sub.read().drawOfferPending, isTrue);
        // +300 for the player (side to move) = -300 for the computer.
        engine.reply('e2e4', scoreCp: 300);
        expect(await answer, DrawAnswer.accepted);
        expect(sub.read().outcome, const GameOutcome.draw(GameEndReason.agreement));
      });

      test('a refusal blocks new offers for three moves each', () async {
        final (c, sub) = open(vs(Difficulty.medium));
        var answer = c.offerDraw();
        engine.reply('e2e4', scoreCp: 0);
        expect(await answer, DrawAnswer.declined);
        expect(sub.read().outcome, isNull);
        expect(sub.read().drawOfferPending, isFalse);
        expect(sub.read().canOfferDraw, isFalse);

        await exchange(c, 'e2', 'e4', 'e7e5');
        await exchange(c, 'g1', 'f3', 'b8c6');
        expect(sub.read().canOfferDraw, isFalse);
        await exchange(c, 'f1', 'c4', 'g8f6');
        expect(sub.read().canOfferDraw, isTrue);
        answer = c.offerDraw();
        engine.reply('a2a3', scoreCp: 500);
        expect(await answer, DrawAnswer.accepted);
      });

      test('board input is locked while the computer considers', () async {
        final (c, sub) = open(vs(Difficulty.medium));
        final answer = c.offerDraw();
        c.tapSquare(sq('e2'));
        expect(sub.read().selected, isNull);
        engine.reply('e2e4');
        await answer;
        c.tapSquare(sq('e2'));
        expect(sub.read().selected, sq('e2'));
      });

      test('pausing drops a pending offer', () async {
        final (c, sub) = open(vs(Difficulty.medium));
        final answer = c.offerDraw();
        c.pause(PauseReason.menu);
        expect(await answer, DrawAnswer.cancelled);
        expect(sub.read().drawOfferPending, isFalse);
        expect(sub.read().outcome, isNull);
      });
    });

    group('game menu pause', () {
      test('menu and background pauses are lifted separately', () {
        final (c, sub) = open(GameConfig(mode: GameMode.twoPlayers, timeControl: TimeControl.blitz5));
        c.pause(PauseReason.menu);
        c.pause(PauseReason.background);
        c.resume(PauseReason.background);
        expect(sub.read().paused, isTrue, reason: 'menu still open');
        expect(c.clock!.isPaused, isTrue);
        now += const Duration(minutes: 1);
        c.resume(PauseReason.menu);
        expect(sub.read().paused, isFalse);
        expect(c.clock!.remaining(Side.white), const Duration(minutes: 5));
      });

      test('no moves while paused', () {
        final (c, sub) = open(config());
        c.pause(PauseReason.menu);
        c.tapSquare(sq('e2'));
        expect(sub.read().selected, isNull);
        expect(sub.read().canResign, isFalse);
      });
    });

    test('game duration leaves out pauses and stops at the end', () {
      final (c, _) = open(config());
      now += const Duration(seconds: 30);
      c.pause(PauseReason.menu);
      now += const Duration(minutes: 10);
      c.resume(PauseReason.menu);
      now += const Duration(seconds: 15);
      c.resign();
      now += const Duration(minutes: 1);
      expect(c.elapsed, const Duration(seconds: 45));
    });

    test('restart clears hints, offers and the timer', () async {
      final (c, sub) = open(vs(Difficulty.medium));
      final hint = c.requestHint();
      engine.reply('e2e4');
      await hint;
      now += const Duration(seconds: 20);
      c.restart();
      expect(sub.read().hint, isNull);
      expect(sub.read().canRequestHint, isTrue);
      expect(c.elapsed, Duration.zero);
    });
  });
}

extension on GameConfig {
  GameConfig withSide(Side side) =>
      GameConfig(mode: mode, timeControl: timeControl, difficulty: difficulty, humanSide: side);
}

/// Engine whose replies the test releases by hand.
class _ControlledEngine implements ChessEngine {
  final List<_Pending> pending = [];
  int requests = 0;
  int cancels = 0;

  @override
  Future<EngineMove?> bestMove(EngineRequest request) {
    requests++;
    final p = _Pending(request);
    pending.add(p);
    return p.completer.future;
  }

  /// Answers the newest request; [scoreCp] is for the side to move.
  void reply(String uci, {int scoreCp = 0}) => pending.removeLast().complete(uci, scoreCp: scoreCp);

  @override
  void cancel() {
    cancels++;
    for (final p in pending) {
      if (!p.completer.isCompleted) p.completer.complete(null);
    }
    pending.clear();
  }

  @override
  void dispose() {}
}

class _Pending {
  _Pending(this.request);

  final EngineRequest request;
  final Completer<EngineMove?> completer = Completer();

  void complete(String uci, {int scoreCp = 0}) {
    if (!completer.isCompleted) {
      completer.complete(EngineMove(uci: uci, scoreCp: scoreCp, depth: 1, nodes: 1));
    }
  }

  void fail() => completer.completeError(StateError('engine crashed'));
}
