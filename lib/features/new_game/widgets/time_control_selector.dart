import 'package:material_ui/material_ui.dart';

import '../../../core/constants/game_options.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// "Time: 10 min" with arrows to step through the available time controls.
class TimeControlSelector extends StatelessWidget {
  const TimeControlSelector({super.key, required this.value, required this.onChanged});

  final TimeControl value;
  final ValueChanged<TimeControl> onChanged;

  @override
  Widget build(BuildContext context) {
    const all = TimeControl.values;
    final i = all.indexOf(value);

    Widget arrow(IconData icon, String tooltip, int? target) => IconButton(
          tooltip: tooltip,
          iconSize: 30,
          color: AppColors.gold,
          disabledColor: AppColors.textDisabled,
          onPressed: target == null ? null : () => onChanged(all[target]),
          icon: Icon(icon),
        );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        arrow(Icons.chevron_left_rounded, 'Shorter time', i > 0 ? i - 1 : null),
        SizedBox(
          width: 170,
          child: Text(
            value.isTimed ? 'Time: ${value.label}' : value.label,
            textAlign: TextAlign.center,
            style: AppTextStyles.sectionLabel.copyWith(fontSize: 18),
          ),
        ),
        arrow(Icons.chevron_right_rounded, 'Longer time', i < all.length - 1 ? i + 1 : null),
      ],
    );
  }
}
