import 'dart:math';
import 'dart:typed_data';

import 'engine_board.dart';
import 'evaluation.dart';

/// Alpha-beta search on [EngineBoard].
///
/// Iterative deepening with a transposition table, quiescence search,
/// null-move pruning, check extensions and killer/history move ordering.
/// Time and node limits stop it cleanly; the best move of the last
/// completed depth is returned.
class Search {
  Search(this.board, {Iterable<(int, int)> history = const []})
      : _history = {for (final (h1, h2) in history) _pairKey(h1, h2)};

  final EngineBoard board;

  /// Positions that occurred earlier in the game (before the search root).
  final Set<int> _history;

  static const infinity = 1000000;
  static const mate = 30000;
  static const _mateBound = mate - 1000;
  static const _maxSearchPly = 96;

  // Transposition table.
  static const _ttBits = 18;
  static const _ttMask = (1 << _ttBits) - 1;
  static const _exact = 0, _lower = 1, _upper = 2;
  final Int32List _ttKey = Int32List(1 << _ttBits);
  final Int32List _ttMove = Int32List(1 << _ttBits);
  final Int32List _ttScore = Int32List(1 << _ttBits);
  final Int8List _ttDepth = Int8List(1 << _ttBits)..fillRange(0, 1 << _ttBits, -1);
  final Int8List _ttFlag = Int8List(1 << _ttBits);

  // Move ordering.
  final Int32List _killer1 = Int32List(_maxSearchPly + 8);
  final Int32List _killer2 = Int32List(_maxSearchPly + 8);
  final Int32List _historyScore = Int32List(16 * 128);
  final List<List<int>> _moveLists = List.generate(_maxSearchPly + 8, (_) => <int>[]);
  final List<Int32List> _moveScores = List.generate(_maxSearchPly + 8, (_) => Int32List(256));

  int nodes = 0;
  int _rootPly = 0;
  int _rootBest = 0;
  bool _stopped = false;
  bool _quiescence = true;
  final Stopwatch _watch = Stopwatch();
  int? _timeLimitMs;
  int? _nodeLimit;

  static int _pairKey(int h1, int h2) => h1 * 31 + h2;

  /// Best move by iterative deepening up to [maxDepth] within the limits.
  SearchResult run({required int maxDepth, int? timeMs, int? maxNodes, bool quiescence = true}) {
    _begin(timeMs, maxNodes, quiescence);
    final rootMoves = board.legalMoves();
    if (rootMoves.isEmpty) return const SearchResult(move: 0, score: 0, depth: 0, nodes: 0);
    var best = rootMoves.first, bestScore = 0, completed = 0;
    if (rootMoves.length == 1) {
      return SearchResult(move: best, score: 0, depth: 0, nodes: 0);
    }
    for (var depth = 1; depth <= maxDepth; depth++) {
      _rootBest = 0;
      final score = _negamax(depth, -infinity, infinity, false);
      if (_stopped) break;
      if (_rootBest != 0) {
        best = _rootBest;
        bestScore = score;
        completed = depth;
      }
      if (score.abs() > _mateBound) break; // A forced mate was found.
      // The next depth takes several times longer: don't start it late.
      if (_timeLimitMs != null && _watch.elapsedMilliseconds * 3 > _timeLimitMs!) break;
    }
    return SearchResult(move: best, score: bestScore, depth: completed, nodes: nodes);
  }

