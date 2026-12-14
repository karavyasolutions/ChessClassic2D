import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/core/theme/board_theme.dart';
import 'package:chess_game/features/game/screens/game_screen.dart';
import 'package:chess_game/features/home/screens/home_screen.dart';
import 'package:chess_game/features/how_to_play/screens/how_to_play_screen.dart';
import 'package:chess_game/features/new_game/screens/new_game_screen.dart';
import 'package:chess_game/features/settings/providers/settings_providers.dart';
import 'package:chess_game/features/settings/screens/privacy_policy_screen.dart';
import 'package:chess_game/features/settings/screens/settings_screen.dart';
import 'package:chess_game/shared/widgets/board/chess_board.dart';
import 'package:chess_game/shared/widgets/board/piece_view.dart';
import 'package:material_ui/material_ui.dart' show Switch;
import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';

void main() {
  group('Splash', () {
    testWidgets('first launch shows How to Play, then Got it opens Home and is remembered',
        (tester) async {
      final container = await pumpChessApp(tester, prefs: {});
      expect(find.byType(HowToPlayScreen), findsOneWidget);
      expect(find.text('Welcome! Here is how each piece moves.'), findsOneWidget);

      await tester.ensureVisible(find.text('Got it'));
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(container.read(settingsProvider).hasSeenTutorial, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('app.seenTutorial'), isTrue);
    });

    testWidgets('returning user goes straight to Home', (tester) async {
      await pumpChessApp(tester, skipSplash: false);
      expect(find.text('Loading...'), findsOneWidget);
      await passSplash(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('Home', () {
    testWidgets('shows the four menu options (no puzzles or saved games)', (tester) async {
      await pumpChessApp(tester);
      for (final label in ['Play Computer', 'Two Players', 'How to Play', 'Settings']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      for (final removed in ['Puzzles', 'Saved Games', 'Continue']) {
        expect(find.text(removed), findsNothing, reason: removed);
      }
    });

    testWidgets('Android back asks to confirm exit; Cancel stays on Home', (tester) async {
      await pumpChessApp(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Exit Chess Classic 2D?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Exit Chess Classic 2D?'), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Exit closes the app', (tester) async {
      await pumpChessApp(tester);
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        calls.add(call);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      expect(calls.map((c) => c.method), contains('SystemNavigator.pop'));
    });

    testWidgets('How to Play opens and Got it returns Home', (tester) async {
      await pumpChessApp(tester);
      await tester.tap(find.text('How to Play'));
      await tester.pumpAndSettle();
      expect(find.byType(HowToPlayScreen), findsOneWidget);
      for (final kind in ['pawn', 'knight', 'bishop', 'rook', 'queen', 'king']) {
        expect(find.byKey(ValueKey('demo-$kind')), findsOneWidget, reason: kind);
      }
      await tester.ensureVisible(find.text('Got it'));
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('New Game', () {
    testWidgets('Play Computer shows colour and difficulty', (tester) async {
      await pumpChessApp(tester);
      await tester.tap(find.text('Play Computer'));
      await tester.pumpAndSettle();
      expect(find.byType(NewGameScreen), findsOneWidget);
      expect(find.text('PLAY AS'), findsOneWidget);
      expect(find.text('DIFFICULTY'), findsOneWidget);
      expect(find.text('Time: 10 min'), findsOneWidget);
    });

    testWidgets('Two Players hides colour and difficulty', (tester) async {
      await pumpChessApp(tester);
      await tester.tap(find.text('Two Players'));
      await tester.pumpAndSettle();
      expect(find.byType(NewGameScreen), findsOneWidget);
      expect(find.text('PLAY AS'), findsNothing);
      expect(find.text('DIFFICULTY'), findsNothing);
      expect(find.text('Rotate board after each move'), findsOneWidget);
    });

    testWidgets('Start opens the board with the chosen options and remembers them', (tester) async {
      final container = await pumpChessApp(tester);
      await tester.tap(find.text('Play Computer'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Black'));
      await tester.tap(find.text('Hard'));
      await tester.tap(find.byTooltip('Longer time')); // 10 min -> 15 | 10
      await tester.pump();
      expect(find.text('Time: 15 | 10'), findsOneWidget);

      await tester.ensureVisible(find.text('Start'));
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();

      final game = tester.widget<GameScreen>(find.byType(GameScreen));
      expect(game.config.difficulty, Difficulty.hard);
      expect(game.config.timeControl, TimeControl.rapid15plus10);
      expect(find.text('Computer (Hard)'), findsOneWidget);
      // The computer (White) has already moved and earned its 10 s increment.
      expect(find.text('15:10'), findsOneWidget);
      expect(find.text('15:00'), findsOneWidget);

      final settings = container.read(settingsProvider);
      expect(settings.lastColor, ColorChoice.black);
      expect(settings.lastDifficulty, Difficulty.hard);
      expect(settings.lastTimeControl, TimeControl.rapid15plus10);

      // Back from the game goes Home (New Game was replaced), after
      // confirming: the computer has already moved.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      // Re-opening New Game starts from the remembered choices.
      await tester.tap(find.text('Play Computer'));
      await tester.pumpAndSettle();
      expect(find.text('Time: 15 | 10'), findsOneWidget);
    });

    testWidgets('playing Black flips the board', (tester) async {
      await pumpChessApp(tester, prefs: {'app.seenTutorial': true, 'newGame.color': 'black'});
      await tester.tap(find.text('Play Computer'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Start'));
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      final board = tester.widget<ChessBoard>(find.byType(ChessBoard));
      expect(board.orientation.name, 'black');
      expect(find.byType(PieceView), findsNWidgets(32));
    });
  });

  testWidgets('Settings toggles save immediately', (tester) async {
    final container = await pumpChessApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);

    expect(container.read(settingsProvider).soundOn, isTrue);
    await tester.tap(find.byType(Switch).first); // Sound
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).soundOn, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('settings.sound'), isFalse);

    // Board theme: Walnut by default; picking Coffee saves it at once.
    expect(container.read(settingsProvider).boardTheme, BoardTheme.walnut);
    await tester.tap(find.byKey(const ValueKey('theme-coffee')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).boardTheme, BoardTheme.coffee);
    expect(prefs.getString('settings.boardThemeId'), 'coffee');

    await tester.ensureVisible(find.text('Privacy Policy'));
    await tester.tap(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.text('Disclaimer & Privacy Policy'), findsOneWidget);
    for (final (title, _) in PrivacyPolicyScreen.sections) {
      await tester.scrollUntilVisible(find.text(title), 200);
      expect(find.text(title), findsOneWidget, reason: title);
    }
    await tester.scrollUntilVisible(find.text(PrivacyPolicyScreen.copyright), 200);
    expect(find.text('Thank you for playing! Enjoy responsibly.'), findsOneWidget);
  });
}
