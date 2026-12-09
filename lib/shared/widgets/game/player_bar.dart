import 'package:material_ui/material_ui.dart';

import '../../../chess/models/piece.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../board/piece_view.dart';
import 'clock_display.dart';

/// Name row above / below the board: avatar, name, captured pieces, clock.
class PlayerBar extends StatelessWidget {
  const PlayerBar({
    super.key,
    required this.name,
    required this.side,
    this.isComputer = false,
    this.active = false,
    this.captured = const [],
    this.materialLead = 0,
    this.clock,
    this.clockView,
    this.trailing,
    this.pieceSet = 'classic',
  });

  final String name;

  /// Piece set of the board theme, for the captured pieces.
  final String pieceSet;
  final Side side;
  final bool isComputer;

  /// This player is to move.
  final bool active;

  /// Opponent pieces this player has captured.
  final List<Piece> captured;

  /// Material advantage in pawns, shown as "+N" (0 = not ahead).
  final int materialLead;

  /// Remaining time, or `null` for untimed games.
  final Duration? clock;

  /// A live clock widget; takes precedence over [clock].
  final Widget? clockView;

  /// Extra widget at the end (e.g. the pause button on the top bar).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final avatarGradient = isComputer
        ? AppGradients.secondary
        : side == Side.white
        ? AppGradients.sunset
        : AppGradients.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 2),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
        decoration: BoxDecoration(
          color: active ? AppColors.surfaceStrong : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: active ? AppColors.lime.withValues(alpha: 0.7) : AppColors.outline),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(gradient: avatarGradient, shape: BoxShape.circle),
              child: Icon(
                isComputer ? Icons.smart_toy_rounded : Icons.person_rounded,
                size: 20,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(name, style: AppTextStyles.sectionLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                  SizedBox(
                    height: 18,
                    child: captured.isEmpty && materialLead == 0
                        ? null
                        : ListView(
                            key: const ValueKey('captured'),
                            scrollDirection: Axis.horizontal,
                            children: [
                              for (final p in captured) PieceView(piece: p, size: 18, set: pieceSet),
                              if (materialLead > 0)
                                Padding(
                                  padding: const EdgeInsets.only(left: AppSpacing.xs),
                                  child: Text(
                                    '+$materialLead',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.lime,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
            if (clockView != null) clockView! else if (clock != null) ClockDisplay(remaining: clock!, active: active),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
