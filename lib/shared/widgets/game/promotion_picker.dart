import 'package:material_ui/material_ui.dart';

import '../../../chess/models/piece.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../board/piece_view.dart';

/// Screen 8: "Choose a piece" — four buttons shown under the board while a
/// pawn waits on the last rank. Queen is the default (outlined) choice.
class PromotionPicker extends StatelessWidget {
  const PromotionPicker({
    super.key,
    required this.side,
    required this.onSelected,
    this.onCancel,
    this.pieceSet = 'classic',
  });

  final Side side;

  /// Piece set of the board theme, so the choices match the board.
  final String pieceSet;
  final ValueChanged<PieceKind> onSelected;
  final VoidCallback? onCancel;

  static const choices = [PieceKind.queen, PieceKind.rook, PieceKind.bishop, PieceKind.knight];
  static const defaultChoice = PieceKind.queen;

  /// Keeps the tiles phone-sized on tablets.
  static const maxWidth = 360.0;

  @override
  Widget build(BuildContext context) {
    final picker = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const SizedBox(width: AppSpacing.minTouchTarget),
            Expanded(
              child: Text(
                'Choose a piece',
                textAlign: TextAlign.center,
                style: AppTextStyles.status.copyWith(color: AppColors.lime),
              ),
            ),
            SizedBox(
              width: AppSpacing.minTouchTarget,
              child: onCancel == null
                  ? null
                  : IconButton(
                      tooltip: 'Cancel promotion',
                      color: AppColors.textSecondary,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: onCancel,
                    ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            for (final kind in choices) ...[
              if (kind != choices.first) const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _Choice(piece: Piece(side, kind), pieceSet: pieceSet, onTap: () => onSelected(kind)),
              ),
            ],
          ],
        ),
      ],
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: picker,
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.piece, required this.pieceSet, required this.onTap});

  final Piece piece;
  final String pieceSet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDefault = piece.kind == PromotionPicker.defaultChoice;
    return Semantics(
      button: true,
      label: 'Promote to ${piece.kind.label}${isDefault ? ', default' : ''}',
      excludeSemantics: true,
      child: Material(
        color: AppColors.deepPurple,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: isDefault ? AppColors.lime : AppColors.outline, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('promote-${piece.kind.name}'),
          onTap: onTap,
          child: AspectRatio(
            aspectRatio: 1,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: PieceView(piece: piece, size: 64, set: pieceSet),
            ),
          ),
        ),
      ),
    );
  }
}
