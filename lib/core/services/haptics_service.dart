import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/providers/settings_providers.dart';

/// Central place for vibration feedback. Respects the Vibration setting.
///
/// Uses Flutter's built-in haptics: no extra package and no Android
/// VIBRATE permission prompt is needed.
class HapticsService {
  HapticsService(this._enabled);

  final bool Function() _enabled;

  Future<void> tap() => _run(HapticFeedback.selectionClick);
  Future<void> move() => _run(HapticFeedback.lightImpact);
  Future<void> capture() => _run(HapticFeedback.mediumImpact);
  Future<void> alert() => _run(HapticFeedback.heavyImpact);

  Future<void> _run(Future<void> Function() effect) async {
    if (_enabled()) await effect();
  }
}

final hapticsProvider = Provider<HapticsService>(
  (ref) => HapticsService(() => ref.read(settingsProvider).vibrationOn),
);
