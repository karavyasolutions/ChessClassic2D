import 'package:shared_preferences/shared_preferences.dart';

/// Local, durable storage for the player's coin balance.
class RewardRepository {
  RewardRepository(this._preferences);

  final SharedPreferences _preferences;

  static const _balanceKey = 'rewards.balance';
  static const _initializedKey = 'rewards.initialized';
  Future<void> _pendingWrite = Future<void>.value();

  BigInt getRewardBalance() {
    if (_preferences.getBool(_initializedKey) != true) return BigInt.from(100);
    return BigInt.tryParse(_preferences.getString(_balanceKey) ?? '') ??
        BigInt.from(_preferences.getInt(_balanceKey) ?? 0);
  }

  /// Grants the starter balance once, preserving every existing balance.
  Future<void> initializeRewards() => _serialize(_initializeIfNeeded);

  Future<void> _initializeIfNeeded() async {
    if (_preferences.getBool(_initializedKey) == true) return;
    // If the process stopped between saving the balance and its marker,
    // preserve the saved amount instead of granting the starter coins twice.
    if (!_preferences.containsKey(_balanceKey)) {
      await _preferences.setString(_balanceKey, '100');
    }
    await _preferences.setBool(_initializedKey, true);
  }

  Future<BigInt> addRewards(BigInt amount) {
    _validateAmount(amount);
    return _serialize(() async {
      await _initializeIfNeeded();
      final nextBalance = getRewardBalance() + amount;
      await _preferences.setString(_balanceKey, nextBalance.toString());
      return nextBalance;
    });
  }

  Future<BigInt?> deductRewards(BigInt amount) {
    _validateAmount(amount);
    return _serialize(() async {
      await _initializeIfNeeded();
      final balance = getRewardBalance();
      if (balance < amount) return null;
      final nextBalance = balance - amount;
      await _preferences.setString(_balanceKey, nextBalance.toString());
      return nextBalance;
    });
  }

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final result = _pendingWrite.then((_) => operation());
    _pendingWrite = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  void _validateAmount(BigInt amount) {
    if (amount <= BigInt.zero) {
      throw ArgumentError.value(amount, 'amount', 'Must be positive');
    }
  }
}
