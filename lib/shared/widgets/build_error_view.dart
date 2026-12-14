import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Replaces Flutter's grey error box in release builds if a widget fails to
/// build. Debug builds keep the detailed red screen for developers.
class BuildErrorView extends StatelessWidget {
  const BuildErrorView({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.background,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: Text(
            'Something went wrong here.\nPlease go back and try again.',
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            style: AppTextStyles.caption,
          ),
        ),
      ),
    );
  }
}
