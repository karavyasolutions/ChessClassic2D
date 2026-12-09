import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/pill_button.dart';

/// In-app disclaimer and privacy policy (text supplied by the owner).
///
/// Before release (Phase 7) this must match the hosted policy whose URL is
/// entered in Play Console, and the Play Console Data safety answers.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const heading = 'Disclaimer & Privacy Policy';

  static const intro = 'This application is designed strictly for entertainment purposes only.';

  static const sections = [
    (
      '1. User Responsibility',
      'You use this application entirely at your own risk. We are not responsible for any loss, damage or harm '
          'resulting from its use, to the extent permitted by applicable law.',
    ),
    (
      '2. Advertisements',
      'This application may display advertisements provided by third-party advertising partners. We are not '
          'responsible for third-party advertisements, products, services or external links.',
    ),
    (
      '3. In-App Purchases',
      'This application may offer optional in-app purchases. All purchases are subject to the applicable '
          "platform's payment, refund and cancellation policies. Please review purchases carefully before confirming.",
    ),
    (
      '4. Privacy',
      'We respect your privacy. The application or its third-party partners may collect certain information for '
          'advertising, analytics and app functionality, as described in the applicable privacy policy.',
    ),
    (
      '5. No Guarantee',
      'We do not guarantee uninterrupted, error-free operation or availability of the application. We are not '
          'liable for technical issues, device problems or data loss, to the extent permitted by law.',
    ),
    ('6. Acceptance', 'By using this application, you agree to this disclaimer and applicable terms.'),
  ];

  static const closing = 'Thank you for playing! Enjoy responsibly.';

  static const copyright = '© All Rights Reserved';

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      title: 'Privacy Policy',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(header: true, child: Text(heading, style: AppTextStyles.sectionLabel)),
                const SizedBox(height: AppSpacing.xs),
                const Text(intro, style: AppTextStyles.body),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final (title, text) in sections)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.sectionLabel),
                    const SizedBox(height: AppSpacing.xs),
                    Text(text, style: AppTextStyles.body),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          const Text(closing, textAlign: TextAlign.center, style: AppTextStyles.body),
          const SizedBox(height: AppSpacing.xs),
          const Text(copyright, textAlign: TextAlign.center, style: AppTextStyles.caption),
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
