import 'package:chess_game/features/rewards/data/reward_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'initializes a new reward account with 100 coins exactly once',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final repository = RewardRepository(preferences);

      await repository.initializeRewards();
      expect(repository.getRewardBalance(), BigInt.from(100));
      await repository.addRewards(BigInt.from(20));
      await repository.initializeRewards();

      expect(repository.getRewardBalance(), BigInt.from(120));
    },
  );

  test('balance and initialization survive a repository reload', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final first = RewardRepository(preferences);
    await first.initializeRewards();
    await first.addRewards(BigInt.from(30));

    final afterRestart = RewardRepository(
      await SharedPreferences.getInstance(),
    );
    await afterRestart.initializeRewards();
    expect(afterRestart.getRewardBalance(), BigInt.from(130));
  });

  test(
    'deductions are serialized and can never make balance negative',
    () async {
      SharedPreferences.setMockInitialValues({
        'rewards.initialized': true,
        'rewards.balance': '10',
      });
      final repository = RewardRepository(
        await SharedPreferences.getInstance(),
      );

      final results = await Future.wait([
        repository.deductRewards(BigInt.from(10)),
        repository.deductRewards(BigInt.from(10)),
      ]);

      expect(results.whereType<BigInt>(), [BigInt.zero]);
      expect(repository.getRewardBalance(), BigInt.zero);
    },
  );

  test('supports balances beyond signed 64-bit storage', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = RewardRepository(await SharedPreferences.getInstance());
    await repository.initializeRewards();
    await repository.addRewards(BigInt.parse('9223372036854775808'));

    expect(repository.getRewardBalance(), BigInt.parse('9223372036854775908'));
  });
}
