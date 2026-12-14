import 'package:chess_game/app.dart';
import 'package:chess_game/chess/engine/chess_engine.dart';
import 'package:chess_game/chess/rules/bishop_rules.dart';
import 'package:chess_game/core/services/sound_service.dart';
import 'package:chess_game/core/services/ads_service.dart';
import 'package:chess_game/features/game/controller/game_controller.dart';
import 'package:chess_game/features/settings/providers/settings_providers.dart';
import 'package:chess_game/features/rewards/providers/reward_providers.dart';
import 'package:chess_game/shared/widgets/board/board_illustration.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Common screen sizes (logical pixels, portrait).
abstract final class TestScreens {
  static const smallPhone = Size(320, 568);
  static const phone = Size(393, 852);
  static const tablet = Size(800, 1280);
  static const all = {'small phone': smallPhone, 'phone': phone, 'tablet': tablet};
}

/// Game clocks in widget tests read this instead of real time, so clock
/// values are exact. Advance [now] to make time pass.
class TestTime {
  Duration now = Duration.zero;
  Duration call() => now;
}

final testTime = TestTime();

/// Instant, deterministic stand-in for the real engine (which runs in a
/// background isolate that fake test time can't drive). Plays the first
/// legal move, or the move given in [script] for a position.
class FakeEngine implements ChessEngine {
  final Map<String, String> script = {};

  /// Evaluation returned with every move (for the side to move).
  int scoreCp = 0;
  int requests = 0;
  int cancels = 0;

  @override
  Future<EngineMove?> bestMove(EngineRequest request) async {
    requests++;
    final legal = const BishopRules().newGame(fen: request.fen).legalMoves;
    if (legal.isEmpty) return null;
    final placement = request.fen.split(' ').first;
    final uci = script[placement] ?? legal.first.uci;
    return EngineMove(uci: uci, scoreCp: scoreCp, depth: 1, nodes: 1);
  }

  @override
  void cancel() => cancels++;

  @override
  void dispose() {}
}

/// Records sounds instead of playing them.
class FakeSoundPlayer implements SoundPlayer {
  final List<GameSound> played = [];
  bool preloaded = false;

  @override
  Future<void> preload() async => preloaded = true;

  @override
  void play(GameSound sound) => played.add(sound);

  @override
  void dispose() {}
}

/// Boots the full app (router, theme, providers) with mocked storage and
/// waits past the splash screen.
Future<ProviderContainer> pumpChessApp(
  WidgetTester tester, {
  Map<String, Object> prefs = const {'app.seenTutorial': true},
  Size size = TestScreens.phone,
  bool skipSplash = true,
  FakeEngine? engine,
  FakeSoundPlayer? sounds,
  RewardedAds? rewardedAds,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  testTime.now = Duration.zero;
  SharedPreferences.setMockInitialValues(prefs);
  final sharedPrefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
        chessEngineProvider.overrideWithValue(engine ?? FakeEngine()),
        soundPlayerProvider.overrideWithValue(sounds ?? FakeSoundPlayer()),
        if (rewardedAds != null) rewardedAdsProvider.overrideWithValue(rewardedAds),
        clockTimeSourceProvider.overrideWithValue(testTime.call),
        minThinkTimeProvider.overrideWithValue(const Duration(milliseconds: 50)),
        idleAnimationsProvider.overrideWithValue(false),
      ],
      child: const ChessApp(),
    ),
  );
  final container = ProviderScope.containerOf(tester.element(find.byType(ChessApp)));

  if (skipSplash) await passSplash(tester);
  return container;
}

/// The splash waits a minimum time and loads piece SVGs from the bundle,
/// which needs real async I/O.
Future<void> passSplash(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await tester.pump(const Duration(seconds: 2));
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await tester.pumpAndSettle();
}
