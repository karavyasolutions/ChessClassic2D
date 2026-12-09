import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/routes.dart';
import 'app_screen.dart';
import 'feedback_states.dart';
import 'pill_button.dart';

/// Shown for an unknown address instead of the router's default error page.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      centerVertically: true,
      child: EmptyState(
        icon: Icons.explore_off_rounded,
        title: 'Page not found',
        message: 'Something went wrong on the way. Your settings are safe.',
        action: PillButton(label: 'Home', tone: ButtonTone.primary, onPressed: () => context.go(Routes.home)),
      ),
    );
  }
}
