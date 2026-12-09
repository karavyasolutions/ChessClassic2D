import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/board_theme.dart';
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
      title: 'Settings',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('BOARD THEME', style: AppTextStyles.overline),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final theme in BoardTheme.all) ...[
                if (theme != BoardTheme.all.first) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _ThemeSwatch(
                    theme: theme,
                    selected: s.boardThemeId == theme.id,
                    onTap: () => notifier.update((c) => c.copyWith(boardThemeId: theme.id)),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          toggle('Sound', s.soundOn, (c, v) => c.copyWith(soundOn: v)),
          toggle('Vibration', s.vibrationOn, (c, v) => c.copyWith(vibrationOn: v)),
          toggle(
            'Show legal moves',
            s.showLegalMoves,
            (c, v) => c.copyWith(showLegalMoves: v),
            hint: 'Always on in Beginner games',
          ),
          toggle('Confirm resign', s.confirmResign, (c, v) => c.copyWith(confirmResign: v)),
          toggle(
            'Board coordinates',
            s.showCoordinates,
            (c, v) => c.copyWith(showCoordinates: v),
            hint: 'Show a–h and 1–8 on the board',
          ),
          const SizedBox(height: AppSpacing.xl),
          PillButton(
            label: 'Privacy Policy',
            icon: Icons.shield_outlined,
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

/// A 2×2 preview of a board theme; tapping it selects the theme.
class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({required this.theme, required this.selected, required this.onTap});

  final BoardTheme theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget square(Color c) => Expanded(
      child: ColoredBox(color: c, child: const SizedBox.expand()),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: '${theme.name} board',
      child: GestureDetector(
        key: ValueKey('theme-${theme.id}'),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(AppSpacing.xs + 2),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceStrong : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? AppColors.lime : AppColors.outline, width: selected ? 2 : 1),
            boxShadow: selected ? [BoxShadow(color: theme.glow.withValues(alpha: 0.4), blurRadius: 16)] : null,
          ),
          child: ExcludeSemantics(
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Column(
                      children: [
                        Expanded(child: Row(children: [square(theme.lightSquare), square(theme.darkSquare)])),
                        Expanded(child: Row(children: [square(theme.darkSquare), square(theme.lightSquare)])),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(theme.name, style: AppTextStyles.caption.copyWith(fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
