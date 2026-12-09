import 'package:material_ui/material_ui.dart';

import '../../../core/constants/game_options.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';

/// "Time: 10 min" with arrows to step through the available time controls.
class TimeControlSelector extends StatelessWidget {
  const TimeControlSelector({super.key, required this.value, required this.onChanged});

  final TimeControl value;
  final ValueChanged<TimeControl> onChanged;

  @override
  Widget build(BuildContext context) {
    const all = TimeControl.values;
    final i = all.indexOf(value);

    Widget arrow(IconData icon, String tooltip, int? target) => IconButton.filledTonal(
          tooltip: tooltip,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surfaceStrong,
            foregroundColor: AppColors.textPrimary,
            disabledBackgroundColor: AppColors.surface,
            disabledForegroundColor: AppColors.textDisabled,
          ),
          onPressed: target == null ? null : () => onChanged(all[target]),
          icon: Icon(icon),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
          child: Text('CLOCK', style: AppTextStyles.overline),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
          child: Row(
            children: [
              arrow(Icons.chevron_left_rounded, 'Shorter time', i > 0 ? i - 1 : null),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.timer_outlined, color: AppColors.cyan, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        value.isTimed ? 'Time: ${value.label}' : value.label,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.sectionLabel.copyWith(fontSize: 17),
                      ),
                    ),
                  ],
                ),
              ),
              arrow(Icons.chevron_right_rounded, 'Longer time', i < all.length - 1 ? i + 1 : null),
            ],
          ),
        ),
      ],
    );
  }
}
