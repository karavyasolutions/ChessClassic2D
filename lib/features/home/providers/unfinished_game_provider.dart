import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether an unfinished game exists (drives Home's Continue button).
///
/// Phase 1: there is no game storage yet, so this is always `false`.
/// Phase 5 replaces the body with a query on the saved-games database.
final hasUnfinishedGameProvider = FutureProvider<bool>((ref) async => false);
