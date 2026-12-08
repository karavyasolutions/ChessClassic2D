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
    this.clock,
    this.trailing,
  });

  final String name;
  final Side side;
  final bool isComputer;

  /// This player is to move.
  final bool active;

  /// Opponent pieces this player has captured.
  final List<Piece> captured;

  /// Remaining time, or `null` for untimed games.
  final Duration? clock;

  /// Extra widget at the end (e.g. the pause button on the top bar).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: side == Side.white ? AppColors.cream : AppColors.deepPurple,
              shape: BoxShape.circle,
              border: Border.all(color: active ? AppColors.gold : AppColors.outline, width: 2),
            ),
            child: Icon(
              isComputer ? Icons.memory_rounded : Icons.person_rounded,
              size: 18,
              color: side == Side.white ? AppColors.navy : AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name, style: AppTextStyles.sectionLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                SizedBox(
                  height: 18,
                  child: captured.isEmpty
                      ? null
                      : ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final p in captured) PieceView(piece: p, size: 18),
                          ],
                        ),
                ),
              ],
            ),
          ),
          if (clock != null) ClockDisplay(remaining: clock!, active: active),
          ?trailing,
        ],
      ),
    );
  }
}
