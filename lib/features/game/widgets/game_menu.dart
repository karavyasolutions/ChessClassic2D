import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/pill_button.dart';
import '../../../shared/widgets/starry_background.dart';
import '../../settings/providers/settings_providers.dart';

/// What the player chose in the game menu.
enum GameMenuChoice { resume, home }

/// Screen 9: the game menu, shown over the paused game. Back and Resume
/// both continue the game.
Future<GameMenuChoice> showGameMenu(BuildContext context) async {
  final choice = await showGeneralDialog<GameMenuChoice>(
    context: context,
    barrierDismissible: false,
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
    const gap = SizedBox(height: AppSpacing.md);

    return Material(
      type: MaterialType.transparency,
      child: StarryBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'MENU',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.screenTitle.copyWith(color: Colors.white, fontSize: 34),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const Text('Game paused', textAlign: TextAlign.center, style: AppTextStyles.caption),
                    const SizedBox(height: AppSpacing.xl),
                    PillButton(
                      label: 'Resume',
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
    );
  }
}
