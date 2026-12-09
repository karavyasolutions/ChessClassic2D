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
import '../piece_demos.dart';
import '../widgets/piece_demo_board.dart';

/// Screen 14: how each piece moves, with an animated board for each piece.
///
/// Shown automatically on first launch ([firstLaunch]); "Got it" then marks
/// the tutorial as seen and opens Home.
class HowToPlayScreen extends ConsumerStatefulWidget {
  const HowToPlayScreen({super.key, this.firstLaunch = false});

  final bool firstLaunch;

  static const specialRules = [
    ('Check and checkmate',
        'A king that is attacked is in check, and you must get it out of check. If you can\'t, it\'s checkmate and the game is over.'),
    ('Castling',
        'Once per game, the king moves two squares towards a rook and the rook jumps over it. Neither may have moved, and the king may not be in, pass through or land in check.'),
    ('Promotion', 'A pawn that reaches the far side becomes a queen, rook, bishop or knight. You choose.'),
    ('En passant',
        'If a pawn moves two squares and lands beside your pawn, your pawn may capture it as if it had moved one square. Only on the very next move.'),
    ('Draws', 'Stalemate (no legal move but not in check), the same position three times, 50 moves without a capture or pawn move, or too few pieces to checkmate.'),
  ];

  @override
  ConsumerState<HowToPlayScreen> createState() => _HowToPlayScreenState();
}

class _HowToPlayScreenState extends ConsumerState<HowToPlayScreen> {
  int _selected = 0;

  Future<void> _done() async {
    if (widget.firstLaunch) {
      await ref.read(settingsProvider.notifier).update((s) => s.copyWith(hasSeenTutorial: true));
      if (mounted) context.go(Routes.home);
    } else {
      context.canPop() ? context.pop() : context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final demo = pieceDemos[_selected];
    final theme = ref.watch(settingsProvider.select((s) => s.boardTheme));
    final boardSize = MediaQuery.sizeOf(context).height < 700 ? 200.0 : 260.0;

    return PopScope(
      canPop: !widget.firstLaunch,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _done();
      },
      child: AppScreen(
        title: 'How to Play',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.firstLaunch)
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.md),
                child: Text(
                  'Welcome! Here is how each piece moves.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body,
                ),
              ),
            Row(
              children: [
                for (final (i, d) in pieceDemos.indexed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _PieceTab(
                        key: ValueKey('demo-${d.kind.name}'),
                        demo: d,
                        selected: i == _selected,
                        onTap: () => setState(() => _selected = i),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Center(
              child: SizedBox.square(
                dimension: boardSize,
                // A new key restarts the demo when another piece is chosen.
                child: PieceDemoBoard(key: ValueKey(demo.kind), demo: demo, theme: theme),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text('Tap the board to see the next move.', textAlign: TextAlign.center, style: AppTextStyles.caption),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: '${demo.name}: ', style: const TextStyle(fontWeight: FontWeight.w800)),
                  TextSpan(text: demo.rule),
                ]),
                key: const ValueKey('demo-rule'),
                style: AppTextStyles.body,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('SPECIAL RULES', style: AppTextStyles.overline),
            const SizedBox(height: AppSpacing.sm),
            for (final (title, text) in HowToPlayScreen.specialRules)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm + 2),
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '$title: ', style: const TextStyle(fontWeight: FontWeight.w800)),
                      TextSpan(text: text),
                    ]),
                    style: AppTextStyles.body.copyWith(fontSize: 14),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            PillButton(label: 'Got it', tone: ButtonTone.primary, onPressed: _done),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}

/// One piece in the selector row; the chosen one is outlined in lime.
class _PieceTab extends StatelessWidget {
  const _PieceTab({super.key, required this.demo, required this.selected, required this.onTap});

  final PieceDemo demo;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: demo.name,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.surfaceStrong : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? AppColors.lime : AppColors.outline, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (context, c) => Center(
                  child: PieceView(piece: Piece(Side.white, demo.kind), size: c.maxWidth * 0.8),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
