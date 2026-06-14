import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'ad_region_service.dart';
import 'ad_request_factory.dart';
import 'chain_quota_service.dart';

/// Loads and shows rewarded ads; grants chain quota on full watch.
class AdRewardedService {
  AdRewardedService({AdRegionService? regionService})
      : _regionService = regionService ?? AdRegionService();

  final AdRegionService _regionService;

  RewardedAd? _loadedAd;
  bool _isShowing = false;

  Future<void> preload() async {
    try {
      if (_loadedAd != null || _isShowing) return;
      await _loadAd();
    } catch (_) {
      // Silent failure — quota flow must not block.
    }
  }

  /// Returns true when VIP, or when user earned and bonus was granted.
  Future<bool> showAndGrant(
    ChainQuotaService quota, {
    required bool isVip,
  }) async {
    try {
      if (isVip) return true;
      if (!await _regionService.isAdsAllowed(isVip: isVip)) return false;
      if (_isShowing) return false;

      if (_loadedAd == null) {
        final loaded = await _loadAd();
        if (!loaded) return false;
      }

      final ad = _loadedAd;
      if (ad == null) return false;

      _isShowing = true;
      _loadedAd = null;

      final completer = Completer<bool>();
      Completer<bool>? grantCompleter;

      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (dismissedAd) {
          dismissedAd.dispose();
          _isShowing = false;
          if (grantCompleter != null) {
            grantCompleter!.future.then((granted) {
              if (!completer.isCompleted) completer.complete(granted);
            });
          } else if (!completer.isCompleted) {
            completer.complete(false);
          }
          unawaited(preload());
        },
        onAdFailedToShowFullScreenContent: (failedAd, error) {
          failedAd.dispose();
          _isShowing = false;
          if (!completer.isCompleted) completer.complete(false);
          unawaited(preload());
        },
      );

      await ad.show(
        onUserEarnedReward: (_, _) {
          grantCompleter = Completer<bool>();
          quota.grantRewardBonus().then((granted) {
            if (!grantCompleter!.isCompleted) {
              grantCompleter!.complete(granted);
            }
          });
        },
      );

      return completer.future;
    } catch (_) {
      _isShowing = false;
      return false;
    }
  }

  Future<bool> _loadAd() async {
    if (_loadedAd != null) return true;

    final completer = Completer<bool>();
    RewardedAd.load(
      adUnitId: AdConfig.rewardedUnitId(),
      request: createAdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loadedAd = ad;
          if (!completer.isCompleted) completer.complete(true);
        },
        onAdFailedToLoad: (error) {
          if (!completer.isCompleted) completer.complete(false);
        },
      ),
    );
    return completer.future;
  }
}
