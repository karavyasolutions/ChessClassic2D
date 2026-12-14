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

    Widget toggle(
      String label,
      bool value,
      AppSettings Function(AppSettings, bool) apply, {
      String? hint,
    }) => SwitchListTile(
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
          // Three per row keeps the available board styles easy to compare.
          for (var row = 0; row < BoardTheme.all.length; row += 3) ...[
            if (row > 0) const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = row; i < row + 3; i++) ...[
                  if (i > row) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: i < BoardTheme.all.length
                        ? _ThemeSwatch(
                            theme: BoardTheme.all[i],
                            selected: s.boardTheme.id == BoardTheme.all[i].id,
                            onTap: () => notifier.update(
                              (c) => c.copyWith(
                                boardThemeId: BoardTheme.all[i].id,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          toggle('Sound', s.soundOn, (c, v) => c.copyWith(soundOn: v)),
          toggle(
            'Vibration',
            s.vibrationOn,
            (c, v) => c.copyWith(vibrationOn: v),
          ),
          toggle(
            'Show legal moves',
            s.showLegalMoves,
            (c, v) => c.copyWith(showLegalMoves: v),
            hint: 'Always on in Beginner games',
          ),
          toggle(
            'Confirm resign',
            s.confirmResign,
            (c, v) => c.copyWith(confirmResign: v),
          ),
          toggle(
            'Board coordinates',
            s.showCoordinates,
            (c, v) => c.copyWith(showCoordinates: v),
            hint: 'Show a–h and 1–8 on the board',
          ),
          const SizedBox(height: AppSpacing.xl),
          PillButton(
            label: 'My Rewards',
            icon: Icons.monetization_on_rounded,
            tone: ButtonTone.primary,
            onPressed: () => context.push(Routes.rewards),
          ),
          const SizedBox(height: AppSpacing.md),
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
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(Routes.home),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

/// A 2×2 preview of a board theme (the real texture for textured boards);
/// tapping it selects the theme.
class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({
    required this.theme,
    required this.selected,
    required this.onTap,
  });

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
            border: Border.all(
              color: selected ? AppColors.lime : AppColors.outline,
              width: selected ? 2 : 1,
            ),
          ),
          child: ExcludeSemantics(
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: theme.texture == null
                        ? Column(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    square(theme.lightSquare),
                                    square(theme.darkSquare),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Row(
                                  children: [
                                    square(theme.darkSquare),
                                    square(theme.lightSquare),
                                  ],
                                ),
                              ),
                            ],
                          )
                        // The top-left 2×2 squares of the board image (a8 light).
                        : LayoutBuilder(
                            builder: (context, c) => OverflowBox(
                              alignment: Alignment.topLeft,
                              minWidth: c.maxWidth * 4,
                              maxWidth: c.maxWidth * 4,
                              minHeight: c.maxHeight * 4,
                              maxHeight: c.maxHeight * 4,
                              child: Image.asset(
                                theme.texture!,
                                fit: BoxFit.fill,
                                filterQuality: FilterQuality.medium,
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                // Long names shrink a little rather than being cut off.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    theme.name,
                    maxLines: 1,
                    style: AppTextStyles.caption.copyWith(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
