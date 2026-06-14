import 'dart:ui';

/// Determines whether ads may be shown based on VIP status and locale region.
class AdRegionService {
  Future<bool> isAdsAllowed({required bool isVip}) async {
    if (isVip) return false;
    if (isChinaMainland()) return false;
    return true;
  }

  bool isChinaMainland() {
    final region =
        PlatformDispatcher.instance.locale.countryCode?.toUpperCase();
    return region == 'CN';
  }
}
