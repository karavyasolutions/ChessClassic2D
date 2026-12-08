import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/pill_button.dart';
import '../data/app_settings.dart';
import '../providers/settings_providers.dart';

/// Screen 15: preferences. Every toggle is saved immediately.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    Widget toggle(String label, bool value, AppSettings Function(AppSettings, bool) apply, {String? hint}) =>
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(label, style: AppTextStyles.sectionLabel),
          subtitle: hint == null ? null : Text(hint, style: AppTextStyles.caption),
          value: value,
          onChanged: (v) => notifier.update((current) => apply(current, v)),
        );

    return AppScreen(
      title: 'SETTINGS',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toggle('Sound', s.soundOn, (c, v) => c.copyWith(soundOn: v)),
          toggle('Vibration', s.vibrationOn, (c, v) => c.copyWith(vibrationOn: v)),
          toggle('Show legal moves', s.showLegalMoves, (c, v) => c.copyWith(showLegalMoves: v),
              hint: 'Always on in Beginner games'),
          toggle('Confirm resign', s.confirmResign, (c, v) => c.copyWith(confirmResign: v)),
          toggle('Board coordinates', s.showCoordinates, (c, v) => c.copyWith(showCoordinates: v),
              hint: 'Show a–h and 1–8 on the board'),
          const SizedBox(height: AppSpacing.xl),
          PillButton(
            label: 'Privacy Policy',
            tone: ButtonTone.neutral,
            onPressed: () => context.push(Routes.privacyPolicy),
          ),
          const SizedBox(height: AppSpacing.md),
          PillButton(
            label: 'Back',
            tone: ButtonTone.secondary,
            onPressed: () => context.canPop() ? context.pop() : context.go(Routes.home),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
