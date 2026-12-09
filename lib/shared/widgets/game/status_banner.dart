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

  /// "Pawn promotion", draw offers.
  info(AppColors.cyan);

  const StatusKind(this.color);
  final Color color;
}

/// The one-line game status above the board. Fades in when the text
/// changes; "CHECK!" pops in with a springy bounce.
class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.text, this.kind = StatusKind.turn});

  final String text;
  final StatusKind kind;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: AnimatedSwitcher(
        duration: Duration(milliseconds: kind == StatusKind.check ? 600 : 220),
        transitionBuilder: (child, animation) {
          final pop = child.key == ValueKey('${StatusKind.check}$text') && kind == StatusKind.check;
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: const Interval(0, 0.4)),
            child: ScaleTransition(
              scale: pop
                  ? Tween(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Curves.elasticOut))
                  : Tween(begin: 0.85, end: 1.0).animate(animation),
              child: child,
            ),
          );
        },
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
