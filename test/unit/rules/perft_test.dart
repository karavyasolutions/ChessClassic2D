import 'package:chess_game/chess/rules/bishop_rules.dart';
import 'package:chess_game/chess/rules/chess_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Perft: count every legal move sequence to a fixed depth and compare with
/// published reference counts (chessprogramming.org/Perft_Results).
///
/// A wrong count at any depth means a move-generation bug (castling, en
/// passant, promotion, pins, checks…). Runs through the app's own
/// [RulesGame] interface, so the adapter is tested, not just the library.
int perft(RulesGame game, int depth) {
  if (depth == 0) return 1;
  var nodes = 0;
  for (final move in game.legalMoves) {
    game.play(move);
    nodes += depth == 1 ? 1 : perft(game, depth - 1);
    game.undo();
  }
  return nodes;
}

void main() {
  const rules = BishopRules();

  final cases = <String, (String, List<int>)>{
    'start position': (
      'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
      [20, 400, 8902],
    ),
    'Kiwipete (castling, EP, promotion, pins)': (
      'r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1',
      [48, 2039],
    ),
    'position 3 (EP discovered checks, rook endgame)': (
      '8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1',
      [14, 191, 2812],
    ),
    'position 4 (promotions, checks)': (
      'r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1',
      [6, 264, 9467],
    ),
    'position 5 (promotion with capture)': (
      'rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8',
      [44, 1486],
    ),
    'position 6 (middlegame)': (
      'r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 w - - 0 10',
      [46, 2079],
    ),
  };

  for (final MapEntry(key: name, value: (fen, counts)) in cases.entries) {
    test('perft $name', () {
      final game = rules.newGame(fen: fen);
      for (var depth = 1; depth <= counts.length; depth++) {
        expect(perft(game, depth), counts[depth - 1], reason: 'depth $depth');
      }
      expect(game.fen, fen, reason: 'undo must restore the exact position');
      expect(game.history, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}
