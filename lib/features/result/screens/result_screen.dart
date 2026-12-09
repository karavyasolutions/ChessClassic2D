import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/board/chess_board.dart';
import '../../../shared/widgets/pill_button.dart';
import '../../settings/providers/settings_providers.dart';
import '../game_result.dart';

/// Screen 10: how the game ended, with Review Game, Rematch and Home.
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key, required this.result});

  final GameResult result;

  static Color titleColor(ResultTone tone) => switch (tone) {
    ResultTone.win => AppColors.lime,
    ResultTone.loss => AppColors.red,
    ResultTone.draw => AppColors.cyan,
  };

  static Gradient badgeGradient(ResultTone tone) => switch (tone) {
    ResultTone.win => AppGradients.success,
    ResultTone.loss => AppGradients.destructive,
    ResultTone.draw => AppGradients.secondary,
  };

  static IconData badgeIcon(ResultTone tone) => switch (tone) {
    ResultTone.win => Icons.emoji_events_rounded,
    ResultTone.loss => Icons.sentiment_dissatisfied_rounded,
    ResultTone.draw => Icons.handshake_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final last = result.lastMove;
    final boardSize = MediaQuery.sizeOf(context).height < 700 ? 150.0 : 190.0;

    return PopScope(
      // The game is gone; Back leads Home rather than out of the app.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.home);
      },
      child: AppScreen(
        centerVertically: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: badgeGradient(result.tone),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: titleColor(result.tone).withValues(alpha: 0.45), blurRadius: 28)],
                ),
                child: Icon(badgeIcon(result.tone), color: AppColors.textPrimary, size: 38),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Semantics(
              header: true,
              child: Text(
                result.title,
                textAlign: TextAlign.center,
                style: AppTextStyles.overline.copyWith(color: titleColor(result.tone), fontSize: 14, letterSpacing: 2),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(result.headline, textAlign: TextAlign.center, style: AppTextStyles.screenTitle.copyWith(fontSize: 26)),
            const SizedBox(height: AppSpacing.sm),
            Text(result.reasonText, textAlign: TextAlign.center, style: AppTextStyles.caption),
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: SizedBox.square(
                dimension: boardSize,
                child: ChessBoard(
                  key: const ValueKey('result-board'),
                  position: result.finalBoard,
                  orientation: result.config.humanSide,
                  theme: settings.boardTheme,
                  showCoordinates: false,
                  highlights: BoardHighlights(lastMoveFrom: last?.move.from, lastMoveTo: last?.move.to),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs + 2),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Text(
                  result.summary,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PillButton(
              label: 'Review Game',
              icon: Icons.replay_rounded,
              tone: ButtonTone.secondary,
              onPressed: () => context.push(Routes.review, extra: result),
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            PillButton(
              label: 'Rematch',
              icon: Icons.refresh_rounded,
              tone: ButtonTone.primary,
              onPressed: () => context.go(Routes.game, extra: result.config.rematch()),
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            PillButton(
              label: 'Home',
              icon: Icons.home_rounded,
              tone: ButtonTone.neutral,
              onPressed: () => context.go(Routes.home),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
