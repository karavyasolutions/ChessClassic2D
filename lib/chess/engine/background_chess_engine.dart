import 'chess_engine.dart';
import 'runner/engine_runner_io.dart' if (dart.library.js_interop) 'runner/engine_runner_web.dart';

/// [ChessEngine] running the app's own search in the background.
class BackgroundChessEngine implements ChessEngine {
  final EngineRunner _runner = EngineRunner();

  @override
  Future<EngineMove?> bestMove(EngineRequest request) async {
    final result = await _runner.run(request.toMap());
    return result == null ? null : EngineMove.fromMap(result);
  }

  @override
  void cancel() => _runner.cancel();

  @override
  void dispose() => _runner.cancel();
}
