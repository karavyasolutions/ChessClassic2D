/// Chess domain types used by the UI.
///
/// These deliberately do not depend on any rules library: the rules adapter
/// converts library types into these, so the library can be replaced without
/// touching widgets.
library;

enum Side {
  white,
  black;

  Side get opposite => this == white ? black : white;
  String get code => this == white ? 'w' : 'b';
  String get label => this == white ? 'White' : 'Black';
}

enum PieceKind {
  pawn('P', 'Pawn'),
  knight('N', 'Knight'),
  bishop('B', 'Bishop'),
  rook('R', 'Rook'),
  queen('Q', 'Queen'),
  king('K', 'King');

  const PieceKind(this.letter, this.label);

  /// Upper-case SAN / FEN letter.
  final String letter;
  final String label;

  static PieceKind fromLetter(String letter) {
    final upper = letter.toUpperCase();
    return values.firstWhere(
      (k) => k.letter == upper,
      orElse: () => throw FormatException('Unknown piece letter: $letter'),
    );
  }
}

class Piece {
  const Piece(this.side, this.kind);

  final Side side;
  final PieceKind kind;

  /// FEN character: upper case for white, lower case for black.
  String get fenChar => side == Side.white ? kind.letter : kind.letter.toLowerCase();

  /// Asset file stem, e.g. `wK`, `bN`.
  String get assetCode => '${side.code}${kind.letter}';

  static Piece fromFenChar(String c) => Piece(
        c == c.toUpperCase() ? Side.white : Side.black,
        PieceKind.fromLetter(c),
      );

  @override
  bool operator ==(Object other) =>
      other is Piece && other.side == side && other.kind == kind;

  @override
  int get hashCode => Object.hash(side, kind);

  @override
  String toString() => fenChar;
}
