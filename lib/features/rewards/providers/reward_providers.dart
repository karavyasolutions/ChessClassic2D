import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/ads_service.dart';
import '../../../features/settings/providers/settings_providers.dart';
import '../data/reward_repository.dart';

final rewardRepositoryProvider = Provider<RewardRepository>(
  (ref) => RewardRepository(ref.watch(sharedPreferencesProvider)),
);

final rewardBalanceProvider = NotifierProvider<RewardNotifier, BigInt>(
  RewardNotifier.new,
);
final rewardedAdsProvider = Provider<RewardedAds>((ref) => AdsService.instance);

class RewardNotifier extends Notifier<BigInt> {
  static final hintCost = BigInt.from(10);
  static final rewardedAdCoins = BigInt.from(10);

  bool _mutationPending = false;

  @override
  BigInt build() => ref.watch(rewardRepositoryProvider).getRewardBalance();

  bool canAffordHint() => state >= hintCost && !_mutationPending;

  Future<BigInt> addRewards(BigInt amount) async {
    final balance = await ref.read(rewardRepositoryProvider).addRewards(amount);
    if (ref.mounted) state = balance;
    return balance;
  }

  Future<bool> deductRewards(BigInt amount) async {
    if (_mutationPending) return false;
    _mutationPending = true;
    try {
      final balance = await ref
          .read(rewardRepositoryProvider)
          .deductRewards(amount);
      if (balance == null) return false;
      if (ref.mounted) state = balance;
      return true;
    } finally {
      _mutationPending = false;
    }
  }
}
