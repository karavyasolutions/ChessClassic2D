import 'dart:typed_data';

/// The engine's own fast board (0x88 layout, make/unmake).
///
/// The rules library is built for many chess variants and is too slow for
/// a deep search, so the engine searches on this compact board instead.
/// It is checked move-for-move against the rules library and against
/// published perft counts (see `test/unit/engine/`). The game itself never
/// trusts it: every move the engine picks is re-validated by `ChessRules`.
///
/// Squares are 0x88 indices: `rank * 16 + file` (a1 = 0, h8 = 119).
/// Pieces: 0 = empty, 1..6 = P N B R Q K for White, +8 for Black.
/// All arithmetic stays within 31-bit integers so the engine gives the same
/// results on Android and on the web (Chrome development builds).
class EngineBoard {
  EngineBoard() {
    _clear();
  }

  factory EngineBoard.fromFen(String fen) => EngineBoard()..loadFen(fen);

  // Piece kinds.
  static const pawn = 1, knight = 2, bishop = 3, rook = 4, queen = 5, king = 6;
  static const blackBit = 8;

  // Castling-right bits.
  static const wk = 1, wq = 2, bk = 4, bq = 8;

  // Move flags (bits 17+ of a move).
  static const flagCapture = 1, flagEnPassant = 2, flagCastle = 4, flagDouble = 8;

  static const maxPly = 1024;

  static int kindOf(int piece) => piece & 7;
  static int sideOf(int piece) => piece >> 3; // 0 white, 1 black
  static bool onBoard(int sq) => sq & 0x88 == 0;

  static int moveFrom(int m) => m & 0x7F;
  static int moveTo(int m) => (m >> 7) & 0x7F;
  static int movePromo(int m) => (m >> 14) & 7;
  static int moveFlags(int m) => m >> 17;
  static int encode(int from, int to, {int promo = 0, int flags = 0}) =>
      from | (to << 7) | (promo << 14) | (flags << 17);

  static const knightDeltas = [33, 31, 18, 14, -33, -31, -18, -14];
  static const bishopDeltas = [15, 17, -15, -17];
  static const rookDeltas = [1, -1, 16, -16];
  static const kingDeltas = [1, -1, 16, -16, 15, 17, -15, -17];

  final Int8List squares = Int8List(128);

  /// Side to move: 0 white, 1 black.
  int side = 0;
  int castling = 0;

  /// En-passant target square, or -1.
  int ep = -1;
  int halfMove = 0;
  int fullMove = 1;
  final Int32List kingSq = Int32List(2);

  /// Two independent 31-bit Zobrist hashes (index + verification).
  int hash1 = 0;
  int hash2 = 0;

  // Undo stack.
  int ply = 0;
  final Int32List _uMove = Int32List(maxPly);
  final Int8List _uCaptured = Int8List(maxPly);
  final Int8List _uCastling = Int8List(maxPly);
  final Int16List _uEp = Int16List(maxPly);
  final Int16List _uHalf = Int16List(maxPly);
  final Int32List _uHash1 = Int32List(maxPly);
  final Int32List _uHash2 = Int32List(maxPly);

  /// Hashes of positions reached in this search line (index = ply).
  final Int32List lineHash1 = Int32List(maxPly);
  final Int32List lineHash2 = Int32List(maxPly);

  void _clear() {
    squares.fillRange(0, 128, 0);
    side = 0;
    castling = 0;
    ep = -1;
    halfMove = 0;
    fullMove = 1;
    ply = 0;
  }

  // ---------------------------------------------------------------- FEN

