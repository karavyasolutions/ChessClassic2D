import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/pill_button.dart';
import '../../../shared/widgets/gradient_text.dart';
import '../../settings/providers/settings_providers.dart';

/// What the player chose in the game menu.
enum GameMenuChoice { resume, home }

/// Screen 9: the game menu, shown over the paused game. Back and Resume
/// both continue the game.
Future<GameMenuChoice> showGameMenu(BuildContext context) async {
  final choice = await showGeneralDialog<GameMenuChoice>(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color(0x00000000),
    barrierLabel: 'Game menu',
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, _, _) => const GameMenu(),
    transitionBuilder: (context, animation, _, child) => FadeTransition(opacity: animation, child: child),
  );
  return choice ?? GameMenuChoice.resume;
}

class GameMenu extends ConsumerWidget {
  const GameMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final soundOn = ref.watch(settingsProvider.select((s) => s.soundOn));
    const gap = SizedBox(height: AppSpacing.sm + 4);

    return Material(
      type: MaterialType.transparency,
      // Frosted glass over the paused game.
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: ColoredBox(
          color: const Color(0xB30C0A1D),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSolid.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: AppColors.outline),
                      boxShadow: const [BoxShadow(color: Color(0x668B5CF6), blurRadius: 40)],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(gradient: AppGradients.primary, shape: BoxShape.circle),
                            child: const Icon(Icons.pause_rounded, color: AppColors.textPrimary, size: 30),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Semantics(
                          header: true,
                          child: GradientText('Menu', style: AppTextStyles.screenTitle.copyWith(fontSize: 28)),
                        ),
                        const Text('Game paused', textAlign: TextAlign.center, style: AppTextStyles.caption),
                        const SizedBox(height: AppSpacing.lg),
                        PillButton(
                          label: 'Resume',
                          icon: Icons.play_arrow_rounded,
                          tone: ButtonTone.primary,
                          onPressed: () => Navigator.of(context).pop(GameMenuChoice.resume),
                        ),
                        gap,
                        PillButton(
                          label: 'Sound: ${soundOn ? 'On' : 'Off'}',
                          tone: ButtonTone.neutral,
                          icon: soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                          onPressed: () =>
                              ref.read(settingsProvider.notifier).update((s) => s.copyWith(soundOn: !s.soundOn)),
                        ),
                        gap,
                        PillButton(
                          label: 'Home',
                          icon: Icons.home_rounded,
                          tone: ButtonTone.destructive,
                          onPressed: () => Navigator.of(context).pop(GameMenuChoice.home),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
