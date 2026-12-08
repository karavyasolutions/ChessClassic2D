import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../chess/models/piece.dart';
import '../../../core/constants/game_options.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_dialogs.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/board/board_illustration.dart';
import '../../../shared/widgets/pill_button.dart';
import '../providers/unfinished_game_provider.dart';

/// Screen 2: main menu.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _art = [
    IllustrationPiece(Piece(Side.white, PieceKind.king), Alignment.center, 0.72),
  ];

  Future<void> _confirmExit(BuildContext context) async {
    final exit = await showConfirmDialog(
      context,
      title: 'Exit Chess?',
      message: 'Do you want to close the app?',
      confirmLabel: 'Exit',
      destructive: true,
    );
    if (exit) await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasUnfinished = ref.watch(hasUnfinishedGameProvider).value ?? false;
    // Short phones: smaller art and gaps so all options fit without scrolling.
    final height = MediaQuery.sizeOf(context).height;
    final compact = height < 700;
    final artSize = compact ? 96.0 : (MediaQuery.sizeOf(context).shortestSide >= 600 ? 200.0 : 132.0);
    final gap = SizedBox(height: compact ? AppSpacing.sm : AppSpacing.sm + 4);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit(context);
      },
      child: AppScreen(
        centerVertically: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
            const AppLogo(height: 40, color: AppColors.gold),
            SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
            Center(
              child: SizedBox(width: artSize, child: const BoardIllustration(pieces: _art)),
            ),
            SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
            if (hasUnfinished) ...[
              PillButton(
                label: 'Continue',
                tone: ButtonTone.highlight,
                icon: Icons.play_arrow_rounded,
                // Resuming arrives with saved games (Phase 5).
                onPressed: () => context.push(Routes.savedGames),
              ),
              gap,
            ],
            PillButton(
              label: 'Play Computer',
              tone: ButtonTone.primary,
              onPressed: () => context.push(Routes.newGameFor(GameMode.computer.name)),
            ),
            gap,
            PillButton(
              label: 'Two Players',
              tone: ButtonTone.secondary,
              onPressed: () => context.push(Routes.newGameFor(GameMode.twoPlayers.name)),
            ),
            gap,
            PillButton(
              label: 'Puzzles',
              tone: ButtonTone.accent,
              onPressed: () => context.push(Routes.puzzles),
            ),
            gap,
            PillButton(
              label: 'Saved Games',
              tone: ButtonTone.neutral,
              onPressed: () => context.push(Routes.savedGames),
            ),
            gap,
            PillButton(
              label: 'How to Play',
              tone: ButtonTone.neutral,
              onPressed: () => context.push(Routes.howToPlay),
            ),
            gap,
            PillButton(
              label: 'Settings',
              tone: ButtonTone.neutral,
              onPressed: () => context.push(Routes.settings),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
