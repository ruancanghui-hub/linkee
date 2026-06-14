import 'package:flutter/foundation.dart';

import '../config/env_config.dart';

/// AdMob unit IDs, frequency caps, and debug test ID resolution.
class AdConfig {
  AdConfig._();

  static const appOpenMinInterval = Duration(hours: 6);
  static const appOpenDailyCap = 8;
  static const appOpenLoadTimeout = Duration(seconds: 2);

  static String appOpenUnitId() {
    if (kDebugMode) {
      return defaultTargetPlatform == TargetPlatform.iOS
          ? EnvConfig.testAppOpenIos
          : EnvConfig.testAppOpenAndroid;
    }
    return EnvConfig.admobAppOpenUnitId;
  }

  static String rewardedUnitId() {
    if (kDebugMode && EnvConfig.admobRewardedUnitId.isEmpty) {
      return defaultTargetPlatform == TargetPlatform.iOS
          ? EnvConfig.testRewardedIos
          : EnvConfig.testRewardedAndroid;
    }
    return EnvConfig.admobRewardedUnitId;
  }
}
