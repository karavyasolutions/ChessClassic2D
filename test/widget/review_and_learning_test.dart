import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/models/square.dart';
import 'package:chess_game/features/how_to_play/piece_demos.dart';
import 'package:chess_game/features/how_to_play/screens/how_to_play_screen.dart';
import 'package:chess_game/features/how_to_play/widgets/piece_demo_board.dart';
import 'package:chess_game/features/result/screens/result_screen.dart';
import 'package:chess_game/features/review/screens/review_screen.dart';
import 'package:chess_game/shared/widgets/board/chess_board.dart';
import 'package:chess_game/shared/widgets/pill_button.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/game_helpers.dart';
import '../helpers/pump_app.dart';

void main() {
  String label(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('review-label'))).data!;

  /// The review screen's icon-only nav buttons, named here by the arrows
  /// they show: << first, < previous, > next, >> last.
  Finder navButton(String arrow) => find.byKey(ValueKey('review-${const {
        '<<': 'First position',
        '<': 'Previous move',
        '>': 'Next move',
        '>>': 'Last position',
      }[arrow]}'));

  PillButton nav(WidgetTester tester, String arrow) => tester.widget<PillButton>(navButton(arrow));

  Future<void> press(WidgetTester tester, String arrow) async {
    await tester.tap(navButton(arrow));
    await tester.pumpAndSettle();
  }

  Future<void> openReview(WidgetTester tester, {Size size = TestScreens.phone}) async {
    await openGame(tester, twoPlayers(), size: size);
    await finishWithFoolsMate(tester);
    await tester.ensureVisible(find.text('Review Game'));
    await tester.tap(find.text('Review Game'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewScreen), findsOneWidget);
  }

  group('Review', () {
    testWidgets('opens on the final position with the mate highlighted', (tester) async {
      await openReview(tester);
      expect(find.text('Review'), findsOneWidget);
      expect(label(tester), 'Move 2  … Qh4#');
      expect(pieceOn(tester, 'h4')?.kind, PieceKind.queen);
      expect(board(tester).highlights.check, Square.parse('e1'));
      expect(nav(tester, '>').onPressed, isNull);
      expect(nav(tester, '>>').onPressed, isNull);
    });

    testWidgets('<< < > >> step through every position', (tester) async {
      await openReview(tester);
      await press(tester, '<');
      expect(label(tester), 'Move 2  g4');
      expect(pieceOn(tester, 'h4'), isNull, reason: 'the queen went back');
      expect(pieceOn(tester, 'd8')?.kind, PieceKind.queen);

      await press(tester, '<<');
      expect(label(tester), 'Start position');
      expect(board(tester).position.pieces, hasLength(32));
      expect(nav(tester, '<').onPressed, isNull);
      expect(nav(tester, '<<').onPressed, isNull);

      await press(tester, '>');
      expect(label(tester), 'Move 1  f3');
      expect(pieceOn(tester, 'f3')?.kind, PieceKind.pawn);
      expect(board(tester).highlights.lastMoveFrom, Square.parse('f2'));

      await press(tester, '>>');
      expect(label(tester), 'Move 2  … Qh4#');
    });

    testWidgets('the move list jumps to a move', (tester) async {
      await openReview(tester);
      expect(find.text('1. f3'), findsOneWidget);
      await tester.tap(find.text('e5'));
      await tester.pumpAndSettle();
      expect(label(tester), 'Move 1  … e5');
      expect(pieceOn(tester, 'e5')?.kind, PieceKind.pawn);
      expect(pieceOn(tester, 'g4'), isNull);
    });

    testWidgets('flip turns the board; Done and Back return to Result', (tester) async {
      await openReview(tester);
      expect(board(tester).orientation, Side.white);
      await tester.tap(find.byTooltip('Flip board'));
      await tester.pumpAndSettle();
      expect(board(tester).orientation, Side.black);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(ResultScreen), findsOneWidget);

      await tester.tap(find.text('Review Game'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ResultScreen), findsOneWidget);
    });

    for (final MapEntry(key: name, value: size) in TestScreens.all.entries) {
      testWidgets('fits on $name', (tester) async {
        await openReview(tester, size: size);
        expect(tester.takeException(), isNull);
        expect(tester.getRect(find.text('Done')).bottom, lessThanOrEqualTo(size.height));
        final boardRect = tester.getRect(find.byType(ChessBoard));
        expect(boardRect.width, greaterThan(size.width * 0.5), reason: 'board stays large');
      });
    }
  });

  group('How to Play demos', () {
    ChessBoard demoBoard(WidgetTester tester) => tester.widget<ChessBoard>(
          find.descendant(of: find.byType(PieceDemoBoard), matching: find.byType(ChessBoard)),
        );

    Future<void> openHowToPlay(WidgetTester tester) async {
      await pumpChessApp(tester);
      await tester.tap(find.text('How to Play'));
      await tester.pumpAndSettle();
      expect(find.byType(HowToPlayScreen), findsOneWidget);
    }

    testWidgets('starts with the pawn, showing its moves as dots', (tester) async {
      await openHowToPlay(tester);
      final b = demoBoard(tester);
      expect(b.position[Square.parse('e2')]?.kind, PieceKind.pawn);
      expect(b.highlights.legalTargets, {Square.parse('e3'), Square.parse('e4')});
      expect(find.textContaining(pieceDemos.first.rule), findsOneWidget);
    });

    testWidgets('choosing a piece shows its rule and its demo', (tester) async {
      await openHowToPlay(tester);
      await tester.tap(find.byKey(const ValueKey('demo-knight')));
      await tester.pump();
      expect(find.textContaining('L-shape'), findsOneWidget);
      expect(demoBoard(tester).position[Square.parse('d4')]?.kind, PieceKind.knight);
      expect(demoBoard(tester).highlights.legalTargets, hasLength(8));
    });

    testWidgets('the demo plays by itself and loops back to the start', (tester) async {
      await openHowToPlay(tester);
      await tester.tap(find.byKey(const ValueKey('demo-rook')));
      await tester.pump();
      final demo = pieceDemos.firstWhere((d) => d.kind == PieceKind.rook);

      for (var step = 1; step <= demo.steps; step++) {
        await tester.pump(PieceDemoBoard.stepInterval);
        await tester.pump(PieceDemoBoard.slideDuration);
        expect(demoBoard(tester).position[demo.squareAfter(step)]?.kind, PieceKind.rook, reason: 'step $step');
      }
      await tester.pump(PieceDemoBoard.stepInterval);
      expect(demoBoard(tester).position.pieces, demo.startPosition.pieces, reason: 'captured piece is back');
    });

    testWidgets('with reduced motion it waits for taps', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await openHowToPlay(tester);

      await tester.pump(PieceDemoBoard.stepInterval * 3);
      expect(demoBoard(tester).position[Square.parse('e2')]?.kind, PieceKind.pawn, reason: 'no auto-play');

      await tester.tap(find.byType(PieceDemoBoard));
      await tester.pumpAndSettle();
      expect(demoBoard(tester).position[Square.parse('e4')]?.kind, PieceKind.pawn);
    });

    for (final MapEntry(key: name, value: size) in TestScreens.all.entries) {
      testWidgets('fits on $name', (tester) async {
        await pumpChessApp(tester, size: size, prefs: {});
        expect(find.byType(HowToPlayScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Got it'));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
