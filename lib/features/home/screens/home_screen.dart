import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../chess/models/piece.dart';
import '../../../core/constants/game_options.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/theme/board_theme.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_dialogs.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/board/board_illustration.dart';
import '../../../shared/widgets/board/piece_view.dart';
import '../../../shared/widgets/menu_tile.dart';

/// Screen 2: main menu.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _art = [
    IllustrationPiece(Piece(Side.white, PieceKind.king), Alignment.center, 0.70),
    IllustrationPiece(Piece(Side.white, PieceKind.queen), Alignment(-0.9, 0.28), 0.40),
    IllustrationPiece(Piece(Side.black, PieceKind.knight), Alignment(0.9, 0.28), 0.40),
  ];

  Future<void> _confirmExit(BuildContext context) async {
    final exit = await showConfirmDialog(
      context,
      title: 'Exit Chess Classic 2D?',
      message: 'Do you want to close the app?',
      confirmLabel: 'Exit',
      destructive: true,
    );
    if (exit) await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    // Short phones: smaller art and gaps so everything fits without scrolling.
    final height = MediaQuery.sizeOf(context).height;
    final compact = height < 700;
    final artSize = compact ? 128.0 : (MediaQuery.sizeOf(context).shortestSide >= 600 ? 210.0 : 164.0);
    const gap = SizedBox(height: AppSpacing.sm + 4);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit(context);
      },
      child: AppScreen(
        centerVertically: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
            SizedBox(
              height: 88,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 10,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: 0.32,
                        child: PieceView(piece: const Piece(Side.white, PieceKind.queen), size: 82, set: BoardTheme.walnut.pieceSet),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: 0.32,
                        child: PieceView(piece: const Piece(Side.black, PieceKind.rook), size: 82, set: BoardTheme.walnut.pieceSet),
                      ),
                    ),
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.82, end: 1),
                    duration: const Duration(milliseconds: 850),
                    curve: Curves.easeOutBack,
                    builder: (context, value, child) => Opacity(
                      opacity: value.clamp(0, 1),
                      child: Transform.translate(
                        offset: Offset(0, (1 - value) * 14),
                        child: Transform.scale(scale: value, child: child),
                      ),
                    ),
                    child: const AppLogo(height: 48, useAsset: false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text('Play. Think. Win.', textAlign: TextAlign.center, style: AppTextStyles.caption),
            SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
            SizedBox(
              height: artSize + 20,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: 0.22,
                        child: PieceView(piece: const Piece(Side.black, PieceKind.bishop), size: 104, set: BoardTheme.walnut.pieceSet),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: 0.26,
                        child: PieceView(piece: const Piece(Side.white, PieceKind.rook), size: 104, set: BoardTheme.walnut.pieceSet),
                      ),
                    ),
                  ),
                  Transform.rotate(
                    angle: -0.08,
                    child: SizedBox(
                      width: artSize,
                      child: BoardIllustration(pieces: _art, floatPieces: true, theme: BoardTheme.walnut),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: compact ? AppSpacing.lg : AppSpacing.xl),
            MenuTile(
              large: true,
              title: 'Play Computer',
              subtitle: 'Four levels, Beginner to Hard',
              icon: Icons.smart_toy_rounded,
              gradient: null,
              surfaceColor: const Color(0xFF4B2815),
              accentColor: const Color(0xFFFFC85F),
              onTap: () => context.push(Routes.newGameFor(GameMode.computer.name)),
            ),
            gap,
            MenuTile(
              large: true,
              title: 'Two Players',
              subtitle: 'Pass and play on one phone',
              icon: Icons.people_alt_rounded,
              gradient: null,
              surfaceColor: const Color(0xFF3E2517),
              accentColor: const Color(0xFFE5AD53),
              onTap: () => context.push(Routes.newGameFor(GameMode.twoPlayers.name)),
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: MenuTile(
                    title: 'How to Play',
                    subtitle: 'Rules & moves',
                    icon: Icons.school_rounded,
                    surfaceColor: const Color(0xFF3C2416),
                    accentColor: const Color(0xFFE5AD53),
                    onTap: () => context.push(Routes.howToPlay),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm + 4),
                Expanded(
                  child: MenuTile(
                    title: 'Settings',
                    subtitle: 'Sound, board',
                    icon: Icons.tune_rounded,
                    surfaceColor: const Color(0xFF3C2416),
                    accentColor: const Color(0xFFD98549),
                    onTap: () => context.push(Routes.settings),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
