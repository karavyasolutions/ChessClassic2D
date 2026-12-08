import 'package:chess_game/chess/models/game_outcome.dart';
import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/models/square.dart';
import 'package:chess_game/core/constants/game_options.dart';
import 'package:chess_game/features/game/controller/game_controller.dart';
import 'package:chess_game/features/settings/providers/settings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'settings.vibration': false});
    final prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
  });

  GameConfig config({String? fen}) =>
      GameConfig(mode: GameMode.twoPlayers, timeControl: TimeControl.none, startFen: fen);

  /// Reads state and controller for [cfg], keeping the auto-dispose
  /// provider alive for the test.
  (GameController, ProviderSubscription) open(GameConfig cfg) {
    final provider = gameControllerProvider(cfg);
    final sub = container.listen(provider, (_, _) {});
    return (container.read(provider.notifier), sub);
  }

  Square sq(String name) => Square.parse(name);

  test('starts in the standard position with white to move', () {
    final cfg = config();
    final (_, sub) = open(cfg);
    final state = sub.read();
    expect(state.board.pieces, hasLength(32));
    expect(state.turn, Side.white);
    expect(state.selected, isNull);
    expect(state.history, isEmpty);
  });

  test('tap selects own piece, shows targets, second tap moves it', () {
    final cfg = config();
    final (c, sub) = open(cfg);
    c.tapSquare(sq('e2'));
    expect(sub.read().selected, sq('e2'));
    expect(sub.read().targets, {sq('e3'), sq('e4')});

    c.tapSquare(sq('e4'));
    final s = sub.read();
    expect(s.board[sq('e4')], const Piece(Side.white, PieceKind.pawn));
    expect(s.selected, isNull);
    expect(s.turn, Side.black);
    expect(s.lastMove?.san, 'e4');
  });

  test("cannot pick up the opponent's pieces or empty squares", () {
    final (c, sub) = open(config());
    c.tapSquare(sq('e7'));
    expect(sub.read().selected, isNull);
    c.tapSquare(sq('e4'));
    expect(sub.read().selected, isNull);
    // A piece with no legal moves can't be picked up either.
    c.tapSquare(sq('a1'));
    expect(sub.read().selected, isNull);
  });

  test('tapping the selected piece again deselects; tapping another switches', () {
    final (c, sub) = open(config());
    c.tapSquare(sq('g1'));
    c.tapSquare(sq('g1'));
    expect(sub.read().selected, isNull);
    c.tapSquare(sq('g1'));
    c.tapSquare(sq('b1'));
    expect(sub.read().selected, sq('b1'));
  });

  test('tapping an illegal square clears the selection and plays nothing', () {
    final (c, sub) = open(config());
    c.tapSquare(sq('e2'));
    c.tapSquare(sq('e5'));
    expect(sub.read().selected, isNull);
    expect(sub.read().history, isEmpty);
  });

  test('drag and drop: legal drop moves, illegal drop keeps piece selected', () {
    final (c, sub) = open(config());
    expect(c.startDrag(sq('e7')), isFalse, reason: "black's piece on white's turn");
    expect(c.startDrag(sq('g1')), isTrue);
    expect(sub.read().selected, sq('g1'));

    c.drop(sq('g1'), sq('g3'));
    expect(sub.read().history, isEmpty);
    expect(sub.read().selected, sq('g1'));

    c.drop(sq('g1'), null);
    expect(sub.read().history, isEmpty);

    c.drop(sq('g1'), sq('f3'));
    expect(sub.read().board[sq('f3')]?.kind, PieceKind.knight);
    expect(sub.read().turn, Side.black);
  });

  test('promotion waits for a choice, then plays it', () {
    final (c, sub) = open(config(fen: '8/P6k/8/8/8/8/8/K7 w - - 0 1'));
    c.tapSquare(sq('a7'));
    c.tapSquare(sq('a8'));
    var s = sub.read();
    expect(s.promotion, isNotNull);
    expect(s.promotion!.side, Side.white);
    expect(s.board[sq('a7')]?.kind, PieceKind.pawn, reason: 'board updates only after the choice');
    expect(s.history, isEmpty);

    // Further taps are ignored while choosing.
    c.tapSquare(sq('a1'));
    expect(sub.read().promotion, isNotNull);

    c.promote(PieceKind.knight);
    s = sub.read();
    expect(s.promotion, isNull);
    expect(s.board[sq('a8')], const Piece(Side.white, PieceKind.knight));
    expect(s.lastMove?.san, 'a8=N');
  });

  test('cancelling promotion leaves the pawn in place', () {
    final (c, sub) = open(config(fen: '8/P6k/8/8/8/8/8/K7 w - - 0 1'));
    c.drop(sq('a7'), sq('a8'));
    expect(sub.read().promotion, isNotNull);
    c.cancelPromotion();
    expect(sub.read().promotion, isNull);
    expect(sub.read().board[sq('a7')]?.kind, PieceKind.pawn);
    expect(sub.read().turn, Side.white);
  });

  test('captured pieces and material lead', () {
    final (c, sub) = open(config());
    for (final (from, to) in [('e2', 'e4'), ('d7', 'd5'), ('e4', 'd5'), ('d8', 'd5')]) {
      c.tapSquare(sq(from));
      c.tapSquare(sq(to));
    }
    final s = sub.read();
    expect(s.capturedBy(Side.white), [const Piece(Side.black, PieceKind.pawn)]);
    expect(s.capturedBy(Side.black), [const Piece(Side.white, PieceKind.pawn)]);
    expect(s.materialLead(Side.white), 0);
    expect(s.materialLead(Side.black), 0);
  });

  test('check is reported with the king square', () {
    final (c, sub) = open(config());
    for (final (from, to) in [('e2', 'e4'), ('d7', 'd6'), ('f1', 'b5')]) {
      c.tapSquare(sq(from));
      c.tapSquare(sq(to));
    }
    expect(sub.read().inCheck, isTrue);
    expect(sub.read().checkSquare, sq('e8'));
  });

  test('checkmate ends the game; no further input; restart resets', () {
    final (c, sub) = open(config());
    for (final (from, to) in [('f2', 'f3'), ('e7', 'e5'), ('g2', 'g4'), ('d8', 'h4')]) {
      c.tapSquare(sq(from));
      c.tapSquare(sq(to));
    }
    expect(sub.read().outcome, const GameOutcome.win(Side.black, GameEndReason.checkmate));
    expect(sub.read().legalMoves, isEmpty);

    c.tapSquare(sq('a2'));
    expect(sub.read().selected, isNull);
    expect(c.startDrag(sq('a2')), isFalse);

    c.restart();
    expect(sub.read().outcome, isNull);
    expect(sub.read().history, isEmpty);
  });
}
