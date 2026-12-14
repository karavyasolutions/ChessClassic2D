import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Plain espresso background wrapper used by the shared screen frame.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, required this.child, this.variant = 0});

  final Widget child;
  final int variant;

  @override
  // A Material (not a ColoredBox) so ListTile ink and splashes show on it.
  Widget build(BuildContext context) => Material(
    color: AppColors.background,
    child: child,
  );
}
