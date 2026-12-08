import 'package:chess_game/chess/models/board_position.dart';
import 'package:chess_game/chess/models/chess_move.dart';
import 'package:chess_game/chess/models/game_outcome.dart';
import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/models/square.dart';
import 'package:chess_game/chess/rules/bishop_rules.dart';
import 'package:chess_game/chess/rules/chess_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rule-by-rule tests matching chess.md §14 "Chess Rules".
void main() {
  const rules = BishopRules();

  RulesGame game([String? fen]) => rules.newGame(fen: fen);

  /// Plays UCI moves, failing the test if any is rejected.
  RulesGame play(List<String> moves, {String? fen}) {
    final g = game(fen);
    for (final uci in moves) {
      expect(g.play(ChessMove.parse(uci)), isNotNull, reason: '$uci should be legal in ${g.fen}');
    }
    return g;
  }

  Set<String> movesFrom(RulesGame g, String square) =>
      g.movesFrom(Square.parse(square)).map((m) => m.uci).toSet();

  Square sq(String name) => Square.parse(name);

  group('initial position', () {
    test('standard set-up, white to move, 20 moves', () {
      final g = game();
      expect(g.fen, BoardPosition.startFen);
      expect(g.board.pieces, hasLength(32));
      expect(g.turn, Side.white);
      expect(g.legalMoves, hasLength(20));
      expect(g.board[sq('e1')], const Piece(Side.white, PieceKind.king));
      expect(g.board[sq('d8')], const Piece(Side.black, PieceKind.queen));
      expect(g.inCheck, isFalse);
      expect(g.outcome, isNull);
    });

    test('turns alternate', () {
      final g = play(['e2e4']);
      expect(g.turn, Side.black);
      expect(g.play(ChessMove.parse('d2d4')), isNull, reason: 'white cannot move twice');
      play(['e2e4', 'e7e5']);
    });
  });

  group('piece movement', () {
    // Pawns keep enough material on the board for the game to be alive.
    const empty = '4k3/7p/8/8/3X4/8/7P/4K3 w - - 0 1';
    for (final (letter, count) in [('N', 8), ('B', 13), ('R', 14), ('Q', 27)]) {
      test('$letter on d4 has $count moves', () {
        expect(movesFrom(game(empty.replaceFirst('X', letter)), 'd4'), hasLength(count));
      });
    }

    test('king moves one square in every direction', () {
      expect(movesFrom(game('4k3/7p/8/8/3K4/8/7P/8 w - - 0 1'), 'd4'),
          {'d4c3', 'd4d3', 'd4e3', 'd4c4', 'd4e4', 'd4c5', 'd4d5', 'd4e5'});
    });

    test('pawns: two squares from the start, then one; capture diagonally', () {
      expect(movesFrom(game(), 'e2'), {'e2e3', 'e2e4'});
      final g = play(['e2e4', 'd7d5']);
      expect(movesFrom(g, 'e4'), {'e4e5', 'e4d5'});
    });

    test('pieces cannot jump (except knights) or land on their own side', () {
      final g = game();
      expect(movesFrom(g, 'a1'), isEmpty);
      expect(movesFrom(g, 'c1'), isEmpty);
      expect(movesFrom(g, 'b1'), {'b1a3', 'b1c3'});
    });
  });

  group('captures and illegal moves', () {
    test('capture removes the piece and is recorded', () {
      final g = play(['e2e4', 'd7d5']);
      final r = g.play(ChessMove.parse('e4d5'))!;
      expect(r.captured, const Piece(Side.black, PieceKind.pawn));
      expect(r.capturedOn, sq('d5'));
      expect(r.san, 'exd5');
      expect(g.board[sq('d5')], const Piece(Side.white, PieceKind.pawn));
      expect(g.board.pieces, hasLength(31));
    });

    test('illegal moves are rejected and change nothing', () {
      final g = game();
      for (final uci in ['e2e5', 'e7e5', 'a1a3', 'e1e2', 'b1b3', 'd1h5']) {
        expect(g.play(ChessMove.parse(uci)), isNull, reason: uci);
      }
      expect(g.fen, BoardPosition.startFen);
      expect(g.history, isEmpty);
    });

    test('the king cannot move into check', () {
      final g = game('4k3/8/8/8/8/8/3r4/4K3 w - - 0 1');
      expect(movesFrom(g, 'e1'), {'e1d2', 'e1f1'});
    });

    test('the king cannot capture a defended piece', () {
      final g = game('4k3/8/8/8/8/3q4/3r4/4K3 w - - 0 1');
      expect(movesFrom(g, 'e1').contains('e1d2'), isFalse);
    });
  });

  group('castling', () {
    const castleFen = 'r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1';

    test('kingside and queenside, both colours', () {
      final g = game(castleFen);
      final short = g.play(ChessMove.parse('e1g1'))!;
      expect(short.san, 'O-O');
      expect(short.isCastling, isTrue);
      expect(short.movements, hasLength(2));
      expect(g.board[sq('g1')]?.kind, PieceKind.king);
      expect(g.board[sq('f1')]?.kind, PieceKind.rook);
      expect(g.board[sq('h1')], isNull);

      final long = g.play(ChessMove.parse('e8c8'))!;
      expect(long.san, 'O-O-O');
      expect(g.board[sq('c8')]?.kind, PieceKind.king);
      expect(g.board[sq('d8')]?.kind, PieceKind.rook);
      expect(g.board[sq('a8')], isNull);
    });

    test('not through, into, or out of check', () {
      // Black rook on f8 attacks f1: no short castling; long is fine.
      var g = game('4kr2/8/8/8/8/8/8/R3K2R w KQ - 0 1');
      expect(movesFrom(g, 'e1'), isNot(contains('e1g1')));
      expect(movesFrom(g, 'e1'), contains('e1c1'));

      // Rook on g8 attacks the destination square.
      g = game('4k1r1/8/8/8/8/8/8/R3K2R w KQ - 0 1');
      expect(movesFrom(g, 'e1'), isNot(contains('e1g1')));

      // In check: no castling at all.
      g = game('4r1k1/8/8/8/8/8/8/R3K2R w KQ - 0 1');
      expect(g.inCheck, isTrue);
      expect(movesFrom(g, 'e1'), isNot(anyOf(contains('e1g1'), contains('e1c1'))));
    });

    test('queenside is allowed when only b1 is attacked', () {
      final g = game('1r2k3/8/8/8/8/8/8/R3K3 w Q - 0 1');
      expect(movesFrom(g, 'e1'), contains('e1c1'));
    });

    test('blocked by a piece in between', () {
      final g = game('4k3/8/8/8/8/8/8/RN2K1NR w KQ - 0 1');
      expect(movesFrom(g, 'e1'), isNot(anyOf(contains('e1g1'), contains('e1c1'))));
    });

    test('rights are lost after the king or rook moves', () {
      var g = play(['e1f1', 'e8f8', 'f1e1', 'f8e8'], fen: castleFen);
      expect(movesFrom(g, 'e1'), isNot(anyOf(contains('e1g1'), contains('e1c1'))));

      g = play(['h1g1', 'e8f8', 'g1h1', 'f8e8'], fen: castleFen);
      expect(movesFrom(g, 'e1'), isNot(contains('e1g1')));
      expect(movesFrom(g, 'e1'), contains('e1c1'));
    });

    test('rights are lost when the rook is captured', () {
      final g = play(['b2b3', 'a8b8', 'c1b2', 'b8a8', 'b2h8'],
          fen: 'r3k2r/8/8/8/8/8/1P6/R1B1K2R w KQkq - 0 1');
      expect(g.history.last.captured?.kind, PieceKind.rook);
      expect(movesFrom(g, 'e8'), isNot(contains('e8g8')));
    });
  });

  group('en passant', () {
    test('captures the passed pawn immediately after the double step', () {
      final g = play(['e2e4', 'a7a6', 'e4e5', 'd7d5']);
      final r = g.play(ChessMove.parse('e5d6'))!;
      expect(r.isEnPassant, isTrue);
      expect(r.capturedOn, sq('d5'));
      expect(r.captured, const Piece(Side.black, PieceKind.pawn));
      expect(r.san, 'exd6');
      expect(g.board[sq('d5')], isNull);
      expect(g.board[sq('d6')], const Piece(Side.white, PieceKind.pawn));
    });

    test('only on the very next move', () {
      final g = play(['e2e4', 'a7a6', 'e4e5', 'd7d5', 'h2h3', 'h7h6']);
      expect(movesFrom(g, 'e5'), isNot(contains('e5d6')));
    });

    test('not allowed when it would expose the king', () {
      // Capturing b5xc6 e.p. would remove both pawns from the 5th rank and
      // leave the white king attacked by the rook on h5.
      final g = game('8/8/8/KPp4r/8/8/8/7k w - c6 0 1');
      expect(movesFrom(g, 'b5'), isNot(contains('b5c6')));
    });
  });

  group('promotion', () {
    test('to all four pieces, both colours', () {
      for (final kind in [PieceKind.queen, PieceKind.rook, PieceKind.bishop, PieceKind.knight]) {
        final white = game('8/P6k/8/8/8/8/8/K7 w - - 0 1');
        final w = white.play(ChessMove(sq('a7'), sq('a8'), promotion: kind))!;
        expect(w.isPromotion, isTrue);
        expect(w.san, startsWith('a8=${kind.letter}'));
        expect(white.board[sq('a8')], Piece(Side.white, kind));

        final black = game('k7/8/8/8/8/8/p6K/8 b - - 0 1');
        black.play(ChessMove(sq('a2'), sq('a1'), promotion: kind));
        expect(black.board[sq('a1')], Piece(Side.black, kind));
      }
    });

    test('offers exactly four choices; a move without a piece is rejected', () {
      final g = game('8/P6k/8/8/8/8/8/K7 w - - 0 1');
      expect(g.movesBetween(sq('a7'), sq('a8')), hasLength(4));
      expect(g.play(ChessMove(sq('a7'), sq('a8'))), isNull);
    });

    test('promotion with capture', () {
      final g = game('1r5k/P7/8/8/8/8/8/K7 w - - 0 1');
      final r = g.play(ChessMove(sq('a7'), sq('b8'), promotion: PieceKind.queen))!;
      expect(r.captured?.kind, PieceKind.rook);
      expect(r.san, 'axb8=Q+');
    });
  });

  group('pins and discovered attacks', () {
    test('an absolutely pinned piece cannot leave the pin line', () {
      expect(movesFrom(game('4k3/4r3/8/8/8/8/4N3/4K3 w - - 0 1'), 'e2'), isEmpty);
      // A pinned rook may still slide along the pin.
      expect(movesFrom(game('4k3/4r3/8/8/8/8/4R3/4K3 w - - 0 1'), 'e2'),
          {'e2e3', 'e2e4', 'e2e5', 'e2e6', 'e2e7'});
    });

    test('a discovered check is detected', () {
      final g = game('4k3/8/8/8/8/8/4N3/4R2K w - - 0 1');
      final r = g.play(ChessMove.parse('e2c3'))!;
      expect(r.givesCheck, isTrue);
      expect(r.san, 'Nc3+');
      expect(g.inCheck, isTrue);
    });
  });

  group('check and checkmate', () {
    test('check is detected and only check-resolving moves are legal', () {
      final c = play(['e2e4', 'd7d6', 'f1b5']);
      expect(c.inCheck, isTrue);
      expect(c.history.last.givesCheck, isTrue);
      expect(c.history.last.san, 'Bb5+');
      // Block on c6 or d7 with a pawn or piece; Kd7 walks into the bishop.
      expect(c.legalMoves.map((m) => m.uci).toSet(),
          {'c7c6', 'b8c6', 'b8d7', 'c8d7', 'd8d7'});
    });

    test("fool's mate", () {
      final g = play(['f2f3', 'e7e5', 'g2g4', 'd8h4']);
      expect(g.history.last.san, 'Qh4#');
      expect(g.history.last.givesMate, isTrue);
      expect(g.inCheck, isTrue);
      expect(g.legalMoves, isEmpty);
      expect(g.outcome, const GameOutcome.win(Side.black, GameEndReason.checkmate));
      expect(g.play(ChessMove.parse('a2a3')), isNull, reason: 'no moves after mate');
    });

    test("scholar's mate, white wins", () {
      final g = play(['e2e4', 'e7e5', 'f1c4', 'b8c6', 'd1h5', 'g8f6', 'h5f7']);
      expect(g.outcome, const GameOutcome.win(Side.white, GameEndReason.checkmate));
    });
  });

  group('draws', () {
    test('stalemate', () {
      final g = game('k7/8/8/2Q5/8/8/8/7K w - - 0 1');
      g.play(ChessMove.parse('c5b6'));
      expect(g.inCheck, isFalse);
      expect(g.legalMoves, isEmpty);
      expect(g.outcome, const GameOutcome.draw(GameEndReason.stalemate));
    });

    test('threefold repetition', () {
      final g = play(['g1f3', 'g8f6', 'f3g1', 'f6g8', 'g1f3', 'g8f6', 'f3g1']);
      expect(g.outcome, isNull, reason: 'start position seen only twice so far');
      g.play(ChessMove.parse('f6g8'));
      expect(g.outcome, const GameOutcome.draw(GameEndReason.threefoldRepetition));
    });

    test('repetition ignores an en-passant square when no capture is possible', () {
      // The position after 1.e4 recurs after 3.Ng1 and 5.Ng1. The FEN after
      // 1.e4 names e3 as the e.p. square, but no black pawn can capture, so
      // FIDE counts it as the same position.
      final g = play(['e2e4', 'g8f6', 'g1f3', 'f6g8', 'f3g1', 'g8f6', 'g1f3', 'f6g8']);
      expect(g.outcome, isNull);
      g.play(ChessMove.parse('f3g1'));
      expect(g.outcome?.reason, GameEndReason.threefoldRepetition);
    });

    test('repetition counts castling rights', () {
      // After the kings step out and back, the position looks the same but
      // castling rights are gone: it is a new position.
      final g = play(['e1f1', 'e8f8', 'f1e1', 'f8e8', 'e1f1', 'e8f8', 'f1e1', 'f8e8'],
          fen: 'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1');
      expect(g.outcome, isNull);
    });

    test('fifty-move rule', () {
      final g = game('4k3/8/8/8/8/8/8/R3K3 w - - 99 80');
      g.play(ChessMove.parse('a1a2'));
      expect(g.outcome, const GameOutcome.draw(GameEndReason.fiftyMoveRule));
    });

    test('a pawn move or capture resets the fifty-move count', () {
      final g = game('4k3/8/8/8/8/8/P7/R3K3 w - - 99 80');
      g.play(ChessMove.parse('a2a3'));
      expect(g.outcome, isNull);
    });

    test('checkmate on the hundredth half-move wins instead of drawing', () {
      final g = game('k7/8/1K6/8/8/8/8/7R w - - 99 80');
      g.play(ChessMove.parse('h1h8'));
      expect(g.outcome, const GameOutcome.win(Side.white, GameEndReason.checkmate));
    });

    test('insufficient material after a capture', () {
      final g = game('4k3/8/8/8/8/8/3q4/4K3 w - - 0 1');
      g.play(ChessMove.parse('e1d2'));
      expect(g.outcome, const GameOutcome.draw(GameEndReason.insufficientMaterial));
    });
  });

  group('undo', () {
    test('restores position, history and turn, including after mate', () {
      final g = play(['f2f3', 'e7e5', 'g2g4', 'd8h4']);
      final before = play(['f2f3', 'e7e5', 'g2g4']).fen;
      expect(g.undo()?.san, 'Qh4#');
      expect(g.fen, before);
      expect(g.outcome, isNull);
      expect(g.turn, Side.black);
      expect(g.history, hasLength(3));
      while (g.undo() != null) {}
      expect(g.fen, BoardPosition.startFen);
    });
  });

  group('notation', () {
    test('SAN disambiguates and marks checks', () {
      final g = game('k7/8/8/8/8/8/8/1N2KN2 w - - 0 1');
      expect(g.play(ChessMove.parse('b1d2'))!.san, 'Nbd2');
    });

    test('FEN after each move matches the board', () {
      final g = play(['e2e4', 'c7c5', 'g1f3']);
      expect(g.fen, 'rnbqkbnr/pp1ppppp/8/2p5/4P3/5N2/PPPP1PPP/RNBQKB1R b KQkq - 1 2');
      expect(g.history.last.fenAfter, g.fen);
    });

    test('a game can start from any legal FEN', () {
      const fen = 'r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3';
      expect(game(fen).fen, fen);
    });

    test('invalid FENs are rejected', () {
      for (final bad in [
        'not a fen',
        '8/8/8/8/8/8/8/8 w - - 0 1', // no kings
        '4k3/8/8/8/8/8/8/3KK3 w - - 0 1', // two white kings
        'P3k3/8/8/8/8/8/8/4K3 w - - 0 1', // pawn on the 8th rank
        '4k3/8/8/8/8/8/8/r3K3 b - - 0 1', // white (not to move) is in check
        'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR x KQkq - 0 1', // bad side
        'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w XYZ - 0 1', // bad castling
      ]) {
        expect(() => game(bad), throwsFormatException, reason: bad);
      }
    });
  });
}
