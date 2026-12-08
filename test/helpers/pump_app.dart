import 'package:chess_game/app.dart';
import 'package:chess_game/features/settings/providers/settings_providers.dart';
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

/// Boots the full app (router, theme, providers) with mocked storage and
/// waits past the splash screen.
Future<ProviderContainer> pumpChessApp(
  WidgetTester tester, {
  Map<String, Object> prefs = const {'app.seenTutorial': true},
  Size size = TestScreens.phone,
  bool skipSplash = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(prefs);
  final sharedPrefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(sharedPrefs)],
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
