import 'dart:typed_data';

import 'engine_board.dart';

/// Static evaluation in centipawns from the side to move's point of view.
///
/// Material plus piece-square tables, blended between middlegame and
/// endgame by the amount of material left. The tables are original values
/// written for this app, following common chess principles (centralise
/// knights, advance pawns, keep the king safe early and active late).
abstract final class Evaluation {
  static const pawnValue = 100;
  static const values = [0, 100, 320, 330, 500, 900, 0];
  static const _pawnEndgame = 115;
  static const _bishopPair = 30;

  // Game phase weights (24 = all pieces on the board).
  static const _phaseWeight = [0, 0, 1, 1, 2, 4, 0];

  /// Tables are written as seen from White, rank 8 first.
  static const _pawnMg = [
    0, 0, 0, 0, 0, 0, 0, 0, //
    60, 60, 60, 60, 60, 60, 60, 60,
    15, 15, 25, 35, 35, 25, 15, 15,
    5, 5, 12, 28, 28, 12, 5, 5,
    0, 0, 8, 22, 22, 8, 0, 0,
    4, -2, 0, 8, 8, 0, -2, 4,
    6, 8, 8, -15, -15, 8, 8, 6,
    0, 0, 0, 0, 0, 0, 0, 0,
  ];
  static const _pawnEg = [
    0, 0, 0, 0, 0, 0, 0, 0, //
    90, 90, 90, 90, 90, 90, 90, 90,
    55, 55, 55, 55, 55, 55, 55, 55,
    30, 30, 30, 30, 30, 30, 30, 30,
    15, 15, 15, 15, 15, 15, 15, 15,
    5, 5, 5, 5, 5, 5, 5, 5,
    0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0,
  ];
  static const _knight = [
    -45, -35, -28, -25, -25, -28, -35, -45, //
    -35, -15, 0, 4, 4, 0, -15, -35,
    -28, 4, 12, 16, 16, 12, 4, -28,
    -25, 6, 16, 22, 22, 16, 6, -25,
    -25, 2, 16, 22, 22, 16, 2, -25,
    -28, 4, 10, 14, 14, 10, 4, -28,
    -35, -15, 0, 6, 6, 0, -15, -35,
    -45, -30, -28, -25, -25, -28, -30, -45,
  ];
  static const _bishop = [
    -18, -10, -10, -10, -10, -10, -10, -18, //
    -10, 0, 0, 0, 0, 0, 0, -10,
    -10, 0, 6, 10, 10, 6, 0, -10,
    -10, 6, 6, 10, 10, 6, 6, -10,
    -10, 0, 12, 10, 10, 12, 0, -10,
    -10, 10, 10, 10, 10, 10, 10, -10,
    -10, 6, 0, 0, 0, 0, 6, -10,
    -18, -10, -12, -10, -10, -12, -10, -18,
  ];
  static const _rook = [
    0, 0, 0, 0, 0, 0, 0, 0, //
    8, 12, 12, 12, 12, 12, 12, 8,
    -4, 0, 0, 0, 0, 0, 0, -4,
    -4, 0, 0, 0, 0, 0, 0, -4,
    -4, 0, 0, 0, 0, 0, 0, -4,
    -4, 0, 0, 0, 0, 0, 0, -4,
    -4, 0, 0, 0, 0, 0, 0, -4,
    0, 0, 2, 6, 6, 4, 0, 0,
  ];
  static const _queen = [
    -18, -10, -8, -4, -4, -8, -10, -18, //
    -10, 0, 0, 0, 0, 0, 0, -10,
    -8, 0, 4, 4, 4, 4, 0, -8,
    -4, 0, 4, 5, 5, 4, 0, -4,
    -2, 0, 4, 5, 5, 4, 0, -4,
    -8, 4, 4, 4, 4, 4, 0, -8,
    -10, 0, 4, 0, 0, 0, 0, -10,
    -18, -10, -8, -4, -4, -8, -10, -18,
  ];
  static const _kingMg = [
    -30, -40, -40, -50, -50, -40, -40, -30, //
    -30, -40, -40, -50, -50, -40, -40, -30,
    -30, -40, -40, -50, -50, -40, -40, -30,
    -30, -40, -40, -50, -50, -40, -40, -30,
    -20, -30, -30, -40, -40, -30, -30, -20,
    -10, -20, -20, -25, -25, -20, -20, -10,
    15, 15, -5, -8, -8, -5, 15, 15,
    20, 32, 8, -5, 0, 8, 35, 22,
  ];
  static const _kingEg = [
    -45, -30, -20, -15, -15, -20, -30, -45, //
    -30, -15, 0, 5, 5, 0, -15, -30,
    -20, 0, 18, 25, 25, 18, 0, -20,
    -15, 5, 25, 32, 32, 25, 5, -15,
    -15, 5, 25, 32, 32, 25, 5, -15,
    -20, 0, 18, 25, 25, 18, 0, -20,
    -30, -15, 0, 5, 5, 0, -15, -30,
    -45, -30, -20, -15, -15, -20, -30, -45,
  ];

  /// [kind] → (middlegame, endgame) tables.
  static final List<(List<int>, List<int>)> _tables = [
    (const [], const []),
    (_pawnMg, _pawnEg),
    (_knight, _knight),
    (_bishop, _bishop),
    (_rook, _rook),
    (_queen, _queen),
    (_kingMg, _kingEg),
  ];

  static final Int32List _mg = Int32List(2);
  static final Int32List _eg = Int32List(2);

  static int evaluate(EngineBoard b) {
    _mg[0] = _mg[1] = _eg[0] = _eg[1] = 0;
    var phase = 0;
    var bishops0 = 0, bishops1 = 0;
    final sq = b.squares;
    for (var s = 0; s < 128; s++) {
      if (s & 0x88 != 0) {
        s += 7;
        continue;
      }
      final p = sq[s];
      if (p == 0) continue;
      final kind = p & 7;
      final side = p >> 3;
      final file = s & 7, rank = s >> 4;
      // White reads the table upside down (table row 0 = rank 8).
      final idx = side == 0 ? (7 - rank) * 8 + file : rank * 8 + file;
      final (mgTable, egTable) = _tables[kind];
      final material = values[kind];
      _mg[side] += material + mgTable[idx];
      _eg[side] += (kind == EngineBoard.pawn ? _pawnEndgame : material) + egTable[idx];
      phase += _phaseWeight[kind];
      if (kind == EngineBoard.bishop) side == 0 ? bishops0++ : bishops1++;
    }
    if (bishops0 >= 2) {
      _mg[0] += _bishopPair;
      _eg[0] += _bishopPair;
    }
    if (bishops1 >= 2) {
      _mg[1] += _bishopPair;
      _eg[1] += _bishopPair;
    }
    if (phase > 24) phase = 24;
    final mg = _mg[0] - _mg[1];
    final eg = _eg[0] - _eg[1];
    final score = (mg * phase + eg * (24 - phase)) ~/ 24;
    return b.side == 0 ? score : -score;
  }

  /// Neither side can win: bare kings or a single minor piece left.
  static bool isDrawnMaterial(EngineBoard b) {
    var minors = 0;
    for (var s = 0; s < 128; s++) {
      if (s & 0x88 != 0) {
        s += 7;
        continue;
      }
      final kind = b.squares[s] & 7;
      if (kind == 0 || kind == EngineBoard.king) continue;
      if (kind == EngineBoard.knight || kind == EngineBoard.bishop) {
        if (++minors > 1) return false;
      } else {
        return false;
      }
    }
    return true;
  }
}
