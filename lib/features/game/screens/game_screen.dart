import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../chess/models/game_outcome.dart';
import '../../../chess/models/piece.dart';
import '../../../core/constants/game_options.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/ads_service.dart';
import '../../../shared/widgets/app_dialogs.dart';
import '../../../shared/widgets/board/chess_board.dart';
import '../../../shared/widgets/game/live_clock.dart';
import '../../../shared/widgets/game/player_bar.dart';
import '../../../shared/widgets/game/promotion_picker.dart';
import '../../../shared/widgets/game/status_banner.dart';
import '../../../shared/widgets/pill_button.dart';
import '../../../shared/widgets/ad_banner.dart';
import '../../../shared/widgets/aurora_background.dart';
import '../../result/game_result.dart';
import '../../rewards/providers/reward_providers.dart';
import '../../settings/providers/settings_providers.dart';
import '../controller/game_controller.dart';
import '../controller/game_state.dart';
import '../widgets/game_menu.dart';

/// Screens 4–8: the game board and its states (selecting, middle game,
/// check, promotion), with Draw / Hint / Resign and the game menu.
///
/// All chess logic lives in [GameController]; this widget only draws the
/// [GameState] and forwards taps and drags.
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key, required this.config});

  final GameConfig config;

  /// Pause after a move before the board turns for the other player.
  static const flipDelay = Duration(milliseconds: 450);

  /// How long the final position stays on screen before the Result screen.
  static const resultDelay = Duration(milliseconds: 1800);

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

  /// Short notice under the board ("White declined the draw."), shown until
  /// the next move. A snackbar would cover the controls.
  String? _notice;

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

    ref.listen(provider.select((s) => s.turn), (_, turn) {
      if (_notice != null) setState(() => _notice = null);
      _maybeFlip(turn);
    });
    ref.listen(provider.select((s) => s.outcome), (before, outcome) {
      if (before == null && outcome != null) _showResult(outcome);
    });

    final showLegalMoves =
        settings.showLegalMoves ||
        (config.difficulty?.forcesLegalMoves ?? false);
    final bottomSide = _orientation;
    final topSide = bottomSide.opposite;
    final lastMove = game.lastMove;
    final promotion = game.promotion;

    return PopScope(
      // Handled in [_onBack]: this may be the only page (after a rematch),
      // where a plain pop would close the app.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        bottomNavigationBar: const AdBanner(),
        body: AuroraBackground(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                // Tablets: keep the board and bars together in the centre.
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Column(
                    children: [
                      // Bars, status, board and controls stay together as one
                      // block; spare height goes around it.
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
                                  onPressed: game.isOver ? null : _openMenu,
                                ),
                              ),
                              StatusBanner(
                                text: _statusText(game),
                                kind: _statusKind(game),
                              ),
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
                                      hintFrom: game.hint?.move.from,
                                      hintTo: game.hint?.move.to,
                                      legalTargets:
                                          showLegalMoves && promotion == null
                                          ? game.targets
                                          : const {},
                                    ),
                                    moveAnimation: lastMove == null
                                        ? null
                                        : BoardMoveAnimation(
                                            id: game.history.length,
                                            movements: lastMove.movements,
                                            captured: lastMove.captured,
                                            capturedOn: lastMove.capturedOn,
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
                              _MessageLine(game: game, notice: _notice),
                              const SizedBox(height: AppSpacing.sm),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: promotion != null
                                    ? PromotionPicker(
                                        key: const ValueKey('promotion'),
                                        side: promotion.side,
                                        pieceSet: settings.boardTheme.pieceSet,
                                        onSelected: controller.promote,
                                        onCancel: controller.cancelPromotion,
                                      )
                                    : _GameControls(
                                        key: const ValueKey('controls'),
                                        game: game,
                                        onDraw: _offerDraw,
                                        onHint: _requestPaidHint,
                                        onResign: _resign,
                                      ),
                              ),
                            ],
                          ),
                        ),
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
      pieceSet: ref.read(settingsProvider).boardTheme.pieceSet,
    );
  }

  String _nameOf(Side side) {
    if (!config.vsComputer) return side.label;
    return side == config.humanSide
        ? 'You'
        : 'Computer (${config.difficulty!.label})';
  }

  String _statusText(GameState game) {
    final outcome = game.outcome;
    if (outcome != null) {
      return switch (outcome.reason) {
        GameEndReason.checkmate => 'CHECKMATE!',
        GameEndReason.stalemate => 'STALEMATE',
        GameEndReason.timeout => 'TIME OUT',
        GameEndReason.resignation => 'RESIGNED',
        GameEndReason.agreement => 'DRAW AGREED',
        _ => 'DRAW',
      };
    }
    if (game.promotion != null) return 'Pawn promotion';
    if (game.drawOfferPending) return 'Draw offered…';
    if (game.inCheck && humanToMove(game)) return 'CHECK!';
    if (game.thinking || (config.vsComputer && game.turn != config.humanSide)) {
      return 'Computer is thinking…';
    }
    if (config.vsComputer) return 'Your move';
    return '${game.turn.label} to move';
  }

  bool humanToMove(GameState game) =>
      !config.vsComputer || game.turn == config.humanSide;

  StatusKind _statusKind(GameState game) {
    if (game.isOver || game.promotion != null || game.drawOfferPending) {
      return StatusKind.info;
    }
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

  /// Shows the final position for a moment, then the Result screen.
  Future<void> _showResult(GameOutcome outcome) async {
    final controller = ref.read(gameControllerProvider(config).notifier);
    final game = ref.read(gameControllerProvider(config));
    final result = GameResult(
      config: config,
      outcome: outcome,
      moves: game.history,
      finalBoard: game.board,
      duration: controller.elapsed,
    );
    await Future<void>.delayed(GameScreen.resultDelay);
    if (!mounted) return;
    await AdsService.instance.showInterstitial(
      onComplete: () {
        if (!mounted) return;
        // Close a dialog that may still be open (e.g. a draw offer).
        Navigator.of(context).popUntil((route) => route is! PopupRoute);
        context.go(Routes.result, extra: result);
      },
    );
  }

  Future<void> _requestPaidHint() async {
    if (!mounted) return;
    final balance = ref.read(rewardBalanceProvider);
    if (balance < RewardNotifier.hintCost) {
      final watchAd = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Not enough coins?', textAlign: TextAlign.center),
          content: Text(
            balance == BigInt.zero
                ? "You don't have enough coins to get a hint."
                : 'You need 10 coins to get a hint. Watch an ad to earn more coins.',
            textAlign: TextAlign.center,
          ),
          actions: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PillButton(
                  label: 'Watch Ad & Earn 10 Coins',
                  icon: Icons.play_circle_outline_rounded,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                ),
                const SizedBox(height: AppSpacing.sm),
                PillButton(
                  label: 'Cancel',
                  tone: ButtonTone.neutral,
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
              ],
            ),
          ],
        ),
      );
      if (watchAd == true && mounted) await _watchRewardedAd();
      return;
    }

    var claiming = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Get a Hint?', textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Use 10 coins to unlock a hint for this chess game.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              _coinBalanceRow('Current Balance', balance),
              _coinBalanceRow('Hint Cost', RewardNotifier.hintCost),
              _coinBalanceRow(
                'Remaining Balance',
                balance - RewardNotifier.hintCost,
              ),
              if (claiming) ...[
                const SizedBox(height: AppSpacing.md),
                const CircularProgressIndicator(),
                const SizedBox(height: AppSpacing.xs),
                const Text('Finding a hint…', style: AppTextStyles.caption),
              ],
            ],
          ),
          actions: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PillButton(
                  label: claiming ? 'Finding Hint…' : 'Claim Hint (10 Coins)',
                  icon: Icons.lightbulb_rounded,
                  onPressed: claiming
                      ? null
                      : () async {
                          setDialogState(() => claiming = true);
                          final rewards = ref.read(
                            rewardBalanceProvider.notifier,
                          );
                          final success = await ref
                              .read(gameControllerProvider(config).notifier)
                              .requestHint(
                                beforeApply: () => rewards.deductRewards(
                                  RewardNotifier.hintCost,
                                ),
                                onAborted: () async {
                                  await rewards.addRewards(
                                    RewardNotifier.hintCost,
                                  );
                                },
                              );
                          if (!mounted || !dialogContext.mounted) return;
                          if (success) {
                            Navigator.of(dialogContext).pop();
                          } else {
                            setDialogState(() => claiming = false);
                            showAppMessage(
                              context,
                              'Could not generate a hint. Your coins were not charged.',
                            );
                          }
                        },
                ),
                const SizedBox(height: AppSpacing.sm),
                PillButton(
                  label: 'Cancel',
                  tone: ButtonTone.neutral,
                  onPressed: claiming
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _coinBalanceRow(String label, BigInt amount) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Row(
      children: [
        Expanded(child: Text(label, style: AppTextStyles.caption)),
        const Icon(
          Icons.monetization_on_rounded,
          color: AppColors.lime,
          size: 18,
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          '$amount Coins',
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );

  Future<void> _watchRewardedAd() async {
    BuildContext? loadingContext;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        loadingContext = context;
        return const AlertDialog(
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(width: AppSpacing.md),
              Text('Loading ad…'),
            ],
          ),
        );
      },
    );
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    try {
      final result = await ref.read(rewardedAdsProvider).showRewarded();
      if (!mounted) return;
      if (result == RewardedAdResult.earned) {
        await ref
            .read(rewardBalanceProvider.notifier)
            .addRewards(RewardNotifier.rewardedAdCoins);
      }
      if (!mounted) return;
      if (loadingContext?.mounted == true) Navigator.of(loadingContext!).pop();
      switch (result) {
        case RewardedAdResult.earned:
          showAppMessage(
            context,
            '10 coins added. Tap Hint again to purchase a hint.',
          );
        case RewardedAdResult.skipped:
          showAppMessage(context, 'Watch the full ad to earn coins.');
        case RewardedAdResult.unavailable:
          showAppMessage(
            context,
            'A rewarded ad is unavailable right now. Please try again shortly.',
          );
        case RewardedAdResult.failed:
          showAppMessage(
            context,
            'The ad could not be shown. Please try again.',
          );
      }
    } catch (error) {
      if (loadingContext?.mounted == true) Navigator.of(loadingContext!).pop();
      if (mounted) {
        showAppMessage(
          context,
          'The ad could not be loaded. Please try again.',
        );
      }
    }
  }

  Future<void> _openMenu() async {
    final controller = ref.read(gameControllerProvider(config).notifier);
    controller.pause(PauseReason.menu);
    final choice = await showGameMenu(context);
    if (!mounted) return;
    if (choice == GameMenuChoice.home && await _confirmLeave()) return;
    controller.resume(PauseReason.menu);
  }

  void _onBack() {
    final game = ref.read(gameControllerProvider(config));
    if (game.promotion != null) {
      ref.read(gameControllerProvider(config).notifier).cancelPromotion();
    } else if (game.history.isEmpty || game.isOver) {
      _leave();
    } else {
      _confirmLeave();
    }
  }

  /// Asks before abandoning a game in progress. Returns whether it left.
  Future<bool> _confirmLeave() async {
    final game = ref.read(gameControllerProvider(config));
    if (!game.isOver && game.history.isNotEmpty) {
      final leave = await showConfirmDialog(
        context,
        title: 'Leave game?',
        message: 'This game will be lost.',
        confirmLabel: 'Leave',
        destructive: true,
      );
      if (!leave || !mounted) return false;
    }
    _leave();
    return true;
  }

  void _leave() => context.go(Routes.home);

  Future<void> _resign() async {
    final controller = ref.read(gameControllerProvider(config).notifier);
    final game = ref.read(gameControllerProvider(config));
    if (ref.read(settingsProvider).confirmResign) {
      final side = game.turn;
      final ok = await showConfirmDialog(
        context,
        title: config.vsComputer ? 'Resign?' : '${side.label} resigns?',
        message: config.vsComputer
            ? 'The computer will win this game.'
            : '${side.opposite.label} will win this game.',
        confirmLabel: 'Resign',
        destructive: true,
      );
      if (!ok || !mounted) return;
    }
    controller.resign();
  }

  Future<void> _offerDraw() async {
    final controller = ref.read(gameControllerProvider(config).notifier);
    if (!config.vsComputer) {
      final side = ref.read(gameControllerProvider(config)).turn;
      final accepted = await showConfirmDialog(
        context,
        title: 'Draw offer',
        message:
            '${side.label} offers a draw.\n${side.opposite.label}, do you accept?',
        confirmLabel: 'Accept',
        cancelLabel: 'Decline',
      );
      if (!mounted) return;
      if (accepted) {
        controller.agreeDraw();
      } else {
        setState(() => _notice = '${side.opposite.label} declined the draw.');
      }
      return;
    }
    final answer = await controller.offerDraw();
    if (mounted && answer == DrawAnswer.declined) {
      setState(() => _notice = 'The computer declines the draw. Play on!');
    }
  }
}

