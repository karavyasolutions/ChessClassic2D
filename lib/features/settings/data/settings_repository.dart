import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/game_options.dart';
import 'app_settings.dart';

/// Reads and writes [AppSettings] to local key-value storage.
///
/// Unknown or corrupt values fall back to defaults instead of throwing, so a
/// bad preference can never stop the app from starting.
class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _sound = 'settings.sound';
  static const _vibration = 'settings.vibration';
  static const _legalMoves = 'settings.legalMoves';
  static const _confirmResign = 'settings.confirmResign';
  static const _coordinates = 'settings.coordinates';
  // New key with the 2026-12-09 redesign, so every install starts on Neon.
  static const _boardTheme = 'settings.boardThemeId';
  static const _lastColor = 'newGame.color';
  static const _lastDifficulty = 'newGame.difficulty';
  static const _lastTime = 'newGame.timeControl';
  static const _lastAutoFlip = 'newGame.autoFlip';
  static const _seenTutorial = 'app.seenTutorial';

  AppSettings load() {
    const d = AppSettings();
    return AppSettings(
      soundOn: _prefs.getBool(_sound) ?? d.soundOn,
      vibrationOn: _prefs.getBool(_vibration) ?? d.vibrationOn,
      showLegalMoves: _prefs.getBool(_legalMoves) ?? d.showLegalMoves,
      confirmResign: _prefs.getBool(_confirmResign) ?? d.confirmResign,
      showCoordinates: _prefs.getBool(_coordinates) ?? d.showCoordinates,
      boardThemeId: _prefs.getString(_boardTheme) ?? d.boardThemeId,
      lastColor: _enum(ColorChoice.values, _lastColor, d.lastColor),
      lastDifficulty: _enum(Difficulty.values, _lastDifficulty, d.lastDifficulty),
      lastTimeControl: _enum(TimeControl.values, _lastTime, d.lastTimeControl),
      lastAutoFlip: _prefs.getBool(_lastAutoFlip) ?? d.lastAutoFlip,
      hasSeenTutorial: _prefs.getBool(_seenTutorial) ?? d.hasSeenTutorial,
    );
  }

  Future<void> save(AppSettings s) async {
    try {
      await Future.wait([
        _prefs.setBool(_sound, s.soundOn),
        _prefs.setBool(_vibration, s.vibrationOn),
        _prefs.setBool(_legalMoves, s.showLegalMoves),
        _prefs.setBool(_confirmResign, s.confirmResign),
        _prefs.setBool(_coordinates, s.showCoordinates),
        _prefs.setString(_boardTheme, s.boardThemeId),
        _prefs.setString(_lastColor, s.lastColor.name),
        _prefs.setString(_lastDifficulty, s.lastDifficulty.name),
        _prefs.setString(_lastTime, s.lastTimeControl.name),
        _prefs.setBool(_lastAutoFlip, s.lastAutoFlip),
        _prefs.setBool(_seenTutorial, s.hasSeenTutorial),
      ]);
    } catch (e, st) {
      // Settings stay applied in memory for this session even if disk fails.
      debugPrint('Failed to save settings: $e\n$st');
    }
  }

  T _enum<T extends Enum>(List<T> values, String key, T fallback) {
    final name = _prefs.getString(key);
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}
