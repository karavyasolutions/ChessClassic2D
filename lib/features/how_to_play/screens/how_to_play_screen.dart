import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../chess/models/piece.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/board/piece_view.dart';
import '../../../shared/widgets/pill_button.dart';
import '../../settings/providers/settings_providers.dart';

/// Screen 14: how each piece moves.
///
/// Shown automatically on first launch ([firstLaunch]); "Got it" then marks
/// the tutorial as seen and opens Home. Phase 6 adds animated move demos.
class HowToPlayScreen extends ConsumerWidget {
  const HowToPlayScreen({super.key, this.firstLaunch = false});

  final bool firstLaunch;

  static const _rules = [
    (PieceKind.pawn, 'Pawn', 'Moves forward 1 square (2 on its first move). Captures diagonally.'),
    (PieceKind.knight, 'Knight', 'Moves in an L-shape and can jump over other pieces.'),
    (PieceKind.bishop, 'Bishop', 'Moves any distance diagonally.'),
    (PieceKind.rook, 'Rook', 'Moves any distance in straight lines: across or up and down.'),
    (PieceKind.queen, 'Queen', 'Moves any distance in any straight direction.'),
    (PieceKind.king, 'King', 'Moves one square in any direction. Keep it safe!'),
  ];

  Future<void> _done(BuildContext context, WidgetRef ref) async {
    if (firstLaunch) {
      await ref.read(settingsProvider.notifier).update((s) => s.copyWith(hasSeenTutorial: true));
      if (context.mounted) context.go(Routes.home);
    } else {
      context.canPop() ? context.pop() : context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: !firstLaunch,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _done(context, ref);
      },
      child: AppScreen(
        title: 'HOW TO PLAY',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (firstLaunch)
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.md),
                child: Text(
                  'Welcome! Here is how each piece moves.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body,
                ),
              ),
            for (final (kind, name, rule) in _rules)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm + 2),
                  child: Row(
                    children: [
                      PieceView(piece: Piece(Side.white, kind), size: 40),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(text: '$name: ', style: const TextStyle(fontWeight: FontWeight.w800)),
                            TextSpan(text: rule),
                          ]),
                          style: AppTextStyles.body,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Check: the king is attacked. Checkmate: it cannot escape — game over.',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: AppSpacing.lg),
            PillButton(label: 'Got it', tone: ButtonTone.primary, onPressed: () => _done(context, ref)),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => context.push(Routes.puzzles),
              child: const Text(
                'Practise with puzzles',
                style: TextStyle(color: AppColors.cyan, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}
