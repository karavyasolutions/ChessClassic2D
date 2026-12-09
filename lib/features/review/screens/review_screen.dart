import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../chess/models/chess_move.dart';
import '../../../chess/models/piece.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/board/chess_board.dart';
import '../../../shared/widgets/gradient_text.dart';
import '../../../shared/widgets/pill_button.dart';
import '../../../shared/widgets/aurora_background.dart';
import '../../result/game_result.dart';
import '../../settings/providers/settings_providers.dart';
import '../game_review.dart';

/// Screen 11: step through the game that just finished.
///
/// Opens on the final position. << > < >> move through the game, and the
/// move list underneath jumps to any move.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.result});

  final GameResult result;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  late final GameReview _review = GameReview(widget.result);
  late int _ply = _review.lastPly;
  late Side _orientation = widget.result.config.humanSide;

  /// Slide for single steps; jumps redraw without animation.
  BoardMoveAnimation? _animation;
  int _animationId = 0;

  final _chipKeys = <int, GlobalKey>{};

  void _goTo(int ply) {
    final target = ply.clamp(0, _review.lastPly);
    if (target == _ply) return;
    BoardMoveAnimation? animation;
    if (target == _ply + 1) {
      final move = _review.moveAt(target)!;
      animation = BoardMoveAnimation(
        id: ++_animationId,
        movements: move.movements,
        captured: move.captured,
        capturedOn: move.capturedOn,
      );
    } else if (target == _ply - 1) {
      // Backwards: every piece of the undone move slides home.
      final undone = _review.moveAt(_ply)!.movements;
      animation = BoardMoveAnimation(
        id: ++_animationId,
        movements: [for (final m in undone) PieceMovement(m.to, m.from)],
      );
    }
    setState(() {
      _ply = target;
      _animation = animation;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealChip());
  }

  /// Scrolls the move list so the current move is visible.
  void _revealChip() {
    final context = _chipKeys[_ply]?.currentContext;
    if (context == null || !mounted) return;
    Scrollable.ensureVisible(
      context,
      alignment: 0.5,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealChip());
  }

  void _close() => context.canPop() ? context.pop() : context.go(Routes.home);

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final move = _review.moveAt(_ply);
    final atStart = _ply == 0;
    final atEnd = _ply == _review.lastPly;

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        const SizedBox(width: 48),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: GradientText('Review', style: AppTextStyles.screenTitle),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Flip board',
                          color: AppColors.textPrimary,
                          icon: const Icon(Icons.swap_vert_rounded),
                          onPressed: () => setState(() => _orientation = _orientation.opposite),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Expanded(
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: ChessBoard(
                            position: _review.positionAt(_ply),
                            orientation: _orientation,
                            theme: settings.boardTheme,
                            showCoordinates: settings.showCoordinates,
                            highlights: BoardHighlights(
                              lastMoveFrom: move?.move.from,
                              lastMoveTo: move?.move.to,
                              check: _review.checkSquareAt(_ply),
                            ),
                            moveAnimation: _animation,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _review.labelAt(_ply),
                      key: const ValueKey('review-label'),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w800, fontSize: 17),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _moveList(),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        _navButton(Icons.first_page_rounded, 'First position', ButtonTone.neutral,
                            atStart ? null : () => _goTo(0)),
                        _navButton(Icons.chevron_left_rounded, 'Previous move', ButtonTone.secondary,
                            atStart ? null : () => _goTo(_ply - 1)),
                        _navButton(Icons.chevron_right_rounded, 'Next move', ButtonTone.secondary,
                            atEnd ? null : () => _goTo(_ply + 1)),
                        _navButton(Icons.last_page_rounded, 'Last position', ButtonTone.neutral,
                            atEnd ? null : () => _goTo(_review.lastPly)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                      child: PillButton(label: 'Done', tone: ButtonTone.primary, onPressed: _close),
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

  Widget _navButton(IconData icon, String meaning, ButtonTone tone, VoidCallback? onPressed) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Semantics(
          button: true,
          enabled: onPressed != null,
          label: meaning,
          excludeSemantics: true,
          child: Tooltip(
            message: meaning,
            child: PillButton(
              key: ValueKey('review-$meaning'),
              label: '',
              icon: icon,
              tone: tone,
              compact: true,
              onPressed: onPressed,
            ),
          ),
        ),
      ),
    );
  }

  /// Every move as a tappable chip; the current one is gold.
  Widget _moveList() {
    if (_review.lastPly == 0) {
      return const SizedBox(
        height: 36,
        child: Center(child: Text('No moves were played.', style: AppTextStyles.caption)),
      );
    }
    return SizedBox(
      height: 36,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var ply = 1; ply <= _review.lastPly; ply++)
              Padding(
                key: _chipKeys.putIfAbsent(ply, GlobalKey.new),
                padding: const EdgeInsets.only(right: AppSpacing.xs),
                child: _MoveChip(
                  label: _review.chipLabelAt(ply),
                  current: ply == _ply,
                  onTap: () => _goTo(ply),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MoveChip extends StatelessWidget {
  const _MoveChip({required this.label, required this.current, required this.onTap});

  final String label;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: current,
      button: true,
      child: Material(
        color: current ? AppColors.lime : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: current ? AppColors.onBright : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