  void loadFen(String fen) {
    _clear();
    final f = fen.trim().split(RegExp(r'\s+'));
    var rank = 7, file = 0;
    for (final c in f[0].split('')) {
      if (c == '/') {
        rank--;
        file = 0;
      } else if (int.tryParse(c) case final n?) {
        file += n;
      } else {
        final kind = 'pnbrqk'.indexOf(c.toLowerCase()) + 1;
        if (kind == 0) throw FormatException('Bad FEN piece $c');
        final piece = kind | (c == c.toUpperCase() ? 0 : blackBit);
        final sq = rank * 16 + file;
        squares[sq] = piece;
        if (kind == king) kingSq[sideOf(piece)] = sq;
        file++;
      }
    }
    side = f.length > 1 && f[1] == 'b' ? 1 : 0;
    final c = f.length > 2 ? f[2] : '-';
    castling = (c.contains('K') ? wk : 0) |
        (c.contains('Q') ? wq : 0) |
        (c.contains('k') ? bk : 0) |
        (c.contains('q') ? bq : 0);
    ep = f.length > 3 && f[3] != '-' ? parseSquare(f[3]) : -1;
    halfMove = f.length > 4 ? int.tryParse(f[4]) ?? 0 : 0;
    fullMove = f.length > 5 ? int.tryParse(f[5]) ?? 1 : 1;
    _computeHash();
    lineHash1[0] = hash1;
    lineHash2[0] = hash2;
  }

  static int parseSquare(String name) =>
      (name.codeUnitAt(1) - 49) * 16 + (name.codeUnitAt(0) - 97);

  static String squareName(int sq) =>
      String.fromCharCode(97 + (sq & 7)) + String.fromCharCode(49 + (sq >> 4));

  static String toUci(int m) {
    final promo = movePromo(m);
    return '${squareName(moveFrom(m))}${squareName(moveTo(m))}${promo == 0 ? '' : ' pnbrqk'[promo]}';
  }

  // ------------------------------------------------------------- Zobrist

  static final Int32List _zPiece1 = Int32List(16 * 128);
  static final Int32List _zPiece2 = Int32List(16 * 128);
  static final Int32List _zCastle1 = Int32List(16);
  static final Int32List _zCastle2 = Int32List(16);
  static final Int32List _zEp1 = Int32List(8);
  static final Int32List _zEp2 = Int32List(8);
  static int _zSide1 = 0, _zSide2 = 0;
  static bool _zReady = false;

  static void _initZobrist() {
    if (_zReady) return;
    var s = 0x2545F491; // fixed seed: identical keys on every platform
    int next() {
      s ^= (s << 13) & 0x7FFFFFFF;
      s ^= s >> 17;
      s ^= (s << 5) & 0x7FFFFFFF;
      return s & 0x7FFFFFFF;
    }

    for (var i = 0; i < 16 * 128; i++) {
      _zPiece1[i] = next();
      _zPiece2[i] = next();
    }
    for (var i = 0; i < 16; i++) {
      _zCastle1[i] = next();
      _zCastle2[i] = next();
    }
    for (var i = 0; i < 8; i++) {
      _zEp1[i] = next();
      _zEp2[i] = next();
    }
    _zSide1 = next();
    _zSide2 = next();
    _zReady = true;
  }

  void _computeHash() {
    _initZobrist();
    var h1 = 0, h2 = 0;
    for (var sq = 0; sq < 128; sq++) {
      if (!onBoard(sq) || squares[sq] == 0) continue;
      h1 ^= _zPiece1[squares[sq] * 128 + sq];
      h2 ^= _zPiece2[squares[sq] * 128 + sq];
    }
    h1 ^= _zCastle1[castling];
    h2 ^= _zCastle2[castling];
    if (ep >= 0) {
      h1 ^= _zEp1[ep & 7];
      h2 ^= _zEp2[ep & 7];
    }
    if (side == 1) {
      h1 ^= _zSide1;
      h2 ^= _zSide2;
    }
    hash1 = h1;
    hash2 = h2;
  }

  // ------------------------------------------------------------- attacks

