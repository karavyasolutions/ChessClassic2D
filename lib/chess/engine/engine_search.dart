import 'dart:math';

import 'chess_engine.dart';
import 'core/engine_board.dart';
import 'core/search.dart';

/// Runs one search synchronously. Takes and returns plain maps so it can be
/// sent to and from a background isolate.
///
/// Returns `null` when the position has no legal move.
Map<String, Object?>? runEngineSearch(Map<String, Object?> requestMap) {
  final request = EngineRequest.fromMap(requestMap);
  final board = EngineBoard.fromFen(request.fen);
  final history = [
    for (final fen in request.history) EngineBoard.fromFen(fen).hashPair,
  ];
  final strength = request.strength;
  final limits = [strength.timeMs, request.timeBudgetMs].whereType<int>();
  final timeMs = limits.isEmpty ? null : limits.reduce(min);

  final result = pickMove(
    board,
    depth: strength.depth,
    timeMs: timeMs,
    random: Random(request.seed),
    history: history,
    quiescence: strength.quiescence,
    randomMarginCp: strength.randomMarginCp,
    blunderChance: strength.blunderChance,
    blunderMarginCp: strength.blunderMarginCp,
  );
  if (result.move == 0) return null;
  return EngineMove(
    uci: EngineBoard.toUci(result.move),
    scoreCp: result.score,
    depth: result.depth,
    nodes: result.nodes,
  ).toMap();
}

extension on EngineBoard {
  (int, int) get hashPair => (hash1, hash2);
}
