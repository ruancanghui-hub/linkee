import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../shared/utils/sp_utils.dart';
import 'ad_config.dart';
import 'ad_region_service.dart';
import 'ad_request_factory.dart';
import 'app_open_frequency_policy.dart';

/// Loads and shows App Open ads with local frequency caps.
class AdAppOpenService {
  static const lastShownKey = 'last_app_open_ad_at';
  static const dailyCountKey = 'app_open_ad_daily_count';
  static const dailyDateKey = 'app_open_ad_daily_date';

  AdAppOpenService({
    AdRegionService? regionService,
    AppOpenFrequencyPolicy? frequencyPolicy,
  })  : _regionService = regionService ?? AdRegionService(),
        _policy = frequencyPolicy ?? const AppOpenFrequencyPolicy();

  final AdRegionService _regionService;
  final AppOpenFrequencyPolicy _policy;

  AppOpenAd? _loadedAd;
  bool _isShowing = false;

  Future<void> preload() async {
    try {
      if (_loadedAd != null || _isShowing) return;
      await _loadAd();
    } catch (_) {
      // Silent failure — splash flow must not block.
    }
  }

  Future<bool> showIfAvailable({required bool isVip}) async {
    try {
      if (_isShowing) return false;
      if (!await _regionService.isAdsAllowed(isVip: isVip)) return false;
      if (!_canShowByPolicy()) return false;

      if (_loadedAd == null) {
        final loaded = await _loadAd().timeout(AdConfig.appOpenLoadTimeout);
        if (!loaded) return false;
      }

      final ad = _loadedAd;
      if (ad == null) return false;

      _isShowing = true;
      _loadedAd = null;

      final completer = Completer<bool>();
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (dismissedAd) {
          dismissedAd.dispose();
          _isShowing = false;
          unawaited(_recordShown());
          if (!completer.isCompleted) completer.complete(true);
          unawaited(preload());
        },
        onAdFailedToShowFullScreenContent: (failedAd, error) {
          failedAd.dispose();
          _isShowing = false;
          if (!completer.isCompleted) completer.complete(false);
          unawaited(preload());
        },
      );

      await ad.show();
      return completer.future;
    } catch (_) {
      _isShowing = false;
      return false;
    }
  }

  bool _canShowByPolicy() {
    final now = DateTime.now();
    final lastMillis = SpUtils.getInt(lastShownKey, defValue: 0) ?? 0;
    final lastShownAt =
        lastMillis > 0 ? DateTime.fromMillisecondsSinceEpoch(lastMillis) : null;
    final dailyCount = SpUtils.getInt(dailyCountKey, defValue: 0) ?? 0;
    final dailyDate = SpUtils.getString(dailyDateKey);

    return _policy.canShow(
      now: now,
      lastShownAt: lastShownAt,
      dailyCount: dailyCount,
      dailyDate: dailyDate,
    );
  }

  Future<void> _recordShown() async {
    final now = DateTime.now();
    final todayKey = _policy.dateKey(now);
    final storedDate = SpUtils.getString(dailyDateKey);
    final currentCount = SpUtils.getInt(dailyCountKey, defValue: 0) ?? 0;
    final newCount = storedDate == todayKey ? currentCount + 1 : 1;

    await SpUtils.putInt(lastShownKey, now.millisecondsSinceEpoch);
    await SpUtils.putInt(dailyCountKey, newCount);
    await SpUtils.putString(dailyDateKey, todayKey);
  }

  Future<bool> _loadAd() async {
    if (_loadedAd != null) return true;

    final completer = Completer<bool>();
    AppOpenAd.load(
      adUnitId: AdConfig.appOpenUnitId(),
      request: createAdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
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