/// One line under the board: the check warning from the mockup
/// ("Black king is in check") or how the game ended.
class _MessageLine extends StatelessWidget {
  const _MessageLine({required this.game, this.notice});

  final GameState game;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    final outcome = game.outcome;
    final (text, color) = switch (outcome) {
      GameOutcome(:final winner?, :final reason) => (
        '${reason.label} · ${winner.label} wins',
        AppColors.lime,
      ),
      GameOutcome(:final reason) => ('${reason.label} · Draw', AppColors.lime),
      null when game.inCheck => (
        '${game.turn.label} king is in check',
        AppColors.red,
      ),
      null when notice != null => (notice!, AppColors.textPrimary),
      null when game.hint != null => (
        'Hint: ${game.hint!.san}',
        AppColors.pink,
      ),
      null when game.hintLoading => (
        'Looking for a good move…',
        AppColors.textSecondary,
      ),
      null => ('', AppColors.textSecondary),
    };
    return SizedBox(
      height: 20,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: AppTextStyles.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Draw / Hint / Resign under the board. Hint is left out where the level
/// disallows hints (two-player games).
class _GameControls extends StatelessWidget {
  const _GameControls({
    super.key,
    required this.game,
    required this.onDraw,
    required this.onHint,
    required this.onResign,
  });

  final GameState game;
  final VoidCallback onDraw;
  final VoidCallback onHint;
  final VoidCallback onResign;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: PillButton(
            label: 'Draw',
            icon: Icons.handshake_rounded,
            tone: ButtonTone.neutral,
            compact: true,
            onPressed: game.canOfferDraw ? onDraw : null,
          ),
        ),
        if (game.hintsAllowed) ...[
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: PillButton(
              label: 'Hint',
              icon: Icons.lightbulb_rounded,
              tone: ButtonTone.secondary,
              compact: true,
              onPressed: game.canRequestHint ? onHint : null,
            ),
          ),
        ],
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: PillButton(
            label: 'Resign',
            icon: Icons.flag_rounded,
            tone: ButtonTone.destructive,
            compact: true,
            onPressed: game.canResign ? onResign : null,
          ),
        ),
      ],
    );
  }
}
