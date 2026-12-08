import 'package:flutter/foundation.dart';

import '../../../core/constants/game_options.dart';
import '../../../core/theme/board_theme.dart';

/// User preferences plus the last New Game selections.
@immutable
class AppSettings {
  const AppSettings({
    this.soundOn = true,
    this.vibrationOn = true,
    this.showLegalMoves = true,
    this.confirmResign = true,
    this.showCoordinates = true,
    this.boardThemeId = 'classic',
    this.lastColor = ColorChoice.white,
    this.lastDifficulty = Difficulty.easy,
    this.lastTimeControl = TimeControl.defaultValue,
    this.lastAutoFlip = false,
    this.hasSeenTutorial = false,
  });

  final bool soundOn;
  final bool vibrationOn;
  final bool showLegalMoves;
  final bool confirmResign;
  final bool showCoordinates;
  final String boardThemeId;
  final ColorChoice lastColor;
  final Difficulty lastDifficulty;
  final TimeControl lastTimeControl;
  final bool lastAutoFlip;
  final bool hasSeenTutorial;

  BoardTheme get boardTheme => BoardTheme.byId(boardThemeId);

  AppSettings copyWith({
    bool? soundOn,
    bool? vibrationOn,
    bool? showLegalMoves,
    bool? confirmResign,
    bool? showCoordinates,
    String? boardThemeId,
    ColorChoice? lastColor,
    Difficulty? lastDifficulty,
    TimeControl? lastTimeControl,
    bool? lastAutoFlip,
    bool? hasSeenTutorial,
  }) =>
      AppSettings(
        soundOn: soundOn ?? this.soundOn,
        vibrationOn: vibrationOn ?? this.vibrationOn,
        showLegalMoves: showLegalMoves ?? this.showLegalMoves,
        confirmResign: confirmResign ?? this.confirmResign,
        showCoordinates: showCoordinates ?? this.showCoordinates,
        boardThemeId: boardThemeId ?? this.boardThemeId,
        lastColor: lastColor ?? this.lastColor,
        lastDifficulty: lastDifficulty ?? this.lastDifficulty,
        lastTimeControl: lastTimeControl ?? this.lastTimeControl,
        lastAutoFlip: lastAutoFlip ?? this.lastAutoFlip,
        hasSeenTutorial: hasSeenTutorial ?? this.hasSeenTutorial,
      );
}
