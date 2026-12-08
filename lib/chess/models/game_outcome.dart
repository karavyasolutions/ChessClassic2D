import 'piece.dart';

/// Why a game ended.
enum GameEndReason {
  checkmate('Checkmate'),
  stalemate('Stalemate'),
  threefoldRepetition('Threefold repetition'),
  fiftyMoveRule('Fifty-move rule'),
  insufficientMaterial('Insufficient material'),
  agreement('Draw by agreement'),
  resignation('Resignation'),
  timeout('Time out');

  const GameEndReason(this.label);
  final String label;
}

/// The final result of a game. `winner == null` means a draw.
class GameOutcome {
  const GameOutcome._(this.winner, this.reason);

  const GameOutcome.win(Side winner, GameEndReason reason) : this._(winner, reason);

  const GameOutcome.draw(GameEndReason reason) : this._(null, reason);

  final Side? winner;
  final GameEndReason reason;

  bool get isDraw => winner == null;

  /// PGN result token.
  String get score => switch (winner) {
        Side.white => '1-0',
        Side.black => '0-1',
        null => '1/2-1/2',
      };

  @override
  bool operator ==(Object other) =>
      other is GameOutcome && other.winner == winner && other.reason == reason;

  @override
  int get hashCode => Object.hash(winner, reason);

  @override
  String toString() => isDraw ? 'Draw (${reason.label})' : '${winner!.label} wins (${reason.label})';
}
