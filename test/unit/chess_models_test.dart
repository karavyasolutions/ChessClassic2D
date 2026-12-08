import 'package:chess_game/chess/models/board_position.dart';
import 'package:chess_game/chess/models/piece.dart';
import 'package:chess_game/chess/models/square.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Square', () {
    test('parses and names squares', () {
      expect(Square.parse('a1'), const Square(0, 0));
      expect(Square.parse('h8'), const Square(7, 7));
      expect(const Square(4, 3).name, 'e4');
      expect(Square.all, hasLength(64));
      expect(Square.all.map((s) => s.index).toSet(), hasLength(64));
    });

    test('rejects invalid names', () {
      for (final bad in ['', 'a', 'i1', 'a9', 'a0', 'e44']) {
        expect(() => Square.parse(bad), throwsFormatException, reason: bad);
      }
    });

    test('colours: a1 and h8 dark, h1 and a8 light', () {
      expect(Square.parse('a1').isLight, isFalse);
      expect(Square.parse('h8').isLight, isFalse);
      expect(Square.parse('h1').isLight, isTrue);
      expect(Square.parse('a8').isLight, isTrue);
    });
  });

  group('BoardPosition', () {
    test('initial position has 32 pieces in standard places', () {
      final p = BoardPosition.initial;
      expect(p.pieces, hasLength(32));
      expect(p[Square.parse('e1')], const Piece(Side.white, PieceKind.king));
      expect(p[Square.parse('d1')], const Piece(Side.white, PieceKind.queen));
      expect(p[Square.parse('e8')], const Piece(Side.black, PieceKind.king));
      expect(p[Square.parse('d8')], const Piece(Side.black, PieceKind.queen));
      expect(p[Square.parse('b1')], const Piece(Side.white, PieceKind.knight));
      expect(p[Square.parse('c8')], const Piece(Side.black, PieceKind.bishop));
      for (var f = 0; f < 8; f++) {
        expect(p[Square(f, 1)], const Piece(Side.white, PieceKind.pawn));
        expect(p[Square(f, 6)], const Piece(Side.black, PieceKind.pawn));
        for (var r = 2; r < 6; r++) {
          expect(p[Square(f, r)], isNull);
        }
      }
    });

    test('finds kings', () {
      final p = BoardPosition.fromFen('8/8/4k3/8/8/8/8/K7 w - - 0 1');
      expect(p.kingOf(Side.white), Square.parse('a1'));
      expect(p.kingOf(Side.black), Square.parse('e6'));
    });

    test('rejects malformed FEN placement', () {
      for (final bad in [
        '8/8/8/8/8/8/8 w - - 0 1', // 7 ranks
        '9/8/8/8/8/8/8/8 w - - 0 1', // 9 files
        'ppppppppp/8/8/8/8/8/8/8 w - - 0 1',
        '7/8/8/8/8/8/8/8 w - - 0 1',
        'x7/8/8/8/8/8/8/8 w - - 0 1',
      ]) {
        expect(() => BoardPosition.fromFen(bad), throwsFormatException, reason: bad);
      }
    });
  });

  test('Piece FEN and asset codes', () {
    expect(Piece.fromFenChar('N'), const Piece(Side.white, PieceKind.knight));
    expect(Piece.fromFenChar('q'), const Piece(Side.black, PieceKind.queen));
    expect(const Piece(Side.black, PieceKind.king).assetCode, 'bK');
    expect(const Piece(Side.white, PieceKind.pawn).fenChar, 'P');
  });
}
