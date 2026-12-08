import 'package:flutter_riverpod/flutter_riverpod.dart';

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
/// Settings are already read from storage loaded in `main()`. Later phases add
/// opening the database and the unfinished-game check (Phase 5) and
/// preloading sounds (Phase 7) here.
final appStartupProvider = FutureProvider<StartupDestination>((ref) async {
  await ref.watch(piecesReadyProvider.future);

  // Let the illustration play before moving on.
  await Future<void>.delayed(const Duration(milliseconds: 1300));

  return ref.read(settingsProvider).hasSeenTutorial
      ? StartupDestination.home
      : StartupDestination.tutorial;
});
