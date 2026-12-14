import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

enum RewardedAdResult { earned, skipped, unavailable, failed }

abstract interface class RewardedAds {
  Future<RewardedAdResult> showRewarded();
}

/// AdMob configuration and cached full-screen ads. Debug builds use Google's
/// sample ad units; release builds use the production units below (Android
/// IDs default to the "Chess Classic 2D" AdMob app; a dart-define overrides).
class AdsService implements RewardedAds {
  AdsService._();

  static final AdsService instance = AdsService._();

  static const _androidBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const _iosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const _androidInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const _iosInterstitial = 'ca-app-pub-3940256099942544/4411468910';
  static const _androidRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const _iosRewarded = 'ca-app-pub-3940256099942544/1712485313';

  static const _androidBannerRelease = String.fromEnvironment(
    'ADMOB_ANDROID_BANNER_ID',
    defaultValue: 'ca-app-pub-7687233197856980/8745123081',
  );
  static const _iosBannerRelease = String.fromEnvironment(
    'ADMOB_IOS_BANNER_ID',
  );
  static const _androidInterstitialRelease = String.fromEnvironment(
    'ADMOB_ANDROID_INTERSTITIAL_ID',
    defaultValue: 'ca-app-pub-7687233197856980/1421166837',
  );
  static const _iosInterstitialRelease = String.fromEnvironment(
    'ADMOB_IOS_INTERSTITIAL_ID',
  );
  static const _androidRewardedRelease = String.fromEnvironment(
    'ADMOB_ANDROID_REWARDED_ID',
    defaultValue: 'ca-app-pub-7687233197856980/8869566964',
  );
  static const _iosRewardedRelease = String.fromEnvironment(
    'ADMOB_IOS_REWARDED_ID',
  );

  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  Future<RewardedAd?>? _rewardedLoad;
  bool _showingRewarded = false;
  bool _initialized = false;
  bool _loadingInterstitial = false;

  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String? get bannerUnitId => !_initialized
      ? null
      : _unitId(
          androidTest: _androidBanner,
          iosTest: _iosBanner,
          androidRelease: _androidBannerRelease,
          iosRelease: _iosBannerRelease,
        );

  String? get _interstitialUnitId => _unitId(
    androidTest: _androidInterstitial,
    iosTest: _iosInterstitial,
    androidRelease: _androidInterstitialRelease,
    iosRelease: _iosInterstitialRelease,
  );

  String? get _rewardedUnitId => _unitId(
    androidTest: _androidRewarded,
    iosTest: _iosRewarded,
    androidRelease: _androidRewardedRelease,
    iosRelease: _iosRewardedRelease,
  );

  String? _unitId({
    required String androidTest,
    required String iosTest,
    required String androidRelease,
    required String iosRelease,
  }) {
    if (!supported) return null;
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    if (kReleaseMode) {
      final id = isIos ? iosRelease : androidRelease;
      return id.isEmpty ? null : id;
    }
    return isIos ? iosTest : androidTest;
  }

  Future<void> initialize() async {
    if (!supported || _initialized) return;
    await MobileAds.instance.initialize();
    _initialized = true;
    loadInterstitial();
    _loadRewarded();
  }

  /// Displays the cached test/production rewarded ad and reports a reward
  /// only when Google's user-earned-reward callback fired before dismissal.
  @override
  Future<RewardedAdResult> showRewarded() async {
    if (!_initialized || !supported || _showingRewarded) {
      return RewardedAdResult.unavailable;
    }
    final ad = await _loadRewarded();
    if (ad == null) return RewardedAdResult.unavailable;

    _rewarded = null;
    _showingRewarded = true;
    final result = Completer<RewardedAdResult>();
    var earned = false;
    var ended = false;

    void finish(RewardedAdResult outcome) {
      if (ended) return;
      ended = true;
      _showingRewarded = false;
      if (!result.isCompleted) result.complete(outcome);
      ad.dispose();
      _loadRewarded();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) =>
          finish(earned ? RewardedAdResult.earned : RewardedAdResult.skipped),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('Rewarded ad failed to show: $error');
        finish(RewardedAdResult.failed);
      },
    );
    try {
      ad.show(
        onUserEarnedReward: (_, _) {
          // A callback can be delivered more than once by an adapter; this
          // ad instance can produce at most one successful reward outcome.
          earned = true;
        },
      );
    } catch (error) {
      debugPrint('Rewarded ad failed to show: $error');
      finish(RewardedAdResult.failed);
    }
    return result.future;
  }

  Future<RewardedAd?> _loadRewarded() {
    if (!_initialized || _rewardedUnitId == null) return Future.value(null);
    if (_rewarded != null) return Future.value(_rewarded);
    final pending = _rewardedLoad;
    if (pending != null) return pending;

    final completer = Completer<RewardedAd?>();
    _rewardedLoad = completer.future;
    RewardedAd.load(
      adUnitId: _rewardedUnitId!,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          _rewardedLoad = null;
          completer.complete(ad);
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded ad failed to load: $error');
          _rewardedLoad = null;
          completer.complete(null);
        },
      ),
    );
    return completer.future;
  }

  void loadInterstitial() {
    final unitId = _interstitialUnitId;
    if (!_initialized ||
        unitId == null ||
        _loadingInterstitial ||
        _interstitial != null) {
      return;
    }
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: unitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          _interstitial = ad;
        },
        onAdFailedToLoad: (error) {
          _loadingInterstitial = false;
          debugPrint('Interstitial ad failed to load: $error');
        },
      ),
    );
  }

  Future<void> showInterstitial({required VoidCallback onComplete}) async {
    final ad = _interstitial;
    if (ad == null) {
      onComplete();
      loadInterstitial();
      return;
    }
    _interstitial = null;
    var completed = false;
    void finish() {
      if (completed) return;
      completed = true;
      onComplete();
      loadInterstitial();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        finish();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Interstitial ad failed to show: $error');
        ad.dispose();
        finish();
      },
    );
    ad.show();
  }
}
