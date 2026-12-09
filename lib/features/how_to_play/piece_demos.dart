import '../../chess/models/board_position.dart';
import '../../chess/models/chess_move.dart';
import '../../chess/models/piece.dart';
import '../../chess/models/square.dart';

/// A short scripted demonstration of one piece for How to Play: a White
/// piece walks through [moves], sometimes capturing a Black piece.
class PieceDemo {
  const PieceDemo({
    required this.kind,
    required this.name,
    required this.rule,
    required this.start,
    required this.moves,
  });

  final PieceKind kind;
  final String name;
  final String rule;

  /// Starting pieces, as `square name → piece`.
  final Map<String, Piece> start;

  /// The demonstrated piece's moves, as `(from, to)` square names.
  final List<(String, String)> moves;

  BoardPosition get startPosition =>
      BoardPosition({for (final e in start.entries) Square.parse(e.key): e.value});

  int get steps => moves.length;

  /// Position after [step] moves (0 = start).
  BoardPosition positionAfter(int step) {
    final pieces = Map.of(startPosition.pieces);
    for (final (from, to) in moves.take(step)) {
      final piece = pieces.remove(Square.parse(from))!;
      pieces[Square.parse(to)] = piece;
    }
    return BoardPosition(pieces);
  }

  /// The move played to reach [step] (step ≥ 1).
  PieceMovement movementTo(int step) {
    final (from, to) = moves[step - 1];
    return PieceMovement(Square.parse(from), Square.parse(to));
  }

  /// Square of the demonstrated piece after [step] moves.
  Square squareAfter(int step) => Square.parse(step == 0 ? moves.first.$1 : moves[step - 1].$2);
}

const _w = Side.white;
const _b = Side.black;

/// One demo per piece, in the order pieces are usually taught.
const pieceDemos = [
  PieceDemo(
    kind: PieceKind.pawn,
    name: 'Pawn',
    rule: 'Moves forward 1 square, or 2 on its first move. It captures one square diagonally forward.',
    start: {'e2': Piece(_w, PieceKind.pawn), 'd5': Piece(_b, PieceKind.knight)},
    moves: [('e2', 'e4'), ('e4', 'd5'), ('d5', 'd6')],
  ),
  PieceDemo(
    kind: PieceKind.knight,
    name: 'Knight',
    rule: 'Moves in an L-shape: 2 squares one way, then 1 square to the side. It can jump over other pieces.',
    start: {
      'd4': Piece(_w, PieceKind.knight),
      'd5': Piece(_b, PieceKind.pawn),
      'e5': Piece(_b, PieceKind.pawn),
      'd6': Piece(_b, PieceKind.rook),
    },
    moves: [('d4', 'f5'), ('f5', 'd6'), ('d6', 'b5'), ('b5', 'd4')],
  ),
  PieceDemo(
    kind: PieceKind.bishop,
    name: 'Bishop',
    rule: 'Moves any number of squares diagonally. It always stays on squares of one colour.',
    start: {'c1': Piece(_w, PieceKind.bishop), 'c7': Piece(_b, PieceKind.knight)},
    moves: [('c1', 'f4'), ('f4', 'c7'), ('c7', 'a5')],
  ),
  PieceDemo(
    kind: PieceKind.rook,
    name: 'Rook',
    rule: 'Moves any number of squares in a straight line: up, down, left or right.',
    start: {'a1': Piece(_w, PieceKind.rook), 'h5': Piece(_b, PieceKind.bishop)},
    moves: [('a1', 'a5'), ('a5', 'h5'), ('h5', 'h1')],
  ),
  PieceDemo(
    kind: PieceKind.queen,
    name: 'Queen',
    rule: 'The strongest piece: moves any number of squares in any straight line or diagonal.',
    start: {'d1': Piece(_w, PieceKind.queen), 'a8': Piece(_b, PieceKind.rook)},
    moves: [('d1', 'd5'), ('d5', 'a8'), ('a8', 'h1')],
  ),
  PieceDemo(
    kind: PieceKind.king,
    name: 'King',
    rule: 'Moves one square in any direction. It may never move into check, so keep it safe!',
    start: {'e4': Piece(_w, PieceKind.king), 'f6': Piece(_b, PieceKind.pawn)},
    moves: [('e4', 'e5'), ('e5', 'f6'), ('f6', 'f5'), ('f5', 'e4')],
  ),
];

/// Squares the piece on [from] could move to in a demo position: empty
/// squares and enemy pieces, following how that piece moves. (Demos have no
/// kings in check or special moves, so this simple geometry is enough.)
Set<Square> demoTargets(BoardPosition position, Square from) {
  final piece = position[from];
  if (piece == null) return const {};
  final targets = <Square>{};
  final forward = piece.side == Side.white ? 1 : -1;

  bool add(int file, int rank, {bool captureOnly = false, bool quietOnly = false}) {
    if (file < 0 || file > 7 || rank < 0 || rank > 7) return false;
    final square = Square(file, rank);
    final other = position[square];
    if (other == null) {
      if (!captureOnly) targets.add(square);
      return true; // keep sliding
    }
    if (other.side != piece.side && !quietOnly) targets.add(square);
    return false;
  }

  void slide(List<(int, int)> directions) {
    for (final (df, dr) in directions) {
      for (var i = 1; add(from.file + df * i, from.rank + dr * i); i++) {}
    }
  }

  const straight = [(1, 0), (-1, 0), (0, 1), (0, -1)];
  const diagonal = [(1, 1), (1, -1), (-1, 1), (-1, -1)];

  switch (piece.kind) {
    case PieceKind.pawn:
      final homeRank = piece.side == Side.white ? 1 : 6;
      if (add(from.file, from.rank + forward, quietOnly: true) && from.rank == homeRank) {
        add(from.file, from.rank + 2 * forward, quietOnly: true);
      }
      add(from.file - 1, from.rank + forward, captureOnly: true);
      add(from.file + 1, from.rank + forward, captureOnly: true);
    case PieceKind.knight:
      for (final (df, dr) in const [(1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2)]) {
        add(from.file + df, from.rank + dr);
      }
    case PieceKind.bishop:
      slide(diagonal);
    case PieceKind.rook:
      slide(straight);
    case PieceKind.queen:
      slide([...straight, ...diagonal]);
    case PieceKind.king:
      for (final (df, dr) in [...straight, ...diagonal]) {
        add(from.file + df, from.rank + dr);
      }
  }
  return targets;
}
