import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/feedback_states.dart';
import '../../../shared/widgets/pill_button.dart';
import '../../../shared/widgets/aurora_background.dart';
import '../app_startup.dart';

/// Screen 1: branded artwork and loading indicator.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(appStartupProvider, (_, next) {
      final destination = next.value;
      if (destination == null) return;
      context.go(destination == StartupDestination.tutorial ? Routes.tutorial : Routes.home);
    });
    final startup = ref.watch(appStartupProvider);
    final screenSize = MediaQuery.sizeOf(context);
    final logoSize = math
        .min(screenSize.width - AppSpacing.xl * 2, screenSize.height * 0.62)
        .clamp(220.0, 420.0)
        .toDouble();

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
                    Expanded(child: Center(child: AppLogo(height: logoSize))),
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
