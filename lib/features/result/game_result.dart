import 'package:flutter/foundation.dart';

import '../../chess/models/board_position.dart';
import '../../chess/models/chess_move.dart';
import '../../chess/models/game_outcome.dart';
import '../../chess/models/piece.dart';
import '../../core/constants/game_options.dart';

/// Whether the result is good news for the person holding the phone.
enum ResultTone { win, loss, draw }

/// A finished game, handed from the game screen to the Result screen (and
/// on to Review). Kept in memory only: games are not saved.
@immutable
class GameResult {
  const GameResult({
    required this.config,
    required this.outcome,
    required this.moves,
    required this.finalBoard,
    required this.duration,
  });

  final GameConfig config;
  final GameOutcome outcome;
  final List<MoveRecord> moves;
  final BoardPosition finalBoard;

  /// Time played, without pauses.
  final Duration duration;

  /// Full moves, counted the usual way (1. e4 e5 is one move).
  int get moveCount => (moves.length + 1) ~/ 2;

  MoveRecord? get lastMove => moves.isEmpty ? null : moves.last;

  ResultTone get tone {
    final winner = outcome.winner;
    if (winner == null) return ResultTone.draw;
    if (!config.vsComputer) return ResultTone.win;
    return winner == config.humanSide ? ResultTone.win : ResultTone.loss;
  }

  /// Big title, as in the mockup ("CHECKMATE").
  String get title => switch (outcome.reason) {
        GameEndReason.checkmate => 'CHECKMATE',
        GameEndReason.stalemate => 'STALEMATE',
        GameEndReason.timeout => 'TIME OUT',
        GameEndReason.resignation => 'RESIGNED',
        GameEndReason.agreement => 'DRAW AGREED',
        GameEndReason.threefoldRepetition ||
        GameEndReason.fiftyMoveRule ||
        GameEndReason.insufficientMaterial =>
          'DRAW',
      };

  /// Who won, from the player's point of view ("You won!").
  String get headline {
    final winner = outcome.winner;
    if (winner == null) return 'Draw';
    if (!config.vsComputer) return '${winner.label} wins!';
    return winner == config.humanSide ? 'You won!' : 'You lost';
  }

  /// Why the game ended, in a sentence.
  String get reasonText {
    final winner = outcome.winner;
    final loser = winner?.opposite;
    return switch (outcome.reason) {
      GameEndReason.checkmate => '${_name(winner!)} checkmated ${_object(loser!)}.',
      GameEndReason.stalemate => '${_name(_sideToMoveAtEnd)} had no legal move but was not in check.',
      GameEndReason.threefoldRepetition => 'The same position appeared three times.',
      GameEndReason.fiftyMoveRule => 'Fifty moves without a capture or a pawn move.',
      GameEndReason.insufficientMaterial => 'Neither side has enough pieces to checkmate.',
      GameEndReason.agreement => config.vsComputer
          ? 'The computer accepted your draw offer.'
          : 'Both players agreed to a draw.',
      GameEndReason.resignation => '${_name(loser!)} resigned.',
      GameEndReason.timeout => winner == null
          ? '${_name(_sideToMoveAtEnd)} ran out of time, but ${_object(_sideToMoveAtEnd.opposite)} '
              'could not checkmate.'
          : '${_name(loser!)} ran out of time.',
    };
  }

  /// "38 moves | 12:40"
  String get summary => '$moveCount ${moveCount == 1 ? 'move' : 'moves'}  |  ${formatDuration(duration)}';

  Side get _sideToMoveAtEnd => moves.length.isEven
      ? (config.startFen == null ? Side.white : _startSide)
      : (config.startFen == null ? Side.black : _startSide.opposite);

  Side get _startSide => config.startFen!.split(' ')[1] == 'b' ? Side.black : Side.white;

  /// Subject form: "You", "The computer", "White".
  String _name(Side side) {
    if (!config.vsComputer) return side.label;
    return side == config.humanSide ? 'You' : 'The computer';
  }

  /// Object form: "you", "the computer", "Black".
  String _object(Side side) {
    if (!config.vsComputer) return side.label;
    return side == config.humanSide ? 'you' : 'the computer';
  }
}

/// `12:40`, or `1:05:09` for an hour or more.
String formatDuration(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = d.inHours;
  final minutes = d.inMinutes.remainder(60);
  final seconds = d.inSeconds.remainder(60);
  return hours > 0 ? '$hours:${two(minutes)}:${two(seconds)}' : '$minutes:${two(seconds)}';
}
