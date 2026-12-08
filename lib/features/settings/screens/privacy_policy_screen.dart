import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/pill_button.dart';

/// In-app privacy policy.
///
/// PLACEHOLDER: the final text must match the hosted policy whose URL is
/// entered in Play Console (to be provided before release — Phase 8).
/// The statements below describe what the app actually does in V1.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const _sections = [
    ('Summary', 'Chess works completely offline. It does not collect, share or sell personal data.'),
    ('Data stored on your device', 'Your settings, saved games and puzzle progress are stored only on this device. '
        'They are removed when you uninstall the app or clear its data.'),
    ('Internet and permissions', 'The app does not use the internet, has no accounts, no ads and no analytics.'),
    ('Children', 'The app is suitable for all ages and collects no information from anyone.'),
    ('Contact', 'Contact details will be added here before release.'),
  ];

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'PRIVACY POLICY',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (heading, text) in _sections)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(heading, style: AppTextStyles.sectionLabel),
                    const SizedBox(height: AppSpacing.xs),
                    Text(text, style: AppTextStyles.body),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          const Text('Draft policy — last updated: to be set at release.',
              textAlign: TextAlign.center, style: AppTextStyles.caption),
          const SizedBox(height: AppSpacing.lg),
          PillButton(
            label: 'Back',
            tone: ButtonTone.secondary,
            onPressed: () => context.canPop() ? context.pop() : context.go(Routes.settings),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
