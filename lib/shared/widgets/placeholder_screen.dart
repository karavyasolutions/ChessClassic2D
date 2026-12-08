import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/routes.dart';
import '../../core/theme/app_theme.dart';
import 'app_screen.dart';
import 'feedback_states.dart';
import 'pill_button.dart';

/// Temporary page for a route whose screen is built in a later phase.
/// Every use is listed in the phase report and removed when the screen lands.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title, required this.phase});

  final String title;
  final int phase;

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: title,
      child: Column(
        children: [
          EmptyState(
            icon: Icons.construction_rounded,
            title: 'Coming soon',
            message: 'This screen is built in Phase $phase.',
          ),
          const SizedBox(height: AppSpacing.lg),
          PillButton(
            label: 'Back',
            tone: ButtonTone.neutral,
            onPressed: () => context.canPop() ? context.pop() : context.go(Routes.home),
          ),
        ],
      ),
    );
  }
}
