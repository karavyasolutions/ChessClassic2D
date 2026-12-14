import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/models/square.dart';
import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/core/navigation/app_router.dart';
import 'package:chess_game/core/navigation/routes.dart';
import 'package:chess_game/features/game/screens/game_screen.dart';
import 'package:chess_game/shared/widgets/board/chess_board.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump_app.dart';

/// Helpers for playing real moves on the game screen through taps.

GameConfig twoPlayers({String? fen, bool autoFlip = false}) => GameConfig(
      mode: GameMode.twoPlayers,
      timeControl: TimeControl.rapid10,
      startFen: fen,
      autoFlip: autoFlip,
    );

/// Boots the app and opens a game with [config].
Future<ProviderContainer> openGame(WidgetTester tester, GameConfig config,
    {FakeEngine? engine, FakeSoundPlayer? sounds, Size size = TestScreens.phone, int? coins}) async {
  final container = await pumpChessApp(
    tester,
    engine: engine,
    sounds: sounds,
    size: size,
    prefs: {'app.seenTutorial': true, if (coins != null) 'rewards.balance': '$coins'},
  );
  container.read(routerProvider).push(Routes.game, extra: config);
  await tester.pumpAndSettle();
  expect(find.byType(GameScreen), findsOneWidget);
  return container;
}

/// The only (or first) board on screen.
ChessBoard board(WidgetTester tester) => tester.widget<ChessBoard>(find.byType(ChessBoard).first);

/// Centre of [name] on screen, honouring the board's orientation.
Offset center(WidgetTester tester, String name) {
  final square = Square.parse(name);
  final rect = tester.getRect(
    find.descendant(of: find.byType(ChessBoard).first, matching: find.byType(SizedBox)).first,
  );
  final s = rect.width / 8;
  final flipped = board(tester).orientation == Side.black;
  final column = flipped ? 7 - square.file : square.file;
  final row = flipped ? square.rank : 7 - square.rank;
  return rect.topLeft + Offset((column + 0.5) * s, (row + 0.5) * s);
}

Future<void> tapMove(WidgetTester tester, String from, String to) async {
  await tester.tapAt(center(tester, from));
  await tester.pump();
  await tester.tapAt(center(tester, to));
  await tester.pumpAndSettle();
}

Piece? pieceOn(WidgetTester tester, String name) => board(tester).position[Square.parse(name)];

/// Plays 1. f3 e5 2. g4 Qh4# in a two-player game and waits for the Result
/// screen.
Future<void> finishWithFoolsMate(WidgetTester tester) async {
  await tapMove(tester, 'f2', 'f3');
  await tapMove(tester, 'e7', 'e5');
  await tapMove(tester, 'g2', 'g4');
  await tapMove(tester, 'd8', 'h4');
  await tester.pump(GameScreen.resultDelay);
  await tester.pumpAndSettle();
}
