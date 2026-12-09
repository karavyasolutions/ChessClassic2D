import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../chess/models/game_outcome.dart';
import '../../../chess/models/piece.dart';
import '../../../core/constants/game_options.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_dialogs.dart';
import '../../../shared/widgets/board/chess_board.dart';
import '../../../shared/widgets/game/live_clock.dart';
import '../../../shared/widgets/game/player_bar.dart';
import '../../../shared/widgets/game/promotion_picker.dart';
import '../../../shared/widgets/game/status_banner.dart';
import '../../../shared/widgets/pill_button.dart';
import '../../../shared/widgets/starry_background.dart';
import '../../settings/providers/settings_providers.dart';
import '../controller/game_controller.dart';
import '../controller/game_state.dart';

/// Screens 4–8: the game board and its states (selecting, middle game,
/// check, promotion).
///
/// All chess logic lives in [GameController]; this widget only draws the
/// [GameState] and forwards taps and drags.
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key, required this.config});

  final GameConfig config;

  /// Pause after a move before the board turns for the other player.
  static const flipDelay = Duration(milliseconds: 450);

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  GameConfig get config => widget.config;

  /// Side shown at the bottom. Follows the side to move when two players
  /// chose "Rotate board after each move".
  late Side _orientation = config.humanSide;

  /// Pauses clocks and the computer while the app is in the background.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => ref.read(gameControllerProvider(config).notifier).pause(),
      onShow: () => ref.read(gameControllerProvider(config).notifier).resume(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = gameControllerProvider(config);
    final game = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final settings = ref.watch(settingsProvider);

    ref.listen(provider.select((s) => s.turn), (_, turn) => _maybeFlip(turn));
    ref.listen(provider.select((s) => s.outcome), (before, outcome) {
      if (before == null && outcome != null) _showGameOver(outcome);
    });

    final showLegalMoves = settings.showLegalMoves || (config.difficulty?.forcesLegalMoves ?? false);
    final bottomSide = _orientation;
    final topSide = bottomSide.opposite;
    final lastMove = game.lastMove;
    final promotion = game.promotion;

    return PopScope(
      canPop: promotion == null && (game.history.isEmpty || game.isOver),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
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
                              _playerBar(
                                game,
                                topSide,
                                trailing: IconButton(
                                  tooltip: 'Game menu',
                                  color: AppColors.textPrimary,
                                  icon: const Icon(Icons.pause_rounded),
                                  onPressed: null, // Game menu: Phase 4.
                                ),
                              ),
                              StatusBanner(text: _statusText(game), kind: _statusKind(game)),
                              const SizedBox(height: AppSpacing.sm),
                              Flexible(
                                child: AspectRatio(
                                  aspectRatio: 1,
                                  child: ChessBoard(
                                    position: game.board,
                                    orientation: _orientation,
                                    theme: settings.boardTheme,
                                    showCoordinates: settings.showCoordinates,
                                    highlights: BoardHighlights(
                                      selected: game.selected,
                                      lastMoveFrom: lastMove?.move.from,
                                      lastMoveTo: lastMove?.move.to,
                                      check: game.checkSquare,
                                      legalTargets:
                                          showLegalMoves && promotion == null ? game.targets : const {},
                                    ),
                                    moveAnimation: lastMove == null
                                        ? null
                                        : BoardMoveAnimation(
                                            id: game.history.length,
                                            movements: lastMove.movements,
                                          ),
                                    onSquareTap: (square) => promotion != null
                                        ? controller.cancelPromotion()
                                        : controller.tapSquare(square),
                                    onDragStart: controller.startDrag,
                                    onDrop: controller.drop,
                                  ),
                                ),
                              ),
                              _playerBar(game, bottomSide),
                              _MessageLine(game: game),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: promotion != null
                            ? PromotionPicker(
                                key: const ValueKey('promotion'),
                                side: promotion.side,
                                onSelected: controller.promote,
                                onCancel: controller.cancelPromotion,
                              )
                            : const _GameControls(key: ValueKey('controls')),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _playerBar(GameState game, Side side, {Widget? trailing}) {
    final clock = ref.read(gameControllerProvider(config).notifier).clock;
    return PlayerBar(
      name: _nameOf(side),
      side: side,
      isComputer: config.vsComputer && side != config.humanSide,
      active: !game.isOver && game.turn == side,
      captured: game.capturedBy(side),
      materialLead: game.materialLead(side),
      clockView: clock == null ? null : LiveClock(clock: clock, side: side),
      trailing: trailing,
    );
  }

  String _nameOf(Side side) {
    if (!config.vsComputer) return side.label;
    return side == config.humanSide ? 'You' : 'Computer (${config.difficulty!.label})';
  }

  String _statusText(GameState game) {
    final outcome = game.outcome;
    if (outcome != null) {
      return switch (outcome.reason) {
        GameEndReason.checkmate => 'CHECKMATE!',
        GameEndReason.stalemate => 'STALEMATE',
        GameEndReason.timeout => 'TIME OUT',
        _ => 'DRAW',
      };
    }
    if (game.promotion != null) return 'Pawn promotion';
    if (game.inCheck && humanToMove(game)) return 'CHECK!';
    if (game.thinking || (config.vsComputer && game.turn != config.humanSide)) {
      return 'Computer is thinking…';
    }
    if (config.vsComputer) return 'Your move';
    return '${game.turn.label} to move';
  }

  bool humanToMove(GameState game) => !config.vsComputer || game.turn == config.humanSide;

  StatusKind _statusKind(GameState game) {
    if (game.isOver || game.promotion != null) return StatusKind.info;
    if (!humanToMove(game)) return StatusKind.waiting;
    if (game.inCheck) return StatusKind.check;
    return StatusKind.turn;
  }

  void _maybeFlip(Side turn) {
    if (!config.autoFlip || config.vsComputer) return;
    Future<void>.delayed(GameScreen.flipDelay, () {
      if (!mounted) return;
      final current = ref.read(gameControllerProvider(config));
      if (current.turn != turn || current.isOver) return;
      setState(() => _orientation = turn);
    });
  }

  String _winnerText(GameOutcome outcome) {
    final winner = outcome.winner;
    if (winner == null) return 'Draw';
    if (!config.vsComputer) return '${winner.label} wins';
    return winner == config.humanSide ? 'You win!' : 'Computer wins';
  }

  Future<void> _showGameOver(GameOutcome outcome) async {
    // Let the final move finish sliding first.
    await Future<void>.delayed(ChessBoard.moveDuration + const Duration(milliseconds: 250));
    if (!mounted) return;
    final controller = ref.read(gameControllerProvider(config).notifier);
    await showAppBottomSheet<void>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_winnerText(outcome), textAlign: TextAlign.center, style: AppTextStyles.screenTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(outcome.reason.label, textAlign: TextAlign.center, style: AppTextStyles.body),
          const SizedBox(height: AppSpacing.lg),
          PillButton(
            label: 'Play again',
            tone: ButtonTone.primary,
            onPressed: () {
              Navigator.of(sheet).pop();
              setState(() => _orientation = config.humanSide);
              controller.restart();
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          PillButton(
            label: 'Home',
            tone: ButtonTone.neutral,
            onPressed: () {
              Navigator.of(sheet).pop();
              context.go(Routes.home);
            },
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: () => Navigator.of(sheet).pop(),
            child: const Text('View board'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLeave() async {
    final provider = gameControllerProvider(config);
    if (ref.read(provider).promotion != null) {
      ref.read(provider.notifier).cancelPromotion();
      return;
    }
    final leave = await showConfirmDialog(
      context,
      title: 'Leave game?',
      // Saving and resuming games arrives in Phase 5.
      message: 'This game will be lost.',
      confirmLabel: 'Leave',
      destructive: true,
    );
    if (leave && mounted) context.go(Routes.home);
  }
}

/// One line under the board: the check warning from the mockup
/// ("Black king is in check") or how the game ended.
class _MessageLine extends StatelessWidget {
  const _MessageLine({required this.game});

  final GameState game;

  @override
  Widget build(BuildContext context) {
    final outcome = game.outcome;
    final (text, color) = switch (outcome) {
      GameOutcome(:final winner?, :final reason) => ('${reason.label} · ${winner.label} wins', AppColors.gold),
      GameOutcome(:final reason) => ('${reason.label} · Draw', AppColors.gold),
      null when game.inCheck => ('${game.turn.label} king is in check', AppColors.red),
      null => ('', AppColors.textSecondary),
    };
    return SizedBox(
      height: 20,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Undo / Hint / Resign. Their behaviour arrives in Phase 4.
class _GameControls extends StatelessWidget {
  const _GameControls({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: PillButton(label: 'Undo', tone: ButtonTone.neutral, compact: true, onPressed: null)),
        SizedBox(width: AppSpacing.sm),
        Expanded(child: PillButton(label: 'Hint', tone: ButtonTone.secondary, compact: true, onPressed: null)),
        SizedBox(width: AppSpacing.sm),
        Expanded(child: PillButton(label: 'Resign', tone: ButtonTone.destructive, compact: true, onPressed: null)),
      ],
    );
  }
}
