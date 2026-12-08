import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/models/square.dart';
import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/core/navigation/app_router.dart';
import 'package:chess_game/core/navigation/routes.dart';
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

  Future<ProviderContainer> openGame(WidgetTester tester, GameConfig config) async {
    final container = await pumpChessApp(tester);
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

  testWidgets('playing Black: flipped board still maps taps to the right squares', (tester) async {
    await openGame(
      tester,
      const GameConfig(
        mode: GameMode.computer,
        difficulty: Difficulty.beginner,
        timeControl: TimeControl.none,
        humanSide: Side.black,
      ),
    );
    expect(board(tester).orientation, Side.black);
    await tapMove(tester, 'e2', 'e4');
    expect(pieceOn(tester, 'e4')?.kind, PieceKind.pawn);
    await tapMove(tester, 'c7', 'c5');
    expect(pieceOn(tester, 'c5')?.kind, PieceKind.pawn);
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
