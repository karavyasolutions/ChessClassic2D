import 'dart:math';

import 'package:chess_game/chess/engine/background_chess_engine.dart';
import 'package:chess_game/chess/engine/chess_engine.dart';
import 'package:chess_game/chess/engine/core/engine_board.dart';
import 'package:chess_game/chess/engine/core/search.dart';
import 'package:chess_game/chess/engine/engine_search.dart';
import 'package:chess_game/chess/models/chess_move.dart';
import 'package:chess_game/chess/rules/bishop_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String best(String fen, {int depth = 4, int? timeMs, List<String> history = const []}) {
    final board = EngineBoard.fromFen(fen);
    final hist = [for (final f in history) (EngineBoard.fromFen(f).hash1, EngineBoard.fromFen(f).hash2)];
    final r = pickMove(board, depth: depth, timeMs: timeMs, random: Random(1), history: hist);
    return EngineBoard.toUci(r.move);
  }

  group('tactics', () {
    test('finds mate in one', () {
      // Back-rank mate.
      expect(best('6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1', depth: 2), 'a1a8');
      // Scholar's mate pattern.
      expect(best('r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4', depth: 2), 'h5f7');
    });

    test('finds mate in two', () {
      // 1.Qd8+ Rxd8 2.Rxd8# style: queen sacrifice then rook mate.
      final move = best('2r3k1/5ppp/8/8/8/8/5PPP/2RQ2K1 w - - 0 1', depth: 4);
      expect(move, anyOf('d1d8', 'c1c8'));
    });

    test('takes a hanging queen', () {
      expect(best('4k3/8/8/3q4/8/8/3R4/4K3 w - - 0 1', depth: 2), 'd2d5');
    });

    test('moves an attacked queen out of danger', () {
      // The pawn on e5 attacks the queen on d4: the queen must move (taking
      // the unprotected pawn is best).
      final move = best('4k3/8/8/4p3/3Q4/8/8/4K3 w - - 0 1', depth: 3);
      expect(move, startsWith('d4'));
    });

    test('escapes check with a legal move', () {
      final fen = '4k3/8/8/8/8/8/4r3/4K3 w - - 0 1';
      final move = best(fen, depth: 3);
      final game = const BishopRules().newGame(fen: fen);
      expect(game.legalMoves.map((m) => m.uci), contains(move));
    });

    test('promotes a passed pawn', () {
      expect(best('8/P5k1/8/8/8/8/8/K7 w - - 0 1', depth: 3), 'a7a8q');
    });

    test('a winning side avoids repeating an earlier position', () {
      const fen = '6k1/8/8/8/8/8/5PPP/Q5K1 w - - 0 1';
      final first = best(fen, depth: 3);
      // Pretend the position after that move already happened in the game:
      // playing it now would repeat it, which the engine scores as a draw.
      final game = const BishopRules().newGame(fen: fen);
      final after = game.play(ChessMove.parse(first))!.fenAfter;
      expect(best(fen, depth: 3, history: [after]), isNot(first));
    });
  });

  group('difficulty levels', () {
    const start = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

    Map<String, Object?>? run(EngineStrength s, {String fen = start, int seed = 1}) =>
        runEngineSearch(EngineRequest(fen: fen, strength: s, seed: seed).toMap());

    test('every level returns a legal move', () {
      final legal = const BishopRules().newGame().legalMoves.map((m) => m.uci).toSet();
      for (final s in [EngineStrength.beginner, EngineStrength.easy, EngineStrength.medium]) {
        expect(legal, contains(run(s)!['uci']));
      }
    });

    test('Beginner varies its moves and sometimes plays weaker ones', () {
      // Judge every Beginner pick with the same deeper search.
      final judged = {
        for (final (m, score) in Search(EngineBoard.fromFen(start)).scoreRootMoves(depth: 3))
          EngineBoard.toUci(m): score,
      };
      final bestScore = judged.values.reduce(max);
      final picks = <String>{};
      var weaker = 0;
      for (var seed = 0; seed < 40; seed++) {
        final uci = run(EngineStrength.beginner, seed: seed)!['uci']! as String;
        picks.add(uci);
        if (judged[uci]! < bestScore - 30) weaker++;
      }
      expect(picks.length, greaterThan(4), reason: 'different games feel different');
      expect(weaker, greaterThan(0), reason: 'makes some mistakes');
    });

    test('Beginner still takes a free queen (mistakes are capped)', () {
      const fen = '4k3/8/8/3q4/8/8/3R4/4K3 w - - 0 1';
      expect(run(EngineStrength.beginner, fen: fen)!['uci'], 'd2d5');
    });

    test('Easy and Medium take the free queen', () {
      const fen = '4k3/8/8/3q4/8/8/3R4/4K3 w - - 0 1';
      for (var seed = 0; seed < 10; seed++) {
        expect(run(EngineStrength.easy, fen: fen, seed: seed)!['uci'], 'd2d5');
      }
      expect(run(EngineStrength.medium, fen: fen)!['uci'], 'd2d5');
    });

    test('Hard respects its time budget', () {
      final watch = Stopwatch()..start();
      final r = runEngineSearch(EngineRequest(
        fen: 'r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1',
        strength: EngineStrength.hard,
        timeBudgetMs: 800,
      ).toMap());
      expect(r, isNotNull);
      expect(watch.elapsedMilliseconds, lessThan(1500));
      expect(r!['depth'] as int, greaterThanOrEqualTo(4), reason: 'searches deeper than Medium');
    });

    test('returns null when there is no legal move', () {
      expect(run(EngineStrength.medium, fen: '7k/5Q2/6K1/8/8/8/8/8 b - - 0 1'), isNull);
    });
  });

  group('background engine', () {
    test('runs in an isolate and returns a move', () async {
      final engine = BackgroundChessEngine();
      addTearDown(engine.dispose);
      final move = await engine.bestMove(const EngineRequest(
        fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
        strength: EngineStrength.easy,
      ));
      expect(move, isNotNull);
      ChessMove.parse(move!.uci);
    });

    test('cancel stops a long search at once', () async {
      final engine = BackgroundChessEngine();
      addTearDown(engine.dispose);
      final watch = Stopwatch()..start();
      final future = engine.bestMove(const EngineRequest(
        fen: 'r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1',
        strength: EngineStrength(depth: 64, timeMs: 30000),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      engine.cancel();
      expect(await future, isNull);
      expect(watch.elapsedMilliseconds, lessThan(2000));

      // The engine is usable again afterwards.
      final next = await engine.bestMove(const EngineRequest(
        fen: '4k3/8/8/3q4/8/8/3R4/4K3 w - - 0 1',
        strength: EngineStrength.easy,
      ));
      expect(next?.uci, 'd2d5');
    });

    test('a new request replaces the running one', () async {
      final engine = BackgroundChessEngine();
      addTearDown(engine.dispose);
      final first = engine.bestMove(const EngineRequest(
        fen: 'r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1',
        strength: EngineStrength(depth: 64, timeMs: 30000),
      ));
      final second = engine.bestMove(const EngineRequest(
        fen: '4k3/8/8/3q4/8/8/3R4/4K3 w - - 0 1',
        strength: EngineStrength.easy,
      ));
      expect(await first, isNull);
      expect((await second)?.uci, 'd2d5');
    });
  });

  test('50 engine-vs-engine games: every move legal by the rules library', () {
    const rules = BishopRules();
    final levels = [EngineStrength.beginner, EngineStrength.easy, const EngineStrength(depth: 3)];
    var moves = 0, finished = 0;
    for (var g = 0; g < 50; g++) {
      final game = rules.newGame();
      final white = levels[g % 3], black = levels[(g ~/ 3) % 3];
      final history = <String>[];
      while (game.outcome == null && game.history.length < 160) {
        final strength = game.turn.name == 'white' ? white : black;
        final r = runEngineSearch(
          EngineRequest(fen: game.fen, strength: strength, history: history, seed: g * 1000 + moves).toMap(),
        );
        expect(r, isNotNull, reason: 'a move exists in ${game.fen}');
        final uci = r!['uci']! as String;
        history.add(game.fen);
        expect(game.play(ChessMove.parse(uci)), isNotNull, reason: 'illegal $uci in ${game.fen}');
        moves++;
      }
      if (game.outcome != null) finished++;
    }
    expect(moves, greaterThan(2000));
    expect(finished, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
