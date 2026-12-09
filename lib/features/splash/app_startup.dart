import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AssetImage, ImageConfiguration, ImageStreamListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/sound_service.dart';
import '../../core/theme/board_theme.dart';

import '../../shared/widgets/board/piece_view.dart';
import '../settings/providers/settings_providers.dart';

/// Where the app goes after the splash screen.
enum StartupDestination { home, tutorial }

/// Stage 1: piece graphics loaded. The splash illustration waits for this so
/// its pieces animate in instead of popping in late. The selected theme's set
/// comes first; the other sets follow so switching themes doesn't pop.
final piecesReadyProvider = FutureProvider<void>((ref) async {
  final theme = ref.read(settingsProvider).boardTheme;
  await precachePieces(set: theme.pieceSet);
  final others = {for (final t in BoardTheme.all) t.pieceSet}..remove(theme.pieceSet);
  unawaited(
    Future.wait(others.map((set) => precachePieces(set: set))).catchError((Object e) {
      debugPrint('Piece preload skipped: $e');
      return <void>[];
    }),
  );
});

/// Loads the selected board's images (texture, frame) into the image cache,
/// so the first game shows the textured board at once.
Future<void> precacheBoardImages(BoardTheme theme) => Future.wait(theme.images.map(_loadImage));

Future<void> _loadImage(String asset) {
  final done = Completer<void>();
  final stream = AssetImage(asset).resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (_, _) {
      if (!done.isCompleted) done.complete();
      stream.removeListener(listener);
    },
    onError: (Object e, _) {
      if (!done.isCompleted) done.complete();
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);
  return done.future;
}

/// Stage 2: everything needed before leaving the splash screen.
///
/// Settings are already read from storage loaded in `main()`. Sounds are
/// preloaded alongside the splash animation; if that is slow or fails, the
/// app starts anyway (sounds then load on first use).
final appStartupProvider = FutureProvider<StartupDestination>((ref) async {
  await ref.watch(piecesReadyProvider.future);

  // Let the illustration play before moving on; load sounds meanwhile.
  await Future.wait([
    Future<void>.delayed(const Duration(milliseconds: 1300)),
    precacheBoardImages(ref.read(settingsProvider).boardTheme)
        .timeout(const Duration(seconds: 3))
        .catchError((Object e) => debugPrint('Board preload skipped: $e')),
    ref
        .read(soundPlayerProvider)
        .preload()
        .timeout(const Duration(seconds: 3))
        .catchError((Object e) => debugPrint('Sound preload skipped: $e')),
  ]);

  return ref.read(settingsProvider).hasSeenTutorial ? StartupDestination.home : StartupDestination.tutorial;
});
