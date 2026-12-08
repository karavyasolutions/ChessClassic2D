/// A board square. `file` 0..7 = a..h, `rank` 0..7 = 1..8.
class Square {
  const Square(this.file, this.rank)
      : assert(file >= 0 && file < 8),
        assert(rank >= 0 && rank < 8);

  /// Parses algebraic names like `e4`.
  factory Square.parse(String name) {
    if (name.length != 2) throw FormatException('Bad square: $name');
    final file = name.codeUnitAt(0) - 'a'.codeUnitAt(0);
    final rank = name.codeUnitAt(1) - '1'.codeUnitAt(0);
    if (file < 0 || file > 7 || rank < 0 || rank > 7) {
      throw FormatException('Bad square: $name');
    }
    return Square(file, rank);
  }

  final int file;
  final int rank;

  bool get isLight => (file + rank).isOdd;

  String get fileName => String.fromCharCode('a'.codeUnitAt(0) + file);
  String get rankName => '${rank + 1}';
  String get name => '$fileName$rankName';

  /// 0..63, a1 = 0, h8 = 63.
  int get index => rank * 8 + file;

  static final List<Square> all = [
    for (var r = 0; r < 8; r++)
      for (var f = 0; f < 8; f++) Square(f, r),
  ];

  @override
  bool operator ==(Object other) =>
      other is Square && other.file == file && other.rank == rank;

  @override
  int get hashCode => index;

  @override
  String toString() => name;
}
