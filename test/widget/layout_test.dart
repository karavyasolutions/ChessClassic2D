import 'package:chess_game/chess/models/board_position.dart';
import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/shared/widgets/board/chess_board.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

/// Overflow and other layout errors are reported as test exceptions, so
/// simply visiting each screen at each size checks "no overflow".
void main() {
  for (final MapEntry(key: name, value: size) in TestScreens.all.entries) {
    group('$name ${size.width.toInt()}x${size.height.toInt()}', () {
      testWidgets('splash and home lay out without overflow', (tester) async {
        await pumpChessApp(tester, size: size, skipSplash: false);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        await passSplash(tester);
        expect(find.text('Play Computer'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('new game and game board lay out; board is square and fits', (tester) async {
        await pumpChessApp(tester, size: size);
        await tester.tap(find.text('Play Computer'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text('Start'));
        await tester.tap(find.text('Start'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final board = find.byType(ChessBoard);
        final squares = find.descendant(of: board, matching: find.byType(SizedBox)).first;
        final rect = tester.getRect(squares);
        expect(rect.width, rect.height, reason: 'board must be square');
        expect(rect.width % 8, 0, reason: 'all squares equal, whole pixels');
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(size.width));
        expect(rect.width, greaterThan(size.width * 0.5), reason: 'board uses the available width');
      });

      testWidgets('settings and how to play lay out', (tester) async {
        await pumpChessApp(tester, size: size);
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('How to Play'));
        await tester.tap(find.text('How to Play'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('board squares stay equal for awkward sizes', (tester) async {
    for (final side in [101.0, 255.0, 333.0, 999.0]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: side,
              height: side + 40,
              child: ChessBoard(position: BoardPosition.initial, orientation: Side.black),
            ),
          ),
        ),
      );
      final inner = tester.getSize(
        find.descendant(of: find.byType(ChessBoard), matching: find.byType(SizedBox)).first,
      );
      expect(inner.width, inner.height);
      expect(inner.width % 8, 0);
      expect(inner.width, lessThanOrEqualTo(side));
    }
  });
}