  /// Is [sq] attacked by [bySide]?
  bool isAttacked(int sq, int bySide) {
    final color = bySide == 0 ? 0 : blackBit;
    // Pawns.
    if (bySide == 0) {
      if (onBoard(sq - 15) && squares[sq - 15] == (pawn | color)) return true;
      if (onBoard(sq - 17) && squares[sq - 17] == (pawn | color)) return true;
    } else {
      if (onBoard(sq + 15) && squares[sq + 15] == (pawn | color)) return true;
      if (onBoard(sq + 17) && squares[sq + 17] == (pawn | color)) return true;
    }
    for (final d in knightDeltas) {
      final t = sq + d;
      if (onBoard(t) && squares[t] == (knight | color)) return true;
    }
    for (final d in kingDeltas) {
      final t = sq + d;
      if (onBoard(t) && squares[t] == (king | color)) return true;
    }
    for (final d in bishopDeltas) {
      var t = sq + d;
      while (onBoard(t)) {
        final p = squares[t];
        if (p != 0) {
          if (p == (bishop | color) || p == (queen | color)) return true;
          break;
        }
        t += d;
      }
    }
    for (final d in rookDeltas) {
      var t = sq + d;
      while (onBoard(t)) {
        final p = squares[t];
        if (p != 0) {
          if (p == (rook | color) || p == (queen | color)) return true;
          break;
        }
        t += d;
      }
    }
    return false;
  }

  bool inCheck([int? forSide]) {
    final s = forSide ?? side;
    return isAttacked(kingSq[s], s ^ 1);
  }

  // ---------------------------------------------------------- generation

  /// Adds pseudo-legal moves to [out] (king safety is checked by [makeMove]).
  /// With [capturesOnly], only captures (including capturing promotions).
  void generate(List<int> out, {bool capturesOnly = false}) {
    final us = side, them = side ^ 1;
    final color = us == 0 ? 0 : blackBit;
    final forward = us == 0 ? 16 : -16;
    final startRank = us == 0 ? 1 : 6;
    final promoRank = us == 0 ? 7 : 0;

    for (var from = 0; from < 128; from++) {
      if (!onBoard(from)) {
        from += 7;
        continue;
      }
      final piece = squares[from];
      if (piece == 0 || sideOf(piece) != us) continue;
      final kind = kindOf(piece);

      if (kind == pawn) {
        final one = from + forward;
        if (onBoard(one) && squares[one] == 0) {
          if (one >> 4 == promoRank) {
            // Quiet promotions are left out of capture-only searches: seen
            // there, "promote later" looks as good as "promote now" and the
            // engine could keep postponing.
            if (!capturesOnly) _addPromotions(out, from, one, 0);
          } else if (!capturesOnly) {
            out.add(encode(from, one));
            final two = one + forward;
            if (from >> 4 == startRank && squares[two] == 0) {
              out.add(encode(from, two, flags: flagDouble));
            }
          }
        }
        for (final d in const [-1, 1]) {
          final to = from + forward + d;
          if (!onBoard(to)) continue;
          final target = squares[to];
          if (target != 0 && sideOf(target) == them) {
            if (to >> 4 == promoRank) {
              _addPromotions(out, from, to, flagCapture);
            } else {
              out.add(encode(from, to, flags: flagCapture));
            }
          } else if (to == ep) {
            out.add(encode(from, to, flags: flagCapture | flagEnPassant));
          }
        }
        continue;
      }

      final List<int> deltas;
      final bool slides;
      switch (kind) {
        case knight:
          deltas = knightDeltas;
          slides = false;
        case bishop:
          deltas = bishopDeltas;
          slides = true;
        case rook:
          deltas = rookDeltas;
          slides = true;
        case queen:
          deltas = kingDeltas;
          slides = true;
        default:
          deltas = kingDeltas;
          slides = false;
      }
      for (final d in deltas) {
        var to = from + d;
        while (onBoard(to)) {
          final target = squares[to];
          if (target == 0) {
            if (!capturesOnly) out.add(encode(from, to));
          } else {
            if (sideOf(target) == them) out.add(encode(from, to, flags: flagCapture));
            break;
          }
          if (!slides) break;
          to += d;
        }
      }

      if (kind == king && !capturesOnly) _addCastling(out, from, color);
    }
  }

  void _addPromotions(List<int> out, int from, int to, int flags) {
    for (final promo in const [queen, knight, rook, bishop]) {
      out.add(encode(from, to, promo: promo, flags: flags));
    }
  }

