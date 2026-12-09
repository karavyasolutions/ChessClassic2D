import 'dart:async';
import 'dart:isolate';

import '../engine_search.dart';

/// Runs each search in its own background isolate (Android, desktop, tests).
///
/// The UI thread never computes moves, so the board stays responsive.
/// Cancelling kills the isolate at once; nothing stale can arrive later.
class EngineRunner {
  Isolate? _isolate;
  ReceivePort? _port;
  Completer<Map<String, Object?>?>? _completer;

  Future<Map<String, Object?>?> run(Map<String, Object?> request) async {
    cancel();
    final completer = Completer<Map<String, Object?>?>();
    final port = ReceivePort();
    _completer = completer;
    _port = port;

    port.listen((message) {
      if (completer.isCompleted) return;
      if (message is Map && message.containsKey('result')) {
        final result = message['result'] as Map?;
        completer.complete(result?.cast<String, Object?>());
      } else if (message is List) {
        completer.completeError(StateError('Engine error: ${message.first}'));
      } else {
        completer.completeError(StateError('Engine stopped without a result'));
      }
      _release(port);
    });

    try {
      final isolate = await Isolate.spawn(
        _entry,
        (port.sendPort, request),
        onError: port.sendPort,
        onExit: port.sendPort,
        debugName: 'chess-engine',
      );
      if (identical(_completer, completer)) {
        _isolate = isolate;
      } else {
        // Cancelled while starting.
        isolate.kill(priority: Isolate.immediate);
      }
    } catch (e) {
      if (!completer.isCompleted) completer.completeError(e);
      _release(port);
    }
    return completer.future;
  }

  void cancel() {
    final completer = _completer;
    if (completer != null && !completer.isCompleted) completer.complete(null);
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    final port = _port;
    if (port != null) _release(port);
  }

  void _release(ReceivePort port) {
    port.close();
    if (identical(_port, port)) {
      _port = null;
      _isolate = null;
      _completer = null;
    }
  }

  static void _entry((SendPort, Map<String, Object?>) args) {
    final (reply, request) = args;
    reply.send({'result': runEngineSearch(request)});
  }
}
