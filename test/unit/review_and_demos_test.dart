import 'package:chess_game/chess/models/board_position.dart';
import 'package:chess_game/chess/models/game_outcome.dart';
import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/models/square.dart';
import 'package:chess_game/chess/rules/bishop_rules.dart';
import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/features/how_to_play/piece_demos.dart';
import 'package:chess_game/features/result/game_result.dart';
import 'package:chess_game/features/review/game_review.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Plays [moves] (UCI) and wraps the game as a finished result.
  GameReview review(List<String> moves, {String? fen}) {
    final game = const BishopRules().newGame(fen: fen);
    for (final m in moves) {
      final move = game.legalMoves.where((l) => l.uci == m).single;
      game.play(move);
    }
    return GameReview(GameResult(
      config: GameConfig(mode: GameMode.twoPlayers, timeControl: TimeControl.none, startFen: fen),
      outcome: const GameOutcome.draw(GameEndReason.agreement),
      moves: game.history,
      finalBoard: BoardPosition.fromFen(game.fen),
      duration: Duration.zero,
    ));
  }

  Square sq(String name) => Square.parse(name);

  group('Review positions', () {
    // Castling, en passant, promotion with capture, and checks in one game.
    const special = [
      'e2e4', 'g8f6', 'e4e5', 'd7d5', 'e5d6', // en passant
      'e7d6', 'g1f3', 'f8e7', 'f1c4', 'e8g8', // black castles
      'e1g1', 'b7b5', 'c4b5', 'c7c5', 'd2d4', 'c5d4', 'b5a4', 'd4d3', 'b1c3', 'd3c2', 'a4b5', 'c2d1q', // promotes
    ];

    test('every position matches a fresh replay of the game', () {
      final r = review(special);
      final replay = const BishopRules().newGame();
      expect(r.positionAt(0).pieces, BoardPosition.initial.pieces);
      for (var ply = 1; ply <= r.lastPly; ply++) {
        replay.play(r.moveAt(ply)!.move);
        expect(r.positionAt(ply).pieces, BoardPosition.fromFen(replay.fen).pieces, reason: 'ply $ply');
      }
      expect(r.positionAt(r.lastPly).pieces, r.result.finalBoard.pieces);
    });

    test('each move\'s animation data turns one position into the next', () {
      final r = review(special);
      for (var ply = 1; ply <= r.lastPly; ply++) {
        final move = r.moveAt(ply)!;
        final pieces = Map.of(r.positionAt(ply - 1).pieces);
        if (move.capturedOn != null) pieces.remove(move.capturedOn);
        final moved = {for (final m in move.movements) m: pieces.remove(m.from)!};
        moved.forEach((m, piece) => pieces[m.to] = piece);
        final promotion = move.move.promotion;
        if (promotion != null) pieces[move.move.to] = Piece(move.piece.side, promotion);
        expect(pieces, r.positionAt(ply).pieces, reason: 'ply $ply ${move.san}');
      }
    });
  });

  group('Review labels', () {
    test('move numbers and notation as in the mockup', () {
      final r = review(['e2e4', 'e7e5', 'g1f3']);
      expect(r.labelAt(0), 'Start position');
      expect(r.labelAt(1), 'Move 1  e4');
      expect(r.labelAt(2), 'Move 1  … e5');
      expect(r.labelAt(3), 'Move 2  Nf3');
      expect([for (var p = 1; p <= 3; p++) r.chipLabelAt(p)], ['1. e4', 'e5', '2. Nf3']);
    });

    test('a game set up with Black to move counts from its FEN', () {
      final r = review(['e8d7', 'e1d2'], fen: '4k3/8/8/8/8/8/4P3/4K3 b - - 0 12');
      expect(r.labelAt(1), 'Move 12  … Kd7');
      expect(r.chipLabelAt(1), '12… Kd7');
      expect(r.labelAt(2), 'Move 13  Kd2');
      expect(r.sideToMoveAt(0), Side.black);
    });

    test('check is highlighted on the checked king', () {
      final r = review(['f2f3', 'e7e5', 'g2g4', 'd8h4']);
      expect(r.checkSquareAt(4), sq('e1'));
      expect(r.checkSquareAt(3), isNull);
      expect(r.checkSquareAt(0), isNull);
    });

    test('a game with no moves only has the start position', () {
      final r = review([]);
      expect(r.lastPly, 0);
      expect(r.labelAt(0), 'Start position');
    });
  });

  group('How to Play demos', () {
    BoardPosition lone(String square, PieceKind kind) =>
        BoardPosition({sq(square): Piece(Side.white, kind)});

    test('piece movement on an empty board', () {
      expect(demoTargets(lone('d4', PieceKind.knight), sq('d4')), hasLength(8));
      expect(demoTargets(lone('a1', PieceKind.knight), sq('a1')), {sq('b3'), sq('c2')});
      expect(demoTargets(lone('d4', PieceKind.bishop), sq('d4')), hasLength(13));
      expect(demoTargets(lone('a1', PieceKind.rook), sq('a1')), hasLength(14));
      expect(demoTargets(lone('d4', PieceKind.queen), sq('d4')), hasLength(27));
      expect(demoTargets(lone('h1', PieceKind.king), sq('h1')), hasLength(3));
      expect(demoTargets(lone('e2', PieceKind.pawn), sq('e2')), {sq('e3'), sq('e4')});
      expect(demoTargets(lone('e3', PieceKind.pawn), sq('e3')), {sq('e4')});
    });

    test('pieces block; enemies can be captured, friends cannot', () {
      final position = BoardPosition({
        sq('a1'): const Piece(Side.white, PieceKind.rook),
        sq('a4'): const Piece(Side.black, PieceKind.pawn),
        sq('c1'): const Piece(Side.white, PieceKind.bishop),
      });
      expect(demoTargets(position, sq('a1')), {sq('a2'), sq('a3'), sq('a4'), sq('b1')});

      final pawn = BoardPosition({
        sq('e2'): const Piece(Side.white, PieceKind.pawn),
        sq('e3'): const Piece(Side.black, PieceKind.knight),
        sq('d3'): const Piece(Side.black, PieceKind.knight),
        sq('f3'): const Piece(Side.white, PieceKind.knight),
      });
      expect(demoTargets(pawn, sq('e2')), {sq('d3')}, reason: 'blocked ahead; captures only diagonally');
    });

    test('there is one demo per piece, and every scripted move is legal for it', () {
      expect(pieceDemos.map((d) => d.kind), PieceKind.values);
      for (final demo in pieceDemos) {
        expect(demo.startPosition[demo.squareAfter(0)]?.kind, demo.kind, reason: demo.name);
        for (var step = 1; step <= demo.steps; step++) {
          final before = demo.positionAfter(step - 1);
          final m = demo.movementTo(step);
          expect(before[m.from]?.kind, demo.kind, reason: '${demo.name} step $step');
          expect(demoTargets(before, m.from), contains(m.to), reason: '${demo.name} step $step');
        }
        final captures = [
          for (var step = 1; step <= demo.steps; step++)
            if (demo.positionAfter(step - 1)[demo.movementTo(step).to] != null) step,
        ];
        expect(captures, isNotEmpty, reason: '${demo.name} shows a capture');
      }
    });
  });
}
