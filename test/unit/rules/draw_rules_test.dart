import 'package:chess_game/chess/models/board_position.dart';
import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/rules/draw_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  bool insufficient(String placement) =>
      DrawRules.isInsufficientMaterial(BoardPosition.fromFen('$placement w - - 0 1'));

  group('insufficient material (dead position)', () {
    test('draws', () {
      expect(insufficient('4k3/8/8/8/8/8/8/4K3'), isTrue, reason: 'K v K');
      expect(insufficient('4k3/8/8/8/8/8/8/2B1K3'), isTrue, reason: 'KB v K');
      expect(insufficient('4k3/8/8/8/8/8/8/1N2K3'), isTrue, reason: 'KN v K');
      expect(insufficient('4kn2/8/8/8/8/8/8/4K3'), isTrue, reason: 'K v KN');
      // c1 and f8 are both dark squares.
      expect(insufficient('4kb2/8/8/8/8/8/8/2B1K3'), isTrue, reason: 'KB v KB, same colour');
      expect(insufficient('4kb2/8/8/8/8/8/8/1BB1K3'), isFalse, reason: 'b1 is a light square');
      expect(insufficient('4k3/8/8/8/8/4B3/8/2B1K3'), isTrue, reason: 'two bishops, both on dark squares (c1, e3)');
    });

    test('playable: mate is still possible', () {
      expect(insufficient('4k3/8/8/8/8/8/4P3/4K3'), isFalse, reason: 'pawn');
      expect(insufficient('4k3/8/8/8/8/8/8/R3K3'), isFalse, reason: 'rook');
      expect(insufficient('4k3/8/8/8/8/8/8/3QK3'), isFalse, reason: 'queen');
      expect(insufficient('4k3/8/8/8/8/8/8/1NB1K3'), isFalse, reason: 'KBN v K');
      expect(insufficient('4k3/8/8/8/8/8/8/1N2KN2'), isFalse, reason: 'KNN v K');
      expect(insufficient('4kn2/8/8/8/8/8/8/1N2K3'), isFalse, reason: 'KN v KN');
      expect(insufficient('4k1b1/8/8/8/8/8/8/2B1K3'), isFalse, reason: 'opposite-colour bishops');
      expect(insufficient('4kn2/8/8/8/8/8/8/2B1K3'), isFalse, reason: 'KB v KN');
    });
  });

  group('repetition key', () {
    const fen = 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1';

    test('drops the en-passant square unless a capture is possible', () {
      expect(DrawRules.repetitionKey(fen, enPassantPossible: false), endsWith(' b KQkq -'));
      expect(DrawRules.repetitionKey(fen, enPassantPossible: true), endsWith(' b KQkq e3'));
    });

    test('ignores move counters', () {
      final later = fen.replaceFirst(' 0 1', ' 6 4');
      expect(DrawRules.repetitionKey(later, enPassantPossible: false),
          DrawRules.repetitionKey(fen, enPassantPossible: false));
    });
  });

  test('half-move clock', () {
    expect(DrawRules.halfMoveClock('4k3/8/8/8/8/8/8/R3K3 w - - 37 80'), 37);
    expect(DrawRules.halfMoveClock('4k3/8/8/8/8/8/8/R3K3 w - -'), 0);
  });

  group('mating material (decides a timeout)', () {
    bool canMate(String placement, Side side) =>
        DrawRules.hasMatingMaterial(BoardPosition.fromFen('$placement w - - 0 1'), side);

    test('cannot mate', () {
      expect(canMate('4k3/8/8/8/8/8/4P3/4K3', Side.black), isFalse, reason: 'lone king');
      expect(canMate('4k3/8/8/8/8/8/8/2N1K3', Side.white), isFalse, reason: 'knight v bare king');
      expect(canMate('4k3/8/8/8/8/4B3/8/2B1K3', Side.white), isFalse, reason: 'same-colour bishops');
    });

    test('can mate', () {
      expect(canMate('4k3/8/8/8/8/8/8/R3K3', Side.white), isTrue, reason: 'rook');
      expect(canMate('4k3/8/8/8/8/8/4P3/4K3', Side.white), isTrue, reason: 'pawn can promote');
      expect(canMate('4k3/4p3/8/8/8/8/8/2N1K3', Side.white), isTrue, reason: 'knight; defender can block');
      expect(canMate('4k3/8/8/8/8/8/8/1NN1K3', Side.white), isTrue, reason: 'two knights');
      expect(canMate('4k3/8/8/8/8/8/8/1BB1K3', Side.white), isTrue, reason: 'opposite-colour bishops');
    });
  });
}