  /// Scores every legal root move by searching each to [depth] (a weak but
  /// complete picture, used by the easier levels to pick imperfect moves).
  List<(int move, int score)> scoreRootMoves({required int depth, bool quiescence = true}) {
    _begin(null, null, quiescence);
    final scored = <(int, int)>[];
    for (final m in board.legalMoves()) {
      board.makeMove(m);
      final s = -_negamax(depth - 1, -infinity, infinity, true);
      board.unmakeMove();
      scored.add((m, s));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return scored;
  }

  void _begin(int? timeMs, int? maxNodes, bool quiescence) {
    nodes = 0;
    _stopped = false;
    _rootPly = board.ply;
    _timeLimitMs = timeMs;
    _nodeLimit = maxNodes;
    _quiescence = quiescence;
    _watch
      ..reset()
      ..start();
  }

  void _checkLimits() {
    if ((_timeLimitMs != null && _watch.elapsedMilliseconds >= _timeLimitMs!) ||
        (_nodeLimit != null && nodes >= _nodeLimit!)) {
      _stopped = true;
    }
  }

  bool _isDraw() =>
      board.halfMove >= 100 ||
      board.isRepetitionInLine() ||
      _history.contains(_pairKey(board.hash1, board.hash2)) ||
      Evaluation.isDrawnMaterial(board);

  int _negamax(int depth, int alpha, int beta, bool allowNull) {
    if ((++nodes & 1023) == 0) _checkLimits();
    if (_stopped) return 0;
    final b = board;
    final ply = b.ply - _rootPly;
    if (ply > 0 && _isDraw()) return 0;
    if (ply >= _maxSearchPly) return Evaluation.evaluate(b);

    final inCheck = b.inCheck();
    if (inCheck) depth++;
    if (depth <= 0) return _quiescence ? _qsearch(alpha, beta) : Evaluation.evaluate(b);

    // Transposition table.
    final idx = b.hash1 & _ttMask;
    var ttMove = 0;
    if (_ttKey[idx] == b.hash2 && _ttDepth[idx] >= 0) {
      ttMove = _ttMove[idx];
      if (ply > 0 && _ttDepth[idx] >= depth) {
        final s = _fromTt(_ttScore[idx], ply);
        final flag = _ttFlag[idx];
        if (flag == _exact || (flag == _lower && s >= beta) || (flag == _upper && s <= alpha)) {
          return s;
        }
      }
    }

    // Null move: if passing still beats beta, a real move will too.
    if (allowNull && !inCheck && depth >= 3 && ply > 0 && beta.abs() < _mateBound && b.hasPieces(b.side)) {
      b.makeNull();
      final s = -_negamax(depth - 3, -beta, -beta + 1, false);
      b.unmakeNull();
      if (_stopped) return 0;
      if (s >= beta) return beta;
    }

    final moves = _moveLists[ply]..clear();
    b.generate(moves);
    final scores = _moveScores[ply];
    _scoreMoves(moves, scores, ttMove, ply);

    final alphaStart = alpha;
    var best = -infinity, bestMove = 0, legal = 0;
    for (var i = 0; i < moves.length; i++) {
      _pickNext(moves, scores, i);
      final m = moves[i];
      if (!b.makeMove(m)) continue;
      legal++;
      final s = -_negamax(depth - 1, -beta, -alpha, true);
      b.unmakeMove();
      if (_stopped) return 0;

      if (s > best) {
        best = s;
        bestMove = m;
        if (ply == 0) _rootBest = m;
      }
      if (s > alpha) {
        alpha = s;
        if (s >= beta) {
          if (EngineBoard.moveFlags(m) & EngineBoard.flagCapture == 0) {
            if (_killer1[ply] != m) {
              _killer2[ply] = _killer1[ply];
              _killer1[ply] = m;
            }
            final h = b.squares[EngineBoard.moveFrom(m)] * 128 + EngineBoard.moveTo(m);
            if (_historyScore[h] < 60000) _historyScore[h] += depth * depth;
          }
          break;
        }
      }
    }

    if (legal == 0) return inCheck ? -mate + ply : 0;

    final flag = best >= beta
        ? _lower
        : best > alphaStart
            ? _exact
            : _upper;
    _ttKey[idx] = b.hash2;
    _ttMove[idx] = bestMove;
    _ttScore[idx] = _toTt(best, ply);
    _ttDepth[idx] = depth > 127 ? 127 : depth;
    _ttFlag[idx] = flag;
    return best;
  }

  int _qsearch(int alpha, int beta) {
    if ((++nodes & 1023) == 0) _checkLimits();
    if (_stopped) return 0;
    final b = board;
    final ply = b.ply - _rootPly;
    final standPat = Evaluation.evaluate(b);
    if (ply >= _maxSearchPly) return standPat;
    if (standPat >= beta) return standPat;
    if (standPat > alpha) alpha = standPat;

    final moves = _moveLists[ply]..clear();
    b.generate(moves, capturesOnly: true);
    final scores = _moveScores[ply];
    _scoreMoves(moves, scores, 0, ply);
    for (var i = 0; i < moves.length; i++) {
      _pickNext(moves, scores, i);
      if (!b.makeMove(moves[i])) continue;
      final s = -_qsearch(-beta, -alpha);
      b.unmakeMove();
      if (_stopped) return 0;
      if (s >= beta) return s;
      if (s > alpha) alpha = s;
    }
    return alpha;
  }

  void _scoreMoves(List<int> moves, Int32List scores, int ttMove, int ply) {
    final sq = board.squares;
    for (var i = 0; i < moves.length; i++) {
      final m = moves[i];
      int score;
      if (m == ttMove) {
        score = 2000000;
      } else if (EngineBoard.moveFlags(m) & EngineBoard.flagCapture != 0) {
        final victim = EngineBoard.moveFlags(m) & EngineBoard.flagEnPassant != 0
            ? EngineBoard.pawn
            : sq[EngineBoard.moveTo(m)] & 7;
        final attacker = sq[EngineBoard.moveFrom(m)] & 7;
        score = 1000000 + victim * 100 - attacker;
      } else if (EngineBoard.movePromo(m) != 0) {
        score = 900000 + EngineBoard.movePromo(m);
      } else if (m == _killer1[ply]) {
        score = 800000;
      } else if (m == _killer2[ply]) {
        score = 790000;
      } else {
        score = _historyScore[sq[EngineBoard.moveFrom(m)] * 128 + EngineBoard.moveTo(m)];
      }
      scores[i] = score;
    }
  }

  /// Selection sort step: bring the best remaining move to [i].
  static void _pickNext(List<int> moves, Int32List scores, int i) {
    var bestIdx = i;
    for (var j = i + 1; j < moves.length; j++) {
      if (scores[j] > scores[bestIdx]) bestIdx = j;
    }
    if (bestIdx != i) {
      final m = moves[i];
      moves[i] = moves[bestIdx];
      moves[bestIdx] = m;
      final s = scores[i];
      scores[i] = scores[bestIdx];
      scores[bestIdx] = s;
    }
  }

  // Mate scores are stored relative to the node, not the root.
  static int _toTt(int s, int ply) => s > _mateBound ? s + ply : (s < -_mateBound ? s - ply : s);
  static int _fromTt(int s, int ply) => s > _mateBound ? s - ply : (s < -_mateBound ? s + ply : s);
}

class SearchResult {
  const SearchResult({required this.move, required this.score, required this.depth, required this.nodes});

