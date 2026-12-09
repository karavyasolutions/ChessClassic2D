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
import '../../../shared/widgets/menu_tile.dart';
import '../../settings/providers/settings_providers.dart';

/// Screen 2: main menu.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _art = [IllustrationPiece(Piece(Side.white, PieceKind.king), Alignment.center, 0.72)];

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
  Widget build(BuildContext context) {
    // Short phones: smaller art and gaps so everything fits without scrolling.
    final height = MediaQuery.sizeOf(context).height;
    final compact = height < 700;
    final artSize = compact ? 92.0 : (MediaQuery.sizeOf(context).shortestSide >= 600 ? 190.0 : 136.0);
    const gap = SizedBox(height: AppSpacing.sm + 4);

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
            const AppLogo(height: 48),
            const SizedBox(height: AppSpacing.xs),
            const Text('Play. Think. Win.', textAlign: TextAlign.center, style: AppTextStyles.caption),
            SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
            Center(
              child: Transform.rotate(
                angle: -0.08,
                child: SizedBox(
                  width: artSize,
                  child: Consumer(
                    builder: (context, ref, _) =>
                        BoardIllustration(pieces: _art, theme: ref.watch(settingsProvider.select((s) => s.boardTheme))),
                  ),
                ),
              ),
            ),
            SizedBox(height: compact ? AppSpacing.lg : AppSpacing.xl),
            MenuTile(
              large: true,
              title: 'Play Computer',
              subtitle: 'Four levels, Beginner to Hard',
              icon: Icons.smart_toy_rounded,
              gradient: AppGradients.primary,
              glow: AppColors.pink,
              onTap: () => context.push(Routes.newGameFor(GameMode.computer.name)),
            ),
            gap,
            MenuTile(
              large: true,
              title: 'Two Players',
              subtitle: 'Pass and play on one phone',
              icon: Icons.people_alt_rounded,
              gradient: AppGradients.secondary,
              glow: AppColors.sky,
              onTap: () => context.push(Routes.newGameFor(GameMode.twoPlayers.name)),
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: MenuTile(
                    title: 'How to Play',
                    subtitle: 'Rules & moves',
                    icon: Icons.school_rounded,
                    onTap: () => context.push(Routes.howToPlay),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm + 4),
                Expanded(
                  child: MenuTile(
                    title: 'Settings',
                    subtitle: 'Sound, board',
                    icon: Icons.tune_rounded,
                    onTap: () => context.push(Routes.settings),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
