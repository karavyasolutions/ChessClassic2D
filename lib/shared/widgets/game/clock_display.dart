import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// Formats a remaining time: `m:ss`, or `h:mm:ss`, with tenths under 10 s.
String formatClock(Duration d) {
  if (d.isNegative) d = Duration.zero;
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  String two(int n) => n.toString().padLeft(2, '0');
  if (h > 0) return '$h:${two(m)}:${two(s)}';
  if (d < const Duration(seconds: 10)) {
    final tenths = d.inMilliseconds.remainder(1000) ~/ 100;
    return '0:${two(s)}.$tenths';
  }
  return '$m:${two(s)}';
}

/// One side's chess clock. Display only — timekeeping lives in the clock
/// model (Phase 3), which passes the current remaining time in.
class ClockDisplay extends StatelessWidget {
  const ClockDisplay({super.key, required this.remaining, required this.active});

  final Duration remaining;

  /// The side to move: highlighted.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final low = remaining < const Duration(seconds: 20);
    final bg = !active
        ? AppColors.surface
        : low
            ? AppColors.red
            : AppColors.lime;
    final fg = !active
        ? AppColors.textSecondary
        : low
            ? AppColors.textPrimary
            : AppColors.onBright;

    return Semantics(
      label: 'Clock ${formatClock(remaining)}${active ? ', running' : ''}',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          boxShadow: active ? [BoxShadow(color: bg.withValues(alpha: 0.45), blurRadius: 14)] : null,
        ),
        child: Text(formatClock(remaining), style: AppTextStyles.clock.copyWith(color: fg)),
      ),
    );
  }
}
