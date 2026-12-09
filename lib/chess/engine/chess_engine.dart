/// The computer opponent, independent of how it is implemented.
///
/// The app talks only to [ChessEngine]. `BackgroundChessEngine` runs the
/// app's own search off the UI thread; another engine (for example a
/// licensed native one) could be dropped in behind this interface without
/// touching the game code.
abstract interface class ChessEngine {
  /// Finds a move for the side to move in [request.fen].
  ///
  /// Completes with `null` if the search is cancelled or there is no legal
  /// move. The caller must still validate the returned move.
  Future<EngineMove?> bestMove(EngineRequest request);

  /// Stops the current search, if any. Its future completes with `null`.
  void cancel();

  void dispose();
}

/// How strongly the engine plays.
class EngineStrength {
  const EngineStrength({
    required this.depth,
    this.timeMs,
    this.quiescence = true,
    this.randomMarginCp = 0,
    this.blunderChance = 0,
    this.blunderMarginCp = 0,
  });

  factory EngineStrength.fromMap(Map<String, Object?> m) => EngineStrength(
        depth: m['depth']! as int,
        timeMs: m['timeMs'] as int?,
        quiescence: m['quiescence']! as bool,
        randomMarginCp: m['randomMarginCp']! as int,
        blunderChance: (m['blunderChance']! as num).toDouble(),
        blunderMarginCp: m['blunderMarginCp']! as int,
      );

  /// Search depth in half-moves (the maximum when [timeMs] is set).
  final int depth;

  /// Thinking-time budget; `null` = fixed depth only.
  final int? timeMs;

  /// Keep searching captures past [depth] so it doesn't miss recaptures.
  final bool quiescence;

  /// Picks randomly among moves within this many centipawns of the best.
  final int randomMarginCp;

  /// Chance of deliberately choosing a weaker move…
  final double blunderChance;

  /// …at most this many centipawns worse than the best.
  final int blunderMarginCp;

  /// Often makes weaker moves (PDF: "Often makes mistakes").
  static const beginner = EngineStrength(
    depth: 1,
    randomMarginCp: 60,
    blunderChance: 0.35,
    blunderMarginCp: 350,
  );

  /// Looks about 1–2 moves ahead, with a little variety.
  static const easy = EngineStrength(
    depth: 2,
    randomMarginCp: 25,
    blunderChance: 0.08,
    blunderMarginCp: 150,
  );

  /// Looks about 3–4 moves ahead (4 half-moves plus captures).
  static const medium = EngineStrength(depth: 4, timeMs: 2500);

  /// Searches as deep as its time budget allows.
  static const hard = EngineStrength(depth: 64, timeMs: 2000);

  Map<String, Object?> toMap() => {
        'depth': depth,
        'timeMs': timeMs,
        'quiescence': quiescence,
        'randomMarginCp': randomMarginCp,
        'blunderChance': blunderChance,
        'blunderMarginCp': blunderMarginCp,
      };
}

class EngineRequest {
  const EngineRequest({
    required this.fen,
    required this.strength,
    this.history = const [],
    this.timeBudgetMs,
    this.seed = 0,
  });

  factory EngineRequest.fromMap(Map<String, Object?> m) => EngineRequest(
        fen: m['fen']! as String,
        strength: EngineStrength.fromMap((m['strength']! as Map).cast()),
        history: (m['history']! as List).cast<String>(),
        timeBudgetMs: m['timeBudgetMs'] as int?,
        seed: m['seed']! as int,
      );

  /// Position to search.
  final String fen;
  final EngineStrength strength;

  /// FENs of earlier positions in the game, so the engine knows which moves
  /// would repeat a position.
  final List<String> history;

  /// Extra cap from the game clock; the engine uses the smaller of this and
  /// [EngineStrength.timeMs].
  final int? timeBudgetMs;

  /// Makes the weaker levels' random choices reproducible in tests.
  final int seed;

  Map<String, Object?> toMap() => {
        'fen': fen,
        'strength': strength.toMap(),
        'history': history,
        'timeBudgetMs': timeBudgetMs,
        'seed': seed,
      };
}

class EngineMove {
  const EngineMove({required this.uci, required this.scoreCp, required this.depth, required this.nodes});

  factory EngineMove.fromMap(Map<String, Object?> m) => EngineMove(
        uci: m['uci']! as String,
        scoreCp: m['score']! as int,
        depth: m['depth']! as int,
        nodes: m['nodes']! as int,
      );

  /// Move in UCI notation (`e2e4`, `e7e8q`).
  final String uci;

  /// Evaluation for the side that moves, in centipawns.
  final int scoreCp;
  final int depth;
  final int nodes;

  Map<String, Object?> toMap() => {'uci': uci, 'score': scoreCp, 'depth': depth, 'nodes': nodes};
}
