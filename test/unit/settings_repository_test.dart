import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/features/settings/data/app_settings.dart';
import 'package:chess_game/features/settings/data/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SettingsRepository> repoWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    return SettingsRepository(await SharedPreferences.getInstance());
  }

  test('fresh install uses defaults', () async {
    final s = (await repoWith({})).load();
    expect(s.soundOn, isTrue);
    expect(s.vibrationOn, isTrue);
    expect(s.showLegalMoves, isTrue);
    expect(s.confirmResign, isTrue);
    expect(s.hasSeenTutorial, isFalse);
    expect(s.lastTimeControl, TimeControl.rapid10);
  });

  test('saved settings survive a reload (restart)', () async {
    final repo = await repoWith({});
    await repo.save(const AppSettings().copyWith(
      soundOn: false,
      vibrationOn: false,
      showLegalMoves: false,
      confirmResign: false,
      showCoordinates: false,
      lastColor: ColorChoice.random,
      lastDifficulty: Difficulty.hard,
      lastTimeControl: TimeControl.blitz3plus2,
      lastAutoFlip: true,
      hasSeenTutorial: true,
    ));

    // A new repository over the same storage = app restart.
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsRepository(prefs).load();
    expect(s.soundOn, isFalse);
    expect(s.vibrationOn, isFalse);
    expect(s.showLegalMoves, isFalse);
    expect(s.confirmResign, isFalse);
    expect(s.showCoordinates, isFalse);
    expect(s.lastColor, ColorChoice.random);
    expect(s.lastDifficulty, Difficulty.hard);
    expect(s.lastTimeControl, TimeControl.blitz3plus2);
    expect(s.lastAutoFlip, isTrue);
    expect(s.hasSeenTutorial, isTrue);
  });

  test('corrupt or unknown stored values fall back to defaults', () async {
    final s = (await repoWith({
      'newGame.difficulty': 'grandmaster',
      'newGame.timeControl': '',
      'settings.boardThemeId': 'does-not-exist',
    }))
        .load();
    expect(s.lastDifficulty, const AppSettings().lastDifficulty);
    expect(s.lastTimeControl, TimeControl.defaultValue);
    expect(s.boardTheme.id, 'walnut');
  });
}
