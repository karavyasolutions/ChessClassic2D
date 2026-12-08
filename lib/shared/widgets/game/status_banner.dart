import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

enum StatusKind {
  /// "Your move", "White to move".
  turn(AppColors.gold),

  /// "Computer is thinking…"
  waiting(AppColors.textSecondary),

  /// "CHECK!"
  check(AppColors.red),

  /// "Pawn promotion", puzzle prompts.
  info(AppColors.cyan);

  const StatusKind(this.color);
  final Color color;
}

/// The one-line game status above the board. Animates when the text changes
/// (the check "pop" in Phase 7 builds on this).
class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.text, this.kind = StatusKind.turn});

  final String text;
  final StatusKind kind;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(animation), child: child),
        ),
        child: Text(
          text,
          key: ValueKey('$kind$text'),
          textAlign: TextAlign.center,
          style: AppTextStyles.status.copyWith(color: kind.color),
        ),
      ),
    );
  }
}
