import 'dart:math';

import 'package:chess_game/chess/models/board_position.dart';
import 'package:chess_game/chess/models/game_outcome.dart';
import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/rules/bishop_rules.dart';
import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/features/result/game_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const vsComputer = GameConfig(
    mode: GameMode.computer,
    difficulty: Difficulty.medium,
    timeControl: TimeControl.rapid10,
    humanSide: Side.white,
  );
  const twoPlayers = GameConfig(mode: GameMode.twoPlayers, timeControl: TimeControl.none);

  /// A result after the given moves (UCI) from the start position.
  GameResult result(GameConfig config, GameOutcome outcome,
      {List<String> moves = const [], Duration duration = Duration.zero}) {
    final game = const BishopRules().newGame();
    for (final m in moves) {
      game.play(game.legalMoves.firstWhere((l) => l.uci == m));
    }
    return GameResult(
      config: config,
      outcome: outcome,
      moves: game.history,
      finalBoard: BoardPosition.fromFen(game.fen),
      duration: duration,
    );
  }

  group('texts', () {
    test('checkmate win against the computer', () {
      final r = result(vsComputer, const GameOutcome.win(Side.white, GameEndReason.checkmate),
          moves: ['e2e4', 'e7e5', 'd1h5', 'b8c6', 'f1c4', 'g8f6', 'h5f7'],
          duration: const Duration(minutes: 12, seconds: 40));
      expect(r.title, 'CHECKMATE');
      expect(r.headline, 'You won!');
      expect(r.reasonText, 'You checkmated the computer.');
      expect(r.tone, ResultTone.win);
      expect(r.summary, '4 moves  |  12:40');
    });

    test('loss, resignation and timeout read from the player\'s side', () {
      final loss = result(vsComputer, const GameOutcome.win(Side.black, GameEndReason.resignation));
      expect(loss.title, 'RESIGNED');
      expect(loss.headline, 'You lost');
      expect(loss.reasonText, 'You resigned.');
      expect(loss.tone, ResultTone.loss);

      final timeout = result(vsComputer, const GameOutcome.win(Side.white, GameEndReason.timeout));
      expect(timeout.title, 'TIME OUT');
      expect(timeout.reasonText, 'The computer ran out of time.');
    });

    test('two players name the colours', () {
      final r = result(twoPlayers, const GameOutcome.win(Side.black, GameEndReason.checkmate),
          moves: ['f2f3', 'e7e5', 'g2g4', 'd8h4']);
      expect(r.headline, 'Black wins!');
      expect(r.reasonText, 'Black checkmated White.');
      expect(r.tone, ResultTone.win);
      expect(r.summary, '2 moves  |  0:00');
    });

    test('every draw reason has a title and an explanation', () {
      for (final reason in [
        GameEndReason.stalemate,
        GameEndReason.threefoldRepetition,
        GameEndReason.fiftyMoveRule,
        GameEndReason.insufficientMaterial,
        GameEndReason.agreement,
        GameEndReason.timeout,
      ]) {
        final r = result(twoPlayers, GameOutcome.draw(reason), moves: ['e2e4']);
        expect(r.headline, 'Draw');
        expect(r.tone, ResultTone.draw);
        expect(r.title, isNotEmpty);
        expect(r.reasonText, isNotEmpty);
      }
      expect(result(vsComputer, const GameOutcome.draw(GameEndReason.agreement)).reasonText,
          'The computer accepted your draw offer.');
      expect(result(twoPlayers, const GameOutcome.draw(GameEndReason.stalemate), moves: ['e2e4']).reasonText,
          'Black had no legal move but was not in check.');
    });

    test('one move is singular; long games show hours', () {
      expect(result(twoPlayers, const GameOutcome.draw(GameEndReason.agreement), moves: ['e2e4']).summary,
          '1 move  |  0:00');
      expect(formatDuration(const Duration(hours: 1, minutes: 5, seconds: 9)), '1:05:09');
    });
  });

  group('rematch', () {
    test('keeps every option and is a new game', () {
      final rematch = vsComputer.rematch();
      expect(identical(rematch, vsComputer), isFalse);
      expect(rematch.mode, vsComputer.mode);
      expect(rematch.difficulty, Difficulty.medium);
      expect(rematch.timeControl, TimeControl.rapid10);
      expect(rematch.humanSide, Side.white);
    });

    test('Random colour is drawn again', () {
      const random = GameConfig(
        mode: GameMode.computer,
        difficulty: Difficulty.easy,
        timeControl: TimeControl.none,
        colorChoice: ColorChoice.random,
      );
      final rng = Random(7);
      final sides = {for (var i = 0; i < 20; i++) random.rematch(rng).humanSide};
      expect(sides, {Side.white, Side.black});
    });
  });
}
