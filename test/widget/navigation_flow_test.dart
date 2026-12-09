import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/features/game/screens/game_screen.dart';
import 'package:chess_game/features/home/screens/home_screen.dart';
import 'package:chess_game/features/how_to_play/screens/how_to_play_screen.dart';
import 'package:chess_game/features/new_game/screens/new_game_screen.dart';
import 'package:chess_game/features/settings/providers/settings_providers.dart';
import 'package:chess_game/features/settings/screens/settings_screen.dart';
import 'package:chess_game/shared/widgets/board/chess_board.dart';
import 'package:chess_game/shared/widgets/board/piece_view.dart';
import 'package:chess_game/shared/widgets/placeholder_screen.dart';
import 'package:material_ui/material_ui.dart' show Switch;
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

      await tester.ensureVisible(find.text('GOT IT'));
      await tester.tap(find.text('GOT IT'));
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
    testWidgets('shows the six menu options and no Continue without a saved game', (tester) async {
      await pumpChessApp(tester);
      for (final label in ['PLAY COMPUTER', 'TWO PLAYERS', 'PUZZLES', 'SAVED GAMES', 'HOW TO PLAY', 'SETTINGS']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('CONTINUE'), findsNothing);
    });

    testWidgets('Android back asks to confirm exit; Cancel stays on Home', (tester) async {
      await pumpChessApp(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Exit Chess?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Exit Chess?'), findsNothing);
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

    for (final (label, page) in [
      ('PUZZLES', 'PUZZLES'),
      ('SAVED GAMES', 'SAVED GAMES'),
    ]) {
      testWidgets('$label opens its (placeholder) page and Back returns Home', (tester) async {
        await pumpChessApp(tester);
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceholderScreen), findsOneWidget);
        expect(find.text(page), findsOneWidget);
        await tester.tap(find.text('BACK'));
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);
      });
    }

    testWidgets('How to Play opens and Got it returns Home', (tester) async {
      await pumpChessApp(tester);
      await tester.tap(find.text('HOW TO PLAY'));
      await tester.pumpAndSettle();
      expect(find.byType(HowToPlayScreen), findsOneWidget);
      expect(find.byType(PieceView), findsNWidgets(6));
      await tester.ensureVisible(find.text('GOT IT'));
      await tester.tap(find.text('GOT IT'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('New Game', () {
    testWidgets('Play Computer shows colour and difficulty', (tester) async {
      await pumpChessApp(tester);
      await tester.tap(find.text('PLAY COMPUTER'));
      await tester.pumpAndSettle();
      expect(find.byType(NewGameScreen), findsOneWidget);
      expect(find.text('Play as'), findsOneWidget);
      expect(find.text('Difficulty'), findsOneWidget);
      expect(find.text('Time: 10 min'), findsOneWidget);
    });

    testWidgets('Two Players hides colour and difficulty', (tester) async {
      await pumpChessApp(tester);
      await tester.tap(find.text('TWO PLAYERS'));
      await tester.pumpAndSettle();
      expect(find.byType(NewGameScreen), findsOneWidget);
      expect(find.text('Play as'), findsNothing);
      expect(find.text('Difficulty'), findsNothing);
      expect(find.text('Rotate board after each move'), findsOneWidget);
    });

    testWidgets('Start opens the board with the chosen options and remembers them', (tester) async {
      final container = await pumpChessApp(tester);
      await tester.tap(find.text('PLAY COMPUTER'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Black'));
      await tester.tap(find.text('Hard'));
      await tester.tap(find.byTooltip('Longer time')); // 10 min -> 15 | 10
      await tester.pump();
      expect(find.text('Time: 15 | 10'), findsOneWidget);

      await tester.ensureVisible(find.text('START'));
      await tester.tap(find.text('START'));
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
      await tester.tap(find.text('PLAY COMPUTER'));
      await tester.pumpAndSettle();
      expect(find.text('Time: 15 | 10'), findsOneWidget);
    });

    testWidgets('playing Black flips the board', (tester) async {
      await pumpChessApp(tester, prefs: {'app.seenTutorial': true, 'newGame.color': 'black'});
      await tester.tap(find.text('PLAY COMPUTER'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('START'));
      await tester.tap(find.text('START'));
      await tester.pumpAndSettle();
      final board = tester.widget<ChessBoard>(find.byType(ChessBoard));
      expect(board.orientation.name, 'black');
      expect(find.byType(PieceView), findsNWidgets(32));
    });
  });

  testWidgets('Settings toggles save immediately', (tester) async {
    final container = await pumpChessApp(tester);
    await tester.tap(find.text('SETTINGS'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);

    expect(container.read(settingsProvider).soundOn, isTrue);
    await tester.tap(find.byType(Switch).first); // Sound
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).soundOn, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('settings.sound'), isFalse);

    await tester.ensureVisible(find.text('PRIVACY POLICY'));
    await tester.tap(find.text('PRIVACY POLICY'));
    await tester.pumpAndSettle();
    expect(find.text('Summary'), findsOneWidget);
  });
}
