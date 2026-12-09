import '../engine_search.dart';

/// Web fallback (Chrome is used for development only; the release target
/// is Android, which uses background isolates).
///
/// Browsers have no Dart isolates here, so the search runs on the page's
/// thread after a short yield. The UI may pause while the computer thinks.
/// Cancelling discards the result.
class EngineRunner {
  int _generation = 0;

  Future<Map<String, Object?>?> run(Map<String, Object?> request) async {
    final generation = ++_generation;
    // Let the board finish drawing the player's move first.
    await Future<void>.delayed(const Duration(milliseconds: 32));
    if (generation != _generation) return null;
    final result = runEngineSearch(request);
    return generation == _generation ? result : null;
  }

  void cancel() => _generation++;
}