  /// Encoded [EngineBoard] move, or 0 if there is no legal move.
  final int move;
  final int score;
  final int depth;
  final int nodes;
}

/// Picks a move for a playing strength. Strong levels play the search's
/// best move; weaker ones choose among the scored root moves with some
/// randomness, so they make human-like mistakes.
SearchResult pickMove(
  EngineBoard board, {
  required int depth,
  required Random random,
  Iterable<(int, int)> history = const [],
  int? timeMs,
  bool quiescence = true,
  int randomMarginCp = 0,
  double blunderChance = 0,
  int blunderMarginCp = 0,
}) {
  final search = Search(board, history: history);
  if (randomMarginCp == 0 && blunderChance == 0) {
    return search.run(maxDepth: depth, timeMs: timeMs, quiescence: quiescence);
  }
  final scored = search.scoreRootMoves(depth: depth, quiescence: quiescence);
  if (scored.isEmpty) return const SearchResult(move: 0, score: 0, depth: 0, nodes: 0);
  final bestScore = scored.first.$2;

  List<(int, int)> within(int margin) => scored.where((e) => e.$2 >= bestScore - margin).toList();

  var pool = within(randomMarginCp);
  if (blunderChance > 0 && random.nextDouble() < blunderChance) {
    final weaker = within(blunderMarginCp).where((e) => e.$2 < bestScore).toList();
    if (weaker.isNotEmpty) pool = weaker;
  }
  final (move, score) = pool[random.nextInt(pool.length)];
  return SearchResult(move: move, score: score, depth: depth, nodes: search.nodes);
}
