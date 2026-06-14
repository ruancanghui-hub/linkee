import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../modules/ads/chain_quota_sheet.dart';
import 'chain_quota_service.dart';
import 'vip_status_resolver.dart';

/// Returns true when the user may create another chain (quota OK or earned bonus).
Future<bool> ensureCanCreateChain(
  BuildContext context, {
  required int currentCount,
}) async {
  final quota = Get.find<ChainQuotaService>();
  final isVip = resolveIsVip();
  if (quota.canCreateChain(currentCount: currentCount, isVip: isVip)) {
    return true;
  }
  return ChainQuotaSheet.show(context, currentCount: currentCount);
}