  void _addCastling(List<int> out, int from, int color) {
    if (side == 0) {
      if (from != 4) return;
      if (castling & wk != 0 &&
          squares[5] == 0 &&
          squares[6] == 0 &&
          squares[7] == (rook | color) &&
          !isAttacked(4, 1) &&
          !isAttacked(5, 1) &&
          !isAttacked(6, 1)) {
        out.add(encode(4, 6, flags: flagCastle));
      }
      if (castling & wq != 0 &&
          squares[3] == 0 &&
          squares[2] == 0 &&
          squares[1] == 0 &&
          squares[0] == (rook | color) &&
          !isAttacked(4, 1) &&
          !isAttacked(3, 1) &&
          !isAttacked(2, 1)) {
        out.add(encode(4, 2, flags: flagCastle));
      }
    } else {
      if (from != 116) return;
      if (castling & bk != 0 &&
          squares[117] == 0 &&
          squares[118] == 0 &&
          squares[119] == (rook | color) &&
          !isAttacked(116, 0) &&
          !isAttacked(117, 0) &&
          !isAttacked(118, 0)) {
        out.add(encode(116, 118, flags: flagCastle));
      }
      if (castling & bq != 0 &&
          squares[115] == 0 &&
          squares[114] == 0 &&
          squares[113] == 0 &&
          squares[112] == (rook | color) &&
          !isAttacked(116, 0) &&
          !isAttacked(115, 0) &&
          !isAttacked(114, 0)) {
        out.add(encode(116, 114, flags: flagCastle));
      }
    }
  }

  /// Legal moves only (slower; used at the root and in tests).
  List<int> legalMoves() {
    final pseudo = <int>[];
    generate(pseudo);
    final legal = <int>[];
    for (final m in pseudo) {
      if (makeMove(m)) {
        legal.add(m);
        unmakeMove();
      }
    }
    return legal;
  }

  // ---------------------------------------------------------- make/unmake

  static final Int8List _castleMask = () {
    final mask = Int8List(128)..fillRange(0, 128, 15);
    mask[4] = 15 & ~(wk | wq);
    mask[7] = 15 & ~wk;
    mask[0] = 15 & ~wq;
    mask[116] = 15 & ~(bk | bq);
    mask[119] = 15 & ~bk;
    mask[112] = 15 & ~bq;
    return mask;
  }();

  void _place(int sq, int piece) {
    squares[sq] = piece;
    hash1 ^= _zPiece1[piece * 128 + sq];
    hash2 ^= _zPiece2[piece * 128 + sq];
  }

  void _remove(int sq) {
    final piece = squares[sq];
    hash1 ^= _zPiece1[piece * 128 + sq];
    hash2 ^= _zPiece2[piece * 128 + sq];
    squares[sq] = 0;
  }

  /// Plays [m]. Returns false (and undoes it) if it leaves the mover's king
  /// in check.
  bool makeMove(int m) {
    final from = moveFrom(m), to = moveTo(m), flags = moveFlags(m), promo = movePromo(m);
    final piece = squares[from];
    final us = side;

    _uMove[ply] = m;
    _uCastling[ply] = castling;
    _uEp[ply] = ep;
    _uHalf[ply] = halfMove;
    _uHash1[ply] = hash1;
    _uHash2[ply] = hash2;

    var captured = 0;
    if (flags & flagEnPassant != 0) {
      final capSq = us == 0 ? to - 16 : to + 16;
      captured = squares[capSq];
      _remove(capSq);
    } else if (squares[to] != 0) {
      captured = squares[to];
      _remove(to);
    }
    _uCaptured[ply] = captured;

    _remove(from);
    _place(to, promo != 0 ? (promo | (us == 0 ? 0 : blackBit)) : piece);

    if (flags & flagCastle != 0) {
      final (rFrom, rTo) = switch (to) {
        6 => (7, 5),
        2 => (0, 3),
        118 => (119, 117),
        _ => (112, 115),
      };
      final rookPiece = squares[rFrom];
      _remove(rFrom);
      _place(rTo, rookPiece);
    }

    if (kindOf(piece) == king) kingSq[us] = to;

    hash1 ^= _zCastle1[castling];
    hash2 ^= _zCastle2[castling];
    castling &= _castleMask[from] & _castleMask[to];
    hash1 ^= _zCastle1[castling];
    hash2 ^= _zCastle2[castling];

    if (ep >= 0) {
      hash1 ^= _zEp1[ep & 7];
      hash2 ^= _zEp2[ep & 7];
    }
    ep = flags & flagDouble != 0 ? (from + to) >> 1 : -1;
    if (ep >= 0) {
      hash1 ^= _zEp1[ep & 7];
      hash2 ^= _zEp2[ep & 7];
    }

    halfMove = (kindOf(piece) == pawn || captured != 0) ? 0 : halfMove + 1;
    if (us == 1) fullMove++;
    side ^= 1;
    hash1 ^= _zSide1;
    hash2 ^= _zSide2;
    ply++;
    lineHash1[ply] = hash1;
    lineHash2[ply] = hash2;

    if (isAttacked(kingSq[us], side)) {
      unmakeMove();
      return false;
    }
    return true;
  }

