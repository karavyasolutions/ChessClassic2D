import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/models/square.dart';
import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/core/navigation/app_router.dart';
import 'package:chess_game/core/navigation/routes.dart';
import 'package:chess_game/features/game/controller/game_controller.dart';
import 'package:chess_game/features/game/screens/game_screen.dart';
import 'package:chess_game/features/result/screens/result_screen.dart';
import 'package:chess_game/features/home/screens/home_screen.dart';
import 'package:chess_game/features/settings/providers/settings_providers.dart';
import 'package:chess_game/shared/widgets/pill_button.dart';
import 'package:chess_game/shared/widgets/board/chess_board.dart';
import 'package:chess_game/shared/widgets/game/promotion_picker.dart';
import 'package:material_ui/material_ui.dart' show AlertDialog;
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

  testWidgets('checkmate shows the final position, then the Result screen', (tester) async {
    await openGame(tester, twoPlayers());
    await tapMove(tester, 'f2', 'f3');
    await tapMove(tester, 'e7', 'e5');
    await tapMove(tester, 'g2', 'g4');
    await tapMove(tester, 'd8', 'h4');

    expect(find.text('CHECKMATE!'), findsOneWidget);
    expect(find.text('Checkmate · Black wins'), findsOneWidget);
    await tester.pump(GameScreen.resultDelay);
    await tester.pumpAndSettle();
    expect(find.byType(ResultScreen), findsOneWidget);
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
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('TIME OUT'), findsOneWidget);
    expect(find.text('Time out · Black wins'), findsOneWidget);
    expect(find.text('0:00.0'), findsOneWidget);
    await tester.pump(GameScreen.resultDelay);
    await tester.pumpAndSettle();
    expect(find.text('White ran out of time.'), findsOneWidget);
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

  group('Phase 4', () {
    GameConfig vs(Difficulty d, {Side side = Side.white, TimeControl time = TimeControl.rapid10}) =>
        GameConfig(mode: GameMode.computer, difficulty: d, timeControl: time, humanSide: side);

    const startPlacement = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR';
    Finder inDialog(String text) => find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

    Future<void> finishWithFoolsMate(WidgetTester tester) async {
      await tapMove(tester, 'f2', 'f3');
      await tapMove(tester, 'e7', 'e5');
      await tapMove(tester, 'g2', 'g4');
      await tapMove(tester, 'd8', 'h4');
      await tester.pump(GameScreen.resultDelay);
      await tester.pumpAndSettle();
    }

    testWidgets('controls are Draw, Hint, Resign; there is no Undo', (tester) async {
      await openGame(tester, vs(Difficulty.beginner));
      expect(find.text('Undo'), findsNothing);
      for (final label in ['Draw', 'Hint', 'Resign']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('Medium shows the hints left; Hard has no Hint button', (tester) async {
      await openGame(tester, vs(Difficulty.medium));
      expect(find.text('Hint (3)'), findsOneWidget);

      await openGame(tester, vs(Difficulty.hard));
      expect(find.textContaining('Hint'), findsNothing);
      expect(find.text('Draw'), findsOneWidget);
      expect(find.text('Resign'), findsOneWidget);
    });

    testWidgets('two players have no hints', (tester) async {
      await openGame(tester, twoPlayers());
      expect(find.textContaining('Hint'), findsNothing);
    });

    testWidgets('Hint highlights a move and names it; moving clears it', (tester) async {
      final engine = FakeEngine()..script[startPlacement] = 'g1f3';
      await openGame(tester, vs(Difficulty.medium), engine: engine);
      await tester.tap(find.text('Hint (3)'));
      await tester.pumpAndSettle();

      expect(board(tester).highlights.hintFrom, Square.parse('g1'));
      expect(board(tester).highlights.hintTo, Square.parse('f3'));
      expect(find.text('Hint: Nf3'), findsOneWidget);
      expect(find.text('Hint (2)'), findsOneWidget);

      await tapMove(tester, 'g1', 'f3');
      expect(board(tester).highlights.hintFrom, isNull);
      expect(find.text('Hint: Nf3'), findsNothing);
    });

    testWidgets('Resign asks first, then the Result screen shows the loss', (tester) async {
      await openGame(tester, vs(Difficulty.easy));
      await tester.tap(find.text('Resign'));
      await tester.pumpAndSettle();
      expect(find.text('Resign?'), findsOneWidget);

      await tester.tap(inDialog('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Your move'), findsOneWidget, reason: 'cancel keeps playing');

      await tester.tap(find.text('Resign'));
      await tester.pumpAndSettle();
      await tester.tap(inDialog('Resign'));
      await tester.pump();
      expect(find.text('RESIGNED'), findsOneWidget);

      await tester.pump(GameScreen.resultDelay);
      await tester.pumpAndSettle();
      expect(find.byType(ResultScreen), findsOneWidget);
      expect(find.text('You lost'), findsOneWidget);
      expect(find.text('You resigned.'), findsOneWidget);
    });

    testWidgets('with "Confirm resign" off, Resign ends the game at once', (tester) async {
      final container = await pumpChessApp(tester, prefs: {'app.seenTutorial': true, 'settings.confirmResign': false});
      container.read(routerProvider).push(Routes.game, extra: twoPlayers());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resign'));
      await tester.pump();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Resignation · Black wins'), findsOneWidget);
      await tester.pump(GameScreen.resultDelay);
      await tester.pumpAndSettle();
    });

    testWidgets('two players: a draw offer can be declined or accepted', (tester) async {
      await openGame(tester, twoPlayers());
      await tapMove(tester, 'e2', 'e4');

      await tester.tap(find.text('Draw'));
      await tester.pumpAndSettle();
      expect(find.text('Black offers a draw.\nWhite, do you accept?'), findsOneWidget);
      await tester.tap(inDialog('Decline'));
      await tester.pumpAndSettle();
      expect(find.text('White declined the draw.'), findsOneWidget);
      expect(find.text('Black to move'), findsOneWidget);

      await tester.tap(find.text('Draw'));
      await tester.pumpAndSettle();
      await tester.tap(inDialog('Accept'));
      await tester.pump();
      expect(find.text('DRAW AGREED'), findsWidgets);
      await tester.pump(GameScreen.resultDelay);
      await tester.pumpAndSettle();
      expect(find.text('Both players agreed to a draw.'), findsOneWidget);
    });

    testWidgets('the computer declines a draw in a level position', (tester) async {
      await openGame(tester, vs(Difficulty.medium));
      await tester.tap(find.text('Draw'));
      await tester.pumpAndSettle();
      expect(find.text('The computer declines the draw. Play on!'), findsOneWidget);
      final draw = tester.widget<PillButton>(find.widgetWithText(PillButton, 'Draw'));
      expect(draw.onPressed, isNull, reason: 'no new offer straight away');
    });

    testWidgets('the computer accepts a draw when it is losing', (tester) async {
      final engine = FakeEngine()..scoreCp = 400;
      await openGame(tester, vs(Difficulty.medium), engine: engine);
      await tester.tap(find.text('Draw'));
      await tester.pump();
      await tester.pump();
      expect(find.text('DRAW AGREED'), findsOneWidget);
      await tester.pump(GameScreen.resultDelay);
      await tester.pumpAndSettle();
      expect(find.text('The computer accepted your draw offer.'), findsOneWidget);
    });

    testWidgets('game menu pauses the clock; Sound toggles; Resume continues', (tester) async {
      final config = twoPlayers().copyWithTime(TimeControl.blitz5);
      final container = await openGame(tester, config);
      final clock = container.read(gameControllerProvider(config).notifier).clock!;

      await tester.tap(find.byTooltip('Game menu'));
      await tester.pumpAndSettle();
      expect(find.text('MENU'), findsOneWidget);
      expect(find.text('SAVE GAME'), findsNothing);
      expect(clock.isPaused, isTrue);

      testTime.now += const Duration(minutes: 2);
      await tester.tap(find.text('SOUND: ON'));
      await tester.pumpAndSettle();
      expect(find.text('SOUND: OFF'), findsOneWidget);
      expect(container.read(settingsProvider).soundOn, isFalse);

      await tester.tap(find.text('RESUME'));
      await tester.pumpAndSettle();
      expect(find.text('MENU'), findsNothing);
      expect(clock.isPaused, isFalse);
      expect(clock.remaining(Side.white), const Duration(minutes: 5), reason: 'menu time not counted');
    });

    testWidgets('Back closes the menu and resumes', (tester) async {
      final config = twoPlayers().copyWithTime(TimeControl.blitz5);
      final container = await openGame(tester, config);
      await tester.tap(find.byTooltip('Game menu'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('MENU'), findsNothing);
      expect(container.read(gameControllerProvider(config)).paused, isFalse);
    });

    testWidgets('menu Home asks before abandoning a game in progress', (tester) async {
      await openGame(tester, twoPlayers());
      await tapMove(tester, 'e2', 'e4');
      await tester.tap(find.byTooltip('Game menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('HOME'));
      await tester.pumpAndSettle();
      expect(find.text('Leave game?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(GameScreen), findsOneWidget);
      expect(find.text('MENU'), findsNothing, reason: 'back in the game');

      await tester.tap(find.byTooltip('Game menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('HOME'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Result screen: summary, mini board, Review, Rematch and Home', (tester) async {
      await openGame(tester, twoPlayers());
      await finishWithFoolsMate(tester);

      expect(find.text('CHECKMATE'), findsOneWidget);
      expect(find.text('Black wins!'), findsOneWidget);
      expect(find.text('2 moves  |  0:00'), findsOneWidget);
      final mini = tester.widget<ChessBoard>(find.byKey(const ValueKey('result-board')));
      expect(mini.position[Square.parse('h4')]?.kind, PieceKind.queen);

      await tester.tap(find.text('REVIEW GAME'));
      await tester.pumpAndSettle();
      expect(find.text('REVIEW'), findsOneWidget);
      await tester.tap(find.text('BACK'));
      await tester.pumpAndSettle();
      expect(find.byType(ResultScreen), findsOneWidget);

      await tester.tap(find.text('REMATCH'));
      await tester.pumpAndSettle();
      expect(find.byType(GameScreen), findsOneWidget);
      expect(find.text('White to move'), findsOneWidget);
      expect(pieceOn(tester, 'd8')?.kind, PieceKind.queen, reason: 'fresh board');

      // The rematch is the only page: Back must go Home, not close the app.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Result Home button and Android Back both go Home', (tester) async {
      await openGame(tester, twoPlayers());
      await finishWithFoolsMate(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      await openGame(tester, twoPlayers());
      await finishWithFoolsMate(tester);
      await tester.tap(find.text('HOME'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    for (final MapEntry(key: name, value: size) in TestScreens.all.entries) {
      testWidgets('Result screen and menu fit on $name', (tester) async {
        final container = await pumpChessApp(tester, size: size);
        container.read(routerProvider).push(Routes.game, extra: twoPlayers());
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Game menu'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('RESUME'));
        await tester.pumpAndSettle();

        await finishWithFoolsMate(tester);
        expect(find.byType(ResultScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('HOME'));
        expect(tester.getRect(find.text('HOME')).bottom, lessThanOrEqualTo(size.height));
      });
    }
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
