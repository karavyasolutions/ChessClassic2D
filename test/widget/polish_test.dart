import 'package:chess_game/chess/models/board_position.dart';
import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/core/theme/board_theme.dart';
import 'package:chess_game/core/services/sound_service.dart';
import 'package:chess_game/features/game/screens/game_screen.dart';
import 'package:chess_game/features/settings/providers/settings_providers.dart';
import 'package:chess_game/shared/widgets/board/chess_board.dart';
import 'package:chess_game/shared/widgets/board/piece_view.dart';
import 'package:chess_game/shared/widgets/game/player_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/game_helpers.dart';
import '../helpers/pump_app.dart';

void main() {
  /// Taps a move and stops partway through its animation.
  Future<void> startMove(WidgetTester tester, String from, String to) async {
    await tester.tapAt(center(tester, from));
    await tester.pump();
    await tester.tapAt(center(tester, to));
    await tester.pump();
  }

  Finder ghostPiece() => find.descendant(
        of: find.byKey(const ValueKey('captured-ghost')),
        matching: find.byType(PieceView),
      );

  /// Horizontal offset of the black king's piece (0 when not shaking).
  double kingOffset(WidgetTester tester) {
    final king = find.byWidgetPredicate((w) => w is PieceView && w.piece == const Piece(Side.black, PieceKind.king));
    final transforms = find.ancestor(of: king, matching: find.byType(Transform));
    return tester.widgetList<Transform>(transforms).map((t) => t.transform.getTranslation().x).fold(0.0, (a, b) => a + b);
  }

  group('animations', () {
    testWidgets('a captured piece fades out under the capturing piece', (tester) async {
      await openGame(tester, twoPlayers());
      await tapMove(tester, 'e2', 'e4');
      await tapMove(tester, 'd7', 'd5');
      await startMove(tester, 'e4', 'd5');

      await tester.pump(ChessBoard.moveDuration ~/ 2);
      expect(ghostPiece(), findsOneWidget);
      final ghost = tester.widget<PieceView>(ghostPiece());
      expect(ghost.piece, const Piece(Side.black, PieceKind.pawn));
      final opacity = tester.widget<Opacity>(find.ancestor(of: ghostPiece(), matching: find.byType(Opacity)).first);
      expect(opacity.opacity, inExclusiveRange(0, 1));

      await tester.pumpAndSettle();
      expect(ghostPiece(), findsNothing, reason: 'gone when the slide ends');
    });

    testWidgets('a king put in check shakes, then settles', (tester) async {
      await openGame(tester, twoPlayers());
      await tapMove(tester, 'e2', 'e4');
      await tapMove(tester, 'f7', 'f6');
      await startMove(tester, 'd1', 'h5');

      final offsets = <double>[];
      for (var i = 0; i < 8; i++) {
        await tester.pump(ChessBoard.shakeDuration ~/ 9);
        offsets.add(kingOffset(tester));
      }
      expect(offsets.any((x) => x.abs() > 0.5), isTrue, reason: 'king moved: $offsets');
      await tester.pumpAndSettle();
      expect(kingOffset(tester), 0);
      expect(find.text('CHECK!'), findsOneWidget);
    });

    testWidgets('no shake when the phone asks for reduced motion', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await openGame(tester, twoPlayers());
      await tapMove(tester, 'e2', 'e4');
      await tapMove(tester, 'f7', 'f6');
      await startMove(tester, 'd1', 'h5');
      for (var i = 0; i < 6; i++) {
        await tester.pump(ChessBoard.shakeDuration ~/ 7);
        expect(kingOffset(tester), 0);
      }
    });
  });

  group('sounds', () {
    testWidgets('are preloaded at startup and follow the game', (tester) async {
      final sounds = FakeSoundPlayer();
      await pumpChessApp(tester, sounds: sounds);
      expect(sounds.preloaded, isTrue);

      final played = FakeSoundPlayer();
      await openGame(tester, twoPlayers(), sounds: played);
      await tapMove(tester, 'f2', 'f3');
      await tapMove(tester, 'e7', 'e5');
      await tapMove(tester, 'g2', 'g4');
      await tapMove(tester, 'd8', 'h4');
      expect(played.played, [GameSound.move, GameSound.move, GameSound.move, GameSound.win]);
      await tester.pump(GameScreen.resultDelay);
      await tester.pumpAndSettle();
    });

    testWidgets('the Sound switch in the game menu silences them', (tester) async {
      final played = FakeSoundPlayer();
      final container = await openGame(tester, twoPlayers(), sounds: played);
      await tester.tap(find.byTooltip('Game menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sound: On'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).soundOn, isFalse);

      await tapMove(tester, 'e2', 'e4');
      expect(played.played, isEmpty);
    });
  });

  group('board themes', () {
    testWidgets('the game follows the chosen theme: board texture and piece set', (tester) async {
      String texture() =>
          (tester.widget<Image>(find.byKey(const ValueKey('board-texture'))).image as AssetImage).assetName;
      Set<String> sets() => tester.widgetList<PieceView>(find.byType(PieceView)).map((p) => p.set).toSet();

      await openGame(tester, twoPlayers());
      expect(texture(), 'assets/boards/walnut.jpg', reason: 'Walnut is the default');
      expect(sets(), {'staunton'});

      final container = ProviderScope.containerOf(tester.element(find.byType(GameScreen)));
      container.read(settingsProvider.notifier).update((s) => s.copyWith(boardThemeId: BoardTheme.midnightGlass.id));
      await tester.pumpAndSettle();
      expect(texture(), 'assets/boards/midnight_glass.jpg');
      expect(sets(), {'classic'});

      container.read(settingsProvider.notifier).update((s) => s.copyWith(boardThemeId: BoardTheme.walnut.id));
      await tester.pumpAndSettle();

      // Captured pieces in the player bar match the board.
      await tapMove(tester, 'e2', 'e4');
      await tapMove(tester, 'd7', 'd5');
      await tapMove(tester, 'e4', 'd5');
      final captured = find.descendant(of: find.byType(PlayerBar), matching: find.byType(PieceView));
      expect(captured, findsOneWidget);
      expect(tester.widget<PieceView>(captured).set, 'staunton');
    });

    for (final theme in BoardTheme.all) {
      testWidgets('${theme.name} fits small and large boards, both ways up', (tester) async {
        for (final size in [120.0, 360.0]) {
          for (final side in Side.values) {
            await tester.pumpWidget(
              Directionality(
                textDirection: TextDirection.ltr,
                child: Center(
                  child: SizedBox.square(
                    dimension: size,
                    child: ChessBoard(position: BoardPosition.initial, theme: theme, orientation: side),
                  ),
                ),
              ),
            );
            await tester.pump();
            expect(tester.takeException(), isNull);
            final board = tester.getSize(find.byType(ChessBoard));
            expect(board.width, lessThanOrEqualTo(size));
          }
        }
      });
    }
  });
}

