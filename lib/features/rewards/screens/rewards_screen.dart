import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/services/ads_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_dialogs.dart';
import '../../../shared/widgets/app_screen.dart';
import '../../../shared/widgets/pill_button.dart';
import '../providers/reward_providers.dart';

class RewardsScreen extends ConsumerStatefulWidget {
  const RewardsScreen({super.key});

  @override
  ConsumerState<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends ConsumerState<RewardsScreen> {
  bool _loadingAd = false;

  Future<void> _watchAd() async {
    if (_loadingAd) return;
    setState(() => _loadingAd = true);
    try {
      final result = await ref.read(rewardedAdsProvider).showRewarded();
      if (!mounted) return;
      switch (result) {
        case RewardedAdResult.earned:
          await ref
              .read(rewardBalanceProvider.notifier)
              .addRewards(RewardNotifier.rewardedAdCoins);
          if (mounted) showAppMessage(context, 'You earned 10 coins!');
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
      if (mounted) {
        showAppMessage(
          context,
          'The ad could not be loaded. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingAd = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final balance = ref.watch(rewardBalanceProvider);
    return AppScreen(
      title: 'My Rewards',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              border: Border.all(color: AppColors.outline),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.monetization_on_rounded,
                  color: AppColors.lime,
                  size: 56,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Current Balance',
                  style: AppTextStyles.sectionLabel.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '$balance Coins',
                  key: const ValueKey('reward-balance'),
                  style: AppTextStyles.screenTitle.copyWith(
                    color: AppColors.lime,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          PillButton(
            label: _loadingAd ? 'Loading ad…' : 'Watch Ad & Earn 10 Coins',
            icon: _loadingAd
                ? Icons.hourglass_top_rounded
                : Icons.play_circle_outline_rounded,
            tone: ButtonTone.primary,
            onPressed: _loadingAd ? null : _watchAd,
          ),
          if (_loadingAd) ...[
            const SizedBox(height: AppSpacing.sm),
            const LinearProgressIndicator(minHeight: 3),
          ],
          const SizedBox(height: AppSpacing.xl),
          PillButton(
            label: 'Back',
            tone: ButtonTone.secondary,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}
