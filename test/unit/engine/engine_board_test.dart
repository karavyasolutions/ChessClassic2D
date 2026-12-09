import 'dart:math';

import 'package:chess_game/chess/engine/core/engine_board.dart';
import 'package:chess_game/chess/models/chess_move.dart';
import 'package:chess_game/chess/rules/bishop_rules.dart';
import 'package:flutter_test/flutter_test.dart';

int perft(EngineBoard b, int depth) {
  final moves = <int>[];
  b.generate(moves);
  var nodes = 0;
  for (final m in moves) {
    if (!b.makeMove(m)) continue;
    nodes += depth == 1 ? 1 : perft(b, depth - 1);
    b.unmakeMove();
  }
  return nodes;
}

void main() {
  // Published reference counts (chessprogramming.org/Perft_Results), one
  // level deeper than the rules-library suite because this board is fast.
  final cases = <String, (String, List<int>)>{
    'start': ('rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1', [20, 400, 8902, 197281]),
    'Kiwipete': (
      'r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1',
      [48, 2039, 97862],
    ),
    'position 3': ('8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1', [14, 191, 2812, 43238]),
    'position 4': ('r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1', [6, 264, 9467]),
    'position 4 mirrored': (
      'r2q1rk1/pP1p2pp/Q4n2/bbp1p3/Np6/1B3NBn/pPPP1PPP/R3K2R b KQ - 0 1',
      [6, 264, 9467],
    ),
    'position 5': ('rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8', [44, 1486, 62379]),
    'position 6': (
      'r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 w - - 0 10',
      [46, 2079, 89890],
    ),
  };

  for (final MapEntry(key: name, value: (fen, counts)) in cases.entries) {
    test('perft $name', () {
      final b = EngineBoard.fromFen(fen);
      final hash = (b.hash1, b.hash2);
      for (var d = 1; d <= counts.length; d++) {
        expect(perft(b, d), counts[d - 1], reason: 'depth $d');
      }
      expect((b.hash1, b.hash2), hash, reason: 'unmake restores the hash');
      expect(b.ply, 0);
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  test('matches the rules library move-for-move over 200 random games', () {
    const rules = BishopRules();
    final random = Random(7);
    var positions = 0;
    for (var g = 0; g < 200; g++) {
      final game = rules.newGame();
      final board = EngineBoard.fromFen(game.fen);
      for (var ply = 0; ply < 80 && game.outcome == null; ply++) {
        final expected = game.legalMoves.map((m) => m.uci).toSet();
        final actual = board.legalMoves().map(EngineBoard.toUci).toSet();
        expect(actual, expected, reason: game.fen);
        positions++;

        final pick = game.legalMoves[random.nextInt(game.legalMoves.length)];
        game.play(pick);
        final engineMove = board.legalMoves().firstWhere((m) => EngineBoard.toUci(m) == pick.uci);
        board.makeMove(engineMove);

        // Incremental hash equals a fresh hash of the same FEN.
        final fresh = EngineBoard.fromFen(game.fen);
        expect((board.hash1, board.hash2), (fresh.hash1, fresh.hash2), reason: game.fen);
      }
    }
    expect(positions, greaterThan(5000));
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('UCI round trip', () {
    final b = EngineBoard.fromFen('8/P6k/8/8/8/8/8/K7 w - - 0 1');
    final ucis = b.legalMoves().map(EngineBoard.toUci).toSet();
    expect(ucis, containsAll(['a7a8q', 'a7a8n', 'a7a8r', 'a7a8b']));
    for (final u in ucis) {
      ChessMove.parse(u);
    }
  });
}
