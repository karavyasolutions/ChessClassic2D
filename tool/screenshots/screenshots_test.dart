// A development tool run with flutter test, so test-only APIs are fine here.
// ignore_for_file: invalid_use_of_visible_for_testing_member

// Renders the main screens to PNG files for design review.
//
// Run: flutter test tool/screenshots/screenshots_test.dart
// Output: build/screenshots/<name>.png (phone size, 2x).
//
// Not part of the normal test suite. Uses Roboto (Android's system font) and
// the Material icon font from the Flutter SDK so text renders as on a phone.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:chess_game/app.dart';
import 'package:chess_game/chess/models/board_position.dart';
import 'package:chess_game/chess/models/game_outcome.dart';
import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/rules/bishop_rules.dart';
import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/core/navigation/app_router.dart';
import 'package:chess_game/core/navigation/routes.dart';
import 'package:chess_game/core/services/sound_service.dart';
import 'package:chess_game/core/theme/board_theme.dart';
import 'package:chess_game/features/game/controller/game_controller.dart';
import 'package:chess_game/features/result/game_result.dart';
import 'package:chess_game/features/settings/providers/settings_providers.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test/helpers/pump_app.dart';

Future<void> _loadFonts() async {
  final sdk = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
  final dir = '$sdk/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final w in ['Regular', 'Medium', 'Bold', 'Black', 'Light']) {
    roboto.addFont(File('$dir/Roboto-$w.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
  }
  await roboto.load();
  final poppins = FontLoader('Poppins');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    poppins.addFont(File('assets/fonts/Poppins-$w.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
  }
  await poppins.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(File('$dir/MaterialIcons-Regular.otf').readAsBytes().then((b) => ByteData.sublistView(b)));
  await icons.load();
}

void main() {
  const size = Size(393, 852);
  final boundary = GlobalKey();
  final outDir = Directory('build/screenshots');

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
    outDir.createSync(recursive: true);
  });

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.runAsync(() async {
      final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${outDir.path}/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  Future<ProviderContainer> boot(WidgetTester tester, {Map<String, Object> prefs = const {'app.seenTutorial': true}}) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(prefs);
    final sp = await SharedPreferences.getInstance();
    await tester.pumpWidget(RepaintBoundary(
      key: boundary,
      child: ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          chessEngineProvider.overrideWithValue(FakeEngine()),
          soundPlayerProvider.overrideWithValue(FakeSoundPlayer()),
          clockTimeSourceProvider.overrideWithValue(testTime.call),
          minThinkTimeProvider.overrideWithValue(const Duration(milliseconds: 50)),
        ],
        child: const ChessApp(),
      ),
    ));
    final container = ProviderScope.containerOf(tester.element(find.byType(ChessApp)));
    await passSplash(tester);
    // SVG pieces decode asynchronously.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
  }

  GameResult result() {
    final game = const BishopRules().newGame();
    for (final uci in ['e2e4', 'e7e5', 'f1c4', 'b8c6', 'd1h5', 'g8f6', 'h5f7']) {
      game.play(game.legalMoves.firstWhere((m) => m.uci == uci));
    }
    return GameResult(
      config: const GameConfig(mode: GameMode.computer, difficulty: Difficulty.medium, timeControl: TimeControl.rapid10),
      outcome: const GameOutcome.win(Side.white, GameEndReason.checkmate),
      moves: game.history,
      finalBoard: BoardPosition.fromFen(game.fen),
      duration: const Duration(minutes: 12, seconds: 40),
    );
  }

  testWidgets('screens', (tester) async {
    final c = await boot(tester);
    final router = c.read(routerProvider);
    await shot(tester, '01_home');

    router.push(Routes.newGameFor(GameMode.computer.name));
    await settle(tester);
    await shot(tester, '02_new_game');

    const config = GameConfig(
      mode: GameMode.computer,
      difficulty: Difficulty.medium,
      timeControl: TimeControl.rapid10,
      startFen: 'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5Q2/PPPP1PPP/RNB1K1NR w KQkq - 4 4',
    );
    router.go(Routes.game, extra: config);
    await settle(tester);
    final controller = c.read(gameControllerProvider(config).notifier);
    controller.tapSquare(const BishopRules().newGame(fen: config.startFen).legalMoves.first.from);
    await settle(tester);
    await shot(tester, '03_game');

    await tester.tap(find.byTooltip('Game menu'));
    await settle(tester);
    await shot(tester, '04_menu');

    router.go(Routes.result, extra: result());
    await settle(tester);
    await shot(tester, '05_result');

    router.push(Routes.review, extra: result());
    await settle(tester);
    await shot(tester, '06_review');

    router.go(Routes.home);
    router.push(Routes.howToPlay);
    await settle(tester);
    await shot(tester, '07_how_to_play');

    router.go(Routes.home);
    router.push(Routes.settings);
    await settle(tester);
    await shot(tester, '08_settings');
    router.push(Routes.privacyPolicy);
    await settle(tester);
    await shot(tester, '09_privacy');
  });

  testWidgets('board themes', (tester) async {
    final c = await boot(tester);
    final router = c.read(routerProvider);
    for (final theme in BoardTheme.all) {
      c.read(settingsProvider.notifier).update((s) => s.copyWith(boardThemeId: theme.id));
      final config = GameConfig(
        mode: GameMode.computer,
        difficulty: Difficulty.medium,
        timeControl: TimeControl.rapid10,
        // Varies per theme so each game controller is a fresh one.
        startFen: 'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5Q2/PPPP1PPP/RNB1K1NR w KQkq - ${BoardTheme.all.indexOf(theme)} 4',
      );
      router.go(Routes.game, extra: config);
      await settle(tester);
      // Board textures decode off the test clock.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump();
      final controller = c.read(gameControllerProvider(config).notifier);
      controller.tapSquare(const BishopRules().newGame(fen: config.startFen).legalMoves.first.from);
      await settle(tester);
      await shot(tester, 'theme_${theme.id}');
    }
    router.go(Routes.home);
    router.push(Routes.settings);
    await settle(tester);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump();
    await shot(tester, '08_settings');
  });

  testWidgets('splash', (tester) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'app.seenTutorial': true});
    final sp = await SharedPreferences.getInstance();
    await tester.pumpWidget(RepaintBoundary(
      key: boundary,
      child: ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          soundPlayerProvider.overrideWithValue(FakeSoundPlayer()),
        ],
        child: const ChessApp(),
      ),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    await shot(tester, '00_splash');
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}
