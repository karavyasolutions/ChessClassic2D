import 'package:chess_game/chess/models/board_position.dart';
import 'package:chess_game/chess/models/game_outcome.dart';
import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/rules/bishop_rules.dart';
import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/core/navigation/app_router.dart';
import 'package:chess_game/core/navigation/routes.dart';
import 'package:chess_game/features/result/game_result.dart';
import 'package:chess_game/shared/widgets/not_found_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

/// Opens every screen on every test size (and with large text) and checks
/// that nothing overflows or throws.
void main() {
  GameResult foolsMate() {
    final game = const BishopRules().newGame();
    for (final uci in ['f2f3', 'e7e5', 'g2g4', 'd8h4']) {
      game.play(game.legalMoves.firstWhere((m) => m.uci == uci));
    }
    return GameResult(
      config: const GameConfig(mode: GameMode.twoPlayers, timeControl: TimeControl.rapid10),
      outcome: const GameOutcome.win(Side.black, GameEndReason.checkmate),
      moves: game.history,
      finalBoard: BoardPosition.fromFen(game.fen),
      duration: const Duration(minutes: 12, seconds: 40),
    );
  }

  final screens = <String, void Function(ProviderContainer)>{
    'Home': (c) => c.read(routerProvider).go(Routes.home),
    'New Game (computer)': (c) => c.read(routerProvider).push(Routes.newGameFor(GameMode.computer.name)),
    'New Game (two players)': (c) => c.read(routerProvider).push(Routes.newGameFor(GameMode.twoPlayers.name)),
    'Game vs computer': (c) => c.read(routerProvider).push(Routes.game,
        extra: const GameConfig(
            mode: GameMode.computer, difficulty: Difficulty.medium, timeControl: TimeControl.blitz3plus2)),
    'Game two players': (c) => c.read(routerProvider).push(Routes.game,
        extra: const GameConfig(mode: GameMode.twoPlayers, timeControl: TimeControl.none)),
    'Result': (c) => c.read(routerProvider).go(Routes.result, extra: foolsMate()),
    'Review': (c) => c.read(routerProvider).push(Routes.review, extra: foolsMate()),
    'How to Play': (c) => c.read(routerProvider).push(Routes.howToPlay),
    'Settings': (c) => c.read(routerProvider).push(Routes.settings),
    'Privacy policy': (c) => c.read(routerProvider).push(Routes.privacyPolicy),
  };

  final sizes = {
    ...TestScreens.all,
    'phone, large text': TestScreens.phone,
    'small phone, large text': TestScreens.smallPhone,
  };

  for (final MapEntry(key: sizeName, value: size) in sizes.entries) {
    testWidgets('every screen fits on $sizeName', (tester) async {
      if (sizeName.contains('large text')) {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
      final container = await pumpChessApp(tester, size: size);
      for (final MapEntry(key: name, value: open) in screens.entries) {
        open(container);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$name on $sizeName');
      }
    });
  }

  testWidgets('an unknown address shows Page not found with a way Home', (tester) async {
    final container = await pumpChessApp(tester);
    container.read(routerProvider).go('/no-such-page');
    await tester.pumpAndSettle();
    expect(find.byType(NotFoundScreen), findsOneWidget);
    expect(find.text('Page not found'), findsOneWidget);
    await tester.tap(find.text('HOME'));
    await tester.pumpAndSettle();
    expect(find.text('PLAY COMPUTER'), findsOneWidget);
  });

  testWidgets('a game or result address without its data goes Home', (tester) async {
    final container = await pumpChessApp(tester);
    for (final route in [Routes.game, Routes.result, Routes.review]) {
      container.read(routerProvider).go(route);
      await tester.pumpAndSettle();
      expect(find.text('PLAY COMPUTER'), findsOneWidget, reason: route);
    }
  });
}
