import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/sound_service.dart';

import '../../shared/widgets/board/piece_view.dart';
import '../settings/providers/settings_providers.dart';

/// Where the app goes after the splash screen.
enum StartupDestination { home, tutorial }

/// Stage 1: piece graphics loaded. The splash illustration waits for this so
/// its pieces animate in instead of popping in late.
final piecesReadyProvider = FutureProvider<void>((ref) {
  return precachePieces(set: ref.read(settingsProvider).boardTheme.pieceSet);
});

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
    ref
        .read(soundPlayerProvider)
        .preload()
        .timeout(const Duration(seconds: 3))
        .catchError((Object e) => debugPrint('Sound preload skipped: $e')),
  ]);

  return ref.read(settingsProvider).hasSeenTutorial
      ? StartupDestination.home
      : StartupDestination.tutorial;
});