  void unmakeMove() {
    ply--;
    final m = _uMove[ply];
    final from = moveFrom(m), to = moveTo(m), flags = moveFlags(m), promo = movePromo(m);
    side ^= 1;
    final us = side;
    if (us == 1) fullMove--;

    final moved = squares[to];
    final original = promo != 0 ? (pawn | (us == 0 ? 0 : blackBit)) : moved;
    squares[to] = 0;
    squares[from] = original;
    if (kindOf(original) == king) kingSq[us] = from;

    final captured = _uCaptured[ply];
    if (flags & flagEnPassant != 0) {
      squares[us == 0 ? to - 16 : to + 16] = captured;
    } else if (captured != 0) {
      squares[to] = captured;
    }

    if (flags & flagCastle != 0) {
      final (rFrom, rTo) = switch (to) {
        6 => (7, 5),
        2 => (0, 3),
        118 => (119, 117),
        _ => (112, 115),
      };
      squares[rFrom] = squares[rTo];
      squares[rTo] = 0;
    }

    castling = _uCastling[ply];
    ep = _uEp[ply];
    halfMove = _uHalf[ply];
    hash1 = _uHash1[ply];
    hash2 = _uHash2[ply];
  }

  /// Passes the turn (null-move pruning). Must be undone with [unmakeNull].
  void makeNull() {
    _uMove[ply] = 0;
    _uEp[ply] = ep;
    _uHalf[ply] = halfMove;
    _uHash1[ply] = hash1;
    _uHash2[ply] = hash2;
    if (ep >= 0) {
      hash1 ^= _zEp1[ep & 7];
      hash2 ^= _zEp2[ep & 7];
    }
    ep = -1;
    side ^= 1;
    hash1 ^= _zSide1;
    hash2 ^= _zSide2;
    halfMove++;
    ply++;
    lineHash1[ply] = hash1;
    lineHash2[ply] = hash2;
  }

  void unmakeNull() {
    ply--;
    side ^= 1;
    ep = _uEp[ply];
    halfMove = _uHalf[ply];
    hash1 = _uHash1[ply];
    hash2 = _uHash2[ply];
  }

  /// Same position seen earlier in this line, within the reversible stretch.
  bool isRepetitionInLine() {
    final limit = ply - halfMove < 0 ? 0 : ply - halfMove;
    for (var i = ply - 2; i >= limit; i -= 2) {
      if (lineHash1[i] == hash1 && lineHash2[i] == hash2) return true;
    }
    return false;
  }

  /// Non-pawn material of [forSide] exists (null-move safety).
  bool hasPieces(int forSide) {
    for (var sq = 0; sq < 128; sq++) {
      if (!onBoard(sq)) {
        sq += 7;
        continue;
      }
      final p = squares[sq];
      if (p != 0 && sideOf(p) == forSide) {
        final k = kindOf(p);
        if (k != pawn && k != king) return true;
      }
    }
    return false;
  }
}
