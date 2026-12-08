import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../chess/models/board_position.dart';
import '../../../chess/models/piece.dart';
import '../../../core/constants/game_options.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/board/chess_board.dart';
import '../../../shared/widgets/game/player_bar.dart';
import '../../../shared/widgets/game/status_banner.dart';
import '../../../shared/widgets/pill_button.dart';
import '../../../shared/widgets/starry_background.dart';
import '../../settings/providers/settings_providers.dart';

/// Screen 4: the game board.
///
/// Phase 1 builds the layout from the mockup with the configured
/// orientation, players and clocks. Moving pieces (Phase 2), the computer and
/// running clocks (Phase 3) and the controls/menu (Phase 4) plug into it.
class GameScreen extends ConsumerWidget {
  const GameScreen({super.key, required this.config});

  final GameConfig config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final bottomSide = config.humanSide;
    final topSide = bottomSide.opposite;
    final clock = config.timeControl.initial;

    String nameOf(Side side) {
      if (!config.vsComputer) return side.label;
      return side == config.humanSide ? 'You' : 'Computer (${config.difficulty!.label})';
    }

    final yourTurn = config.vsComputer && config.humanSide == Side.white;
    final status = !config.vsComputer
        ? 'White to move'
        : yourTurn
            ? 'Your move'
            : 'Computer to move';

    return Scaffold(
      body: StarryBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              // Tablets: keep the board and bars together in the centre.
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Column(
                  children: [
                    // Bars, status and board stay together as one block
                    // (as in the mockup); spare height goes around it.
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PlayerBar(
                              name: nameOf(topSide),
                              side: topSide,
                              isComputer: config.vsComputer,
                              active: topSide == Side.white,
                              clock: clock,
                              trailing: IconButton(
                                tooltip: 'Game menu',
                                color: AppColors.textPrimary,
                                icon: const Icon(Icons.pause_rounded),
                                onPressed: null, // Game menu: Phase 4.
                              ),
                            ),
                            StatusBanner(text: status),
                            const SizedBox(height: AppSpacing.sm),
                            Flexible(
                              child: AspectRatio(
                                aspectRatio: 1,
                                child: ChessBoard(
                                  position: BoardPosition.initial,
                                  orientation: bottomSide,
                                  theme: settings.boardTheme,
                                  showCoordinates: settings.showCoordinates,
                                ),
                              ),
                            ),
                            PlayerBar(
                              name: nameOf(bottomSide),
                              side: bottomSide,
                              active: bottomSide == Side.white,
                              clock: clock,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const Text(
                      'Preview: moves are enabled in Phase 2',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const Row(
                      children: [
                        Expanded(child: PillButton(label: 'Undo', tone: ButtonTone.neutral, compact: true, onPressed: null)),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(child: PillButton(label: 'Hint', tone: ButtonTone.secondary, compact: true, onPressed: null)),
                        SizedBox(width: AppSpacing.sm),
                        Expanded(child: PillButton(label: 'Resign', tone: ButtonTone.destructive, compact: true, onPressed: null)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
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
