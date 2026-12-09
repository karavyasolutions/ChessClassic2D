import 'dart:math';

import '../../chess/models/piece.dart';

enum GameMode {
  computer('Play Computer'),
  twoPlayers('Two Players');

  const GameMode(this.label);
  final String label;
}

/// Computer strength and the help each level allows (PDF §4 + agreed rules).
enum Difficulty {
  beginner('Beginner', hintLimit: null, forcesLegalMoves: true),
  easy('Easy', hintLimit: null, forcesLegalMoves: false),
  medium('Medium', hintLimit: 3, forcesLegalMoves: false),
  hard('Hard', hintLimit: 0, forcesLegalMoves: false);

  const Difficulty(
    this.label, {
    required this.hintLimit,
    required this.forcesLegalMoves,
  });

  final String label;

  /// Hints per game. `null` = unlimited, `0` = none.
  final int? hintLimit;

  /// Beginner always shows legal-move dots regardless of the setting.
  final bool forcesLegalMoves;

  bool get allowsHints => hintLimit != 0;
}

enum ColorChoice {
  white('White'),
  black('Black'),
  random('Random');

  const ColorChoice(this.label);
  final String label;

  /// The side the human plays. [random] picks either side with equal odds.
  Side resolve([Random? random]) => switch (this) {
        ColorChoice.white => Side.white,
        ColorChoice.black => Side.black,
        ColorChoice.random => (random ?? Random()).nextBool() ? Side.white : Side.black,
      };
}

/// A clock setting. `initial == null` means the game is untimed.
enum TimeControl {
  none('No clock', null, Duration.zero),
  blitz3plus2('3 | 2', Duration(minutes: 3), Duration(seconds: 2)),
  blitz5('5 min', Duration(minutes: 5), Duration.zero),
  rapid10('10 min', Duration(minutes: 10), Duration.zero),
  rapid15plus10('15 | 10', Duration(minutes: 15), Duration(seconds: 10)),
  classical30('30 min', Duration(minutes: 30), Duration.zero);

  const TimeControl(this.label, this.initial, this.increment);

  final String label;
  final Duration? initial;
  final Duration increment;

  bool get isTimed => initial != null;

  /// Default from the PDF mockup ("Time: 10 min").
  static const defaultValue = rapid10;
}

/// Everything needed to start a game. Produced by the New Game screen.
class GameConfig {
  const GameConfig({
    required this.mode,
    required this.timeControl,
    this.difficulty,
    this.humanSide = Side.white,
    this.colorChoice = ColorChoice.white,
    this.autoFlip = false,
    this.startFen,
  }) : assert(mode == GameMode.twoPlayers || difficulty != null,
            'Computer games need a difficulty');

  final GameMode mode;
  final TimeControl timeControl;

  /// Only for [GameMode.computer].
  final Difficulty? difficulty;

  /// Side the human plays against the computer (board is drawn from this
  /// side). For two-player games this is the side at the bottom initially.
  final Side humanSide;

  /// What the player picked on New Game; [ColorChoice.random] is drawn
  /// again for a rematch.
  final ColorChoice colorChoice;

  /// Two players: rotate the board after every move.
  final bool autoFlip;

  /// Position to start from; `null` = the standard starting position.
  final String? startFen;

  bool get vsComputer => mode == GameMode.computer;

  /// Settings for a new game with the same options. Always a new object, so
  /// the rematch gets its own game controller.
  GameConfig rematch([Random? random]) => GameConfig(
        mode: mode,
        timeControl: timeControl,
        difficulty: difficulty,
        humanSide: vsComputer && colorChoice == ColorChoice.random ? colorChoice.resolve(random) : humanSide,
        colorChoice: colorChoice,
        autoFlip: autoFlip,
        startFen: startFen,
      );
}
