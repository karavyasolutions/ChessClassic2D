import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/models/square.dart';
import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/core/navigation/app_router.dart';
import 'package:chess_game/core/navigation/routes.dart';
import 'package:chess_game/features/game/controller/game_controller.dart';
import 'package:chess_game/features/game/screens/game_screen.dart';
import 'package:chess_game/features/home/screens/home_screen.dart';
import 'package:chess_game/shared/widgets/board/chess_board.dart';
import 'package:chess_game/shared/widgets/game/promotion_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

/// Plays real moves on the game screen through taps and drags.
void main() {
  GameConfig twoPlayers({String? fen, bool autoFlip = false}) => GameConfig(
        mode: GameMode.twoPlayers,
        timeControl: TimeControl.rapid10,
        startFen: fen,
        autoFlip: autoFlip,
      );

  Future<ProviderContainer> openGame(WidgetTester tester, GameConfig config, {FakeEngine? engine}) async {
    final container = await pumpChessApp(tester, engine: engine);
    container.read(routerProvider).push(Routes.game, extra: config);
    await tester.pumpAndSettle();
    expect(find.byType(GameScreen), findsOneWidget);
    return container;
  }

  ChessBoard board(WidgetTester tester) => tester.widget<ChessBoard>(find.byType(ChessBoard));

  /// Centre of [name] on screen, honouring the board's orientation.
  Offset center(WidgetTester tester, String name) {
    final square = Square.parse(name);
    final rect = tester.getRect(
      find.descendant(of: find.byType(ChessBoard), matching: find.byType(SizedBox)).first,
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

  testWidgets('tap-to-move: select shows legal dots, then the move is played', (tester) async {
    await openGame(tester, twoPlayers());
    expect(find.text('White to move'), findsOneWidget);

    await tester.tapAt(center(tester, 'g1'));
    await tester.pump();
    expect(board(tester).highlights.selected, Square.parse('g1'));
    expect(board(tester).highlights.legalTargets, {Square.parse('f3'), Square.parse('h3')});

    await tester.tapAt(center(tester, 'f3'));
    await tester.pumpAndSettle();
    expect(pieceOn(tester, 'f3'), const Piece(Side.white, PieceKind.knight));
    expect(pieceOn(tester, 'g1'), isNull);
    expect(board(tester).highlights.lastMoveFrom, Square.parse('g1'));
    expect(board(tester).highlights.lastMoveTo, Square.parse('f3'));
    expect(find.text('Black to move'), findsOneWidget);
  });

  testWidgets('drag-and-drop moves a piece; an illegal drop is rejected', (tester) async {
    await openGame(tester, twoPlayers());
    final s = tester.getSize(find.descendant(of: find.byType(ChessBoard), matching: find.byType(SizedBox)).first).width / 8;

    // e2 → e5 is illegal: the pawn stays.
    await tester.timedDragFrom(center(tester, 'e2'), Offset(0, -3 * s), const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(pieceOn(tester, 'e2')?.kind, PieceKind.pawn);
    expect(pieceOn(tester, 'e5'), isNull);

    // e2 → e4 is legal.
    await tester.timedDragFrom(center(tester, 'e2'), Offset(0, -2 * s), const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(pieceOn(tester, 'e4')?.kind, PieceKind.pawn);
    expect(pieceOn(tester, 'e2'), isNull);
  });

  testWidgets('check: red king square, CHECK! and warning line', (tester) async {
    await openGame(tester, twoPlayers());
    await tapMove(tester, 'e2', 'e4');
    await tapMove(tester, 'd7', 'd6');
    await tapMove(tester, 'f1', 'b5');
    expect(find.text('CHECK!'), findsOneWidget);
    expect(find.text('Black king is in check'), findsOneWidget);
    expect(board(tester).highlights.check, Square.parse('e8'));

    // Only check-resolving moves are allowed: the king's knight can't move.
    await tester.tapAt(center(tester, 'g8'));
    await tester.pump();
    expect(board(tester).highlights.selected, isNull);
  });

  testWidgets("checkmate ends the game and offers Play again / Home", (tester) async {
    await openGame(tester, twoPlayers());
    await tapMove(tester, 'f2', 'f3');
    await tapMove(tester, 'e7', 'e5');
    await tapMove(tester, 'g2', 'g4');
    await tapMove(tester, 'd8', 'h4');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('CHECKMATE!'), findsOneWidget);
    expect(find.text('Black wins'), findsOneWidget);
    expect(find.text('PLAY AGAIN'), findsOneWidget);

    await tester.tap(find.text('PLAY AGAIN'));
    await tester.pumpAndSettle();
    expect(find.text('White to move'), findsOneWidget);
    expect(pieceOn(tester, 'd8')?.kind, PieceKind.queen);
  });

  testWidgets('promotion: picker with four pieces, board updates after the choice', (tester) async {
    await openGame(tester, twoPlayers(fen: '7k/P7/8/8/8/8/8/K7 w - - 0 1'));
    await tapMove(tester, 'a7', 'a8');

    expect(find.byType(PromotionPicker), findsOneWidget);
    expect(find.text('Pawn promotion'), findsOneWidget);
    expect(find.text('Choose a piece'), findsOneWidget);
    expect(pieceOn(tester, 'a7')?.kind, PieceKind.pawn);

    await tester.tap(find.byKey(const ValueKey('promote-rook')));
    await tester.pumpAndSettle();
    expect(find.byType(PromotionPicker), findsNothing);
    expect(pieceOn(tester, 'a8'), const Piece(Side.white, PieceKind.rook));
    expect(pieceOn(tester, 'a7'), isNull);
  });

  testWidgets('promotion can be cancelled with the back button', (tester) async {
    await openGame(tester, twoPlayers(fen: '7k/P7/8/8/8/8/8/K7 w - - 0 1'));
    await tapMove(tester, 'a7', 'a8');
    expect(find.byType(PromotionPicker), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PromotionPicker), findsNothing);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(pieceOn(tester, 'a7')?.kind, PieceKind.pawn);
  });

  GameConfig vsComputer({Side human = Side.white, TimeControl time = TimeControl.none}) => GameConfig(
        mode: GameMode.computer,
        difficulty: Difficulty.easy,
        timeControl: time,
        humanSide: human,
      );

  testWidgets('playing Black: the computer opens, taps map to the flipped board', (tester) async {
    final engine = FakeEngine()..script['rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR'] = 'e2e4';
    await openGame(tester, vsComputer(human: Side.black), engine: engine);
    expect(board(tester).orientation, Side.black);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(pieceOn(tester, 'e4')?.kind, PieceKind.pawn, reason: 'computer played 1.e4');
    expect(find.text('Your move'), findsOneWidget);

    await tapMove(tester, 'c7', 'c5');
    expect(pieceOn(tester, 'c5')?.kind, PieceKind.pawn);
  });

  testWidgets('against the computer: it replies automatically; its pieces are locked', (tester) async {
    final engine = FakeEngine();
    await openGame(tester, vsComputer(), engine: engine);
    await tapMove(tester, 'e2', 'e4');
    // pumpAndSettle in tapMove lets the reply arrive; check before/after.
    expect(engine.requests, 1);
    expect(board(tester).position.pieces.length, 32);
    expect(find.text('Your move'), findsOneWidget);
    final lastTo = board(tester).highlights.lastMoveTo!;
    expect(board(tester).position[lastTo]?.side, Side.black, reason: 'the last move was Black\'s');

    // Black's pieces can't be picked up by the human.
    await tester.tapAt(center(tester, 'g8'));
    await tester.pump();
    expect(board(tester).highlights.selected, isNull);
  });

  testWidgets('shows "Computer is thinking…" while waiting', (tester) async {
    await openGame(tester, vsComputer());
    await tester.tapAt(center(tester, 'e2'));
    await tester.pump();
    await tester.tapAt(center(tester, 'e4'));
    await tester.pump();
    expect(find.text('Computer is thinking…'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Your move'), findsOneWidget);
  });

  testWidgets('an illegal engine move is rejected and a legal one played instead', (tester) async {
    final engine = FakeEngine()..script['rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR'] = 'e8e1';
    await openGame(tester, vsComputer(), engine: engine);
    await tapMove(tester, 'e2', 'e4');
    expect(board(tester).position[Square.parse('e8')]?.kind, PieceKind.king);
    expect(find.text('Your move'), findsOneWidget, reason: 'a legal reply was played');
  });

  testWidgets('clocks: only the side to move loses time; increment is added', (tester) async {
    await openGame(tester, twoPlayers().copyWithTime(TimeControl.blitz3plus2));
    expect(find.text('3:00'), findsNWidgets(2));

    testTime.now += const Duration(seconds: 7);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('2:53'), findsOneWidget, reason: 'white is running');
    expect(find.text('3:00'), findsOneWidget, reason: 'black is waiting');

    await tapMove(tester, 'e2', 'e4');
    expect(find.text('2:55'), findsOneWidget, reason: '2:53 + 2 s increment');
    testTime.now += const Duration(seconds: 10);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('2:50'), findsOneWidget, reason: 'black is now running');
  });

  testWidgets('timeout ends the game', (tester) async {
    await openGame(tester, twoPlayers().copyWithTime(TimeControl.blitz5));
    testTime.now += const Duration(minutes: 5, seconds: 1);
    await tester.pump(const Duration(minutes: 5, seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('TIME OUT'), findsOneWidget);
    expect(find.text('Black wins'), findsOneWidget);
    expect(find.text('0:00.0'), findsOneWidget);
  });

  testWidgets('clocks pause while the app is in the background', (tester) async {
    final config = twoPlayers().copyWithTime(TimeControl.blitz5);
    final container = await openGame(tester, config);
    final clock = container.read(gameControllerProvider(config).notifier).clock!;

    testTime.now += const Duration(seconds: 10);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(clock.isPaused, isTrue);

    // Phone locked for half an hour. (No frames are drawn while hidden, so
    // read the clock itself.)
    testTime.now += const Duration(minutes: 30);
    expect(clock.remaining(Side.white), const Duration(minutes: 4, seconds: 50));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    testTime.now += const Duration(seconds: 5);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('4:45'), findsOneWidget, reason: 'white\'s clock continues');
    expect(find.text('5:00'), findsOneWidget, reason: 'black untouched');
  });

  testWidgets('two players with auto-flip: board turns to the side to move', (tester) async {
    await openGame(tester, twoPlayers(autoFlip: true));
    expect(board(tester).orientation, Side.white);
    await tapMove(tester, 'e2', 'e4');
    await tester.pump(GameScreen.flipDelay);
    await tester.pumpAndSettle();
    expect(board(tester).orientation, Side.black);
    await tapMove(tester, 'e7', 'e5');
    await tester.pump(GameScreen.flipDelay);
    await tester.pumpAndSettle();
    expect(board(tester).orientation, Side.white);
  });

  testWidgets('leaving a game in progress asks for confirmation', (tester) async {
    await openGame(tester, twoPlayers());
    await tapMove(tester, 'e2', 'e4');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Leave game?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(GameScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  for (final MapEntry(key: name, value: size) in TestScreens.all.entries) {
    testWidgets('promotion picker and messages fit on $name', (tester) async {
      final container = await pumpChessApp(tester, size: size);
      container.read(routerProvider).push(Routes.game, extra: twoPlayers(fen: '7k/P7/8/8/8/8/8/K7 w - - 0 1'));
      await tester.pumpAndSettle();
      await tapMove(tester, 'a7', 'a8');
      expect(find.byType(PromotionPicker), findsOneWidget);
      expect(tester.takeException(), isNull);
      final picker = tester.getRect(find.byType(PromotionPicker));
      expect(picker.bottom, lessThanOrEqualTo(size.height));
      final boardRect = tester.getRect(find.byType(ChessBoard));
      expect(boardRect.bottom, lessThanOrEqualTo(picker.top), reason: 'picker must not cover the board');
    });
  }
}

extension on GameConfig {
  GameConfig copyWithTime(TimeControl time) => GameConfig(
        mode: mode,
        timeControl: time,
        difficulty: difficulty,
        humanSide: humanSide,
        autoFlip: autoFlip,
        startFen: startFen,
      );
}
