import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../chess/models/piece.dart';
import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/board/board_illustration.dart';
import '../../../shared/widgets/feedback_states.dart';
import '../../../shared/widgets/pill_button.dart';
import '../../../shared/widgets/aurora_background.dart';
import '../../settings/providers/settings_providers.dart';
import '../app_startup.dart';

/// Screen 1: logo, board illustration, loading indicator.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  static const _art = [
    IllustrationPiece(Piece(Side.white, PieceKind.king), Alignment(0.05, -0.15), 0.62),
    IllustrationPiece(Piece(Side.black, PieceKind.knight), Alignment(-0.78, 0.72), 0.3),
    IllustrationPiece(Piece(Side.white, PieceKind.queen), Alignment(0.62, 0.78), 0.28),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(appStartupProvider, (_, next) {
      final destination = next.value;
      if (destination == null) return;
      context.go(destination == StartupDestination.tutorial ? Routes.tutorial : Routes.home);
    });
    final startup = ref.watch(appStartupProvider);

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  children: [
                    const Spacer(),
                    const AppLogo(height: 72),
                    const Spacer(),
                    Flexible(
                      flex: 6,
                      child: FractionallySizedBox(
                        widthFactor: 0.8,
                        child: BoardIllustration(
                          theme: ref.watch(settingsProvider.select((s) => s.boardTheme)),
                          pieces: ref.watch(piecesReadyProvider).hasValue ? _art : const [],
                        ),
                      ),
                    ),
                    const Spacer(flex: 2),
                    SizedBox(
                      height: 120,
                      child: startup.hasError
                          ? _StartupError(onRetry: () => ref.invalidate(appStartupProvider))
                          : const AppLoadingIndicator(message: 'Loading...'),
                    ),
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

class _StartupError extends StatelessWidget {
  const _StartupError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Something went wrong while loading.', style: AppTextStyles.body.copyWith(color: AppColors.red)),
        const SizedBox(height: AppSpacing.md),
        PillButton(label: 'Try again', compact: true, onPressed: onRetry),
      ],
    );
  }
}
