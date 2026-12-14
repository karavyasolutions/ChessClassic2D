import 'package:chess_game/core/services/ads_service.dart';
import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/core/services/sound_service.dart';
import 'package:chess_game/features/game/controller/game_controller.dart';
import 'package:chess_game/features/game/screens/game_screen.dart';
import 'package:chess_game/features/rewards/providers/reward_providers.dart';
import 'package:chess_game/features/rewards/screens/rewards_screen.dart';
import 'package:chess_game/features/settings/providers/settings_providers.dart';
import 'package:chess_game/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart' show FakeEngine, FakeSoundPlayer, TestScreens;

class FakeRewardedAds implements RewardedAds {
  FakeRewardedAds(this.result);

  RewardedAdResult result;
  int requests = 0;

  @override
  Future<RewardedAdResult> showRewarded() async {
    requests++;
    return result;
  }
}

void main() {
  Future<void> pumpSettings(WidgetTester tester, FakeRewardedAds ads) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final router = GoRouter(
      initialLocation: '/settings/rewards',
      routes: [
        GoRoute(
          path: '/settings/rewards',
          builder: (_, _) => const RewardsScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          rewardedAdsProvider.overrideWithValue(ads),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.dark,
          themeMode: ThemeMode.dark,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpGame(
    WidgetTester tester, {
    required int balance,
    required FakeRewardedAds ads,
  }) async {
    tester.view.physicalSize = TestScreens.phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'rewards.initialized': true,
      'rewards.balance': '$balance',
    });
    final preferences = await SharedPreferences.getInstance();
    const config = GameConfig(
      mode: GameMode.computer,
      difficulty: Difficulty.medium,
      timeControl: TimeControl.none,
    );
    final router = GoRouter(
      initialLocation: '/game',
      routes: [
        GoRoute(
          path: '/game',
          builder: (_, _) => const GameScreen(config: config),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          chessEngineProvider.overrideWithValue(FakeEngine()),
          soundPlayerProvider.overrideWithValue(FakeSoundPlayer()),
          clockTimeSourceProvider.overrideWithValue(() => Duration.zero),
          rewardedAdsProvider.overrideWithValue(ads),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.dark,
          themeMode: ThemeMode.dark,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Settings rewards screen credits only a completed rewarded ad', (
    tester,
  ) async {
    final ads = FakeRewardedAds(RewardedAdResult.earned);
    await pumpSettings(tester, ads);
    expect(find.byType(RewardsScreen), findsOneWidget);
    expect(find.text('100 Coins'), findsOneWidget);

    await tester.tap(find.text('Watch Ad & Earn 10 Coins'));
    await tester.pumpAndSettle();
    expect(find.text('110 Coins'), findsOneWidget);
    expect(ads.requests, 1);
  });

  testWidgets('closing a rewarded ad early does not add coins', (tester) async {
    final ads = FakeRewardedAds(RewardedAdResult.skipped);
    await pumpSettings(tester, ads);
    await tester.tap(find.text('Watch Ad & Earn 10 Coins'));
    await tester.pumpAndSettle();

    expect(find.text('100 Coins'), findsOneWidget);
  });

  testWidgets('hint purchase deducts 10 coins and displays one hint', (
    tester,
  ) async {
    await pumpGame(
      tester,
      balance: 10,
      ads: FakeRewardedAds(RewardedAdResult.unavailable),
    );
    await tester.tap(find.text('Hint'));
    await tester.pumpAndSettle();
    expect(find.text('Current Balance'), findsOneWidget);
    expect(find.text('Remaining Balance'), findsOneWidget);
    expect(find.text('0 Coins'), findsOneWidget);

    await tester.tap(find.text('Claim Hint (10 Coins)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hint:'), findsOneWidget);
    expect(find.text('Get a Hint?'), findsNothing);
  });

  testWidgets('canceling the hint purchase does not deduct coins', (
    tester,
  ) async {
    await pumpGame(
      tester,
      balance: 100,
      ads: FakeRewardedAds(RewardedAdResult.unavailable),
    );
    await tester.tap(find.text('Hint'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hint'));
    await tester.pumpAndSettle();
    expect(find.text('100 Coins'), findsOneWidget);
    expect(find.text('Remaining Balance'), findsOneWidget);
  });

  testWidgets(
    'insufficient balance can earn coins without auto-claiming a hint',
    (tester) async {
      final ads = FakeRewardedAds(RewardedAdResult.earned);
      await pumpGame(tester, balance: 5, ads: ads);
      await tester.tap(find.text('Hint'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'You need 10 coins to get a hint. Watch an ad to earn more coins.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Watch Ad & Earn 10 Coins'));
      await tester.pumpAndSettle();
      expect(find.text('Get a Hint?'), findsNothing);
      expect(ads.requests, 1);

      await tester.tap(find.text('Hint'));
      await tester.pumpAndSettle();
      expect(find.text('15 Coins'), findsOneWidget);
      expect(find.text('5 Coins'), findsOneWidget);
      expect(find.text('Claim Hint (10 Coins)'), findsOneWidget);
    },
  );
}
