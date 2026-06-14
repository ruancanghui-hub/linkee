import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/ads/ad_region_service.dart';
import '../../core/ads/ad_rewarded_service.dart';
import '../../core/ads/chain_quota_service.dart';
import '../../core/ads/vip_status_resolver.dart';
import '../../shared/theme/lianji_tokens.dart';
import '../../shared/utils/my_utils.dart';

/// 链路配额用尽时的 BottomSheet（激励视频 +1 或提示上限）。
class ChainQuotaSheet {
  ChainQuotaSheet._();

  static Future<bool> show(
    BuildContext context, {
    required int currentCount,
  }) async {
    final quota = Get.find<ChainQuotaService>();
    final region = Get.find<AdRegionService>();
    final isVip = resolveIsVip();
    final adsAllowed = await region.isAdsAllowed(isVip: isVip);
    if (!context.mounted) return false;
    final effectiveLimit = quota.effectiveLimit(isVip: isVip);

    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _ChainQuotaSheetBody(
        currentCount: currentCount,
        effectiveLimit: effectiveLimit,
        canEarnMoreBonus: quota.canEarnMoreBonus,
        adsAllowed: adsAllowed,
      ),
    );
    return result ?? false;
  }
}

class _ChainQuotaSheetBody extends StatefulWidget {
  const _ChainQuotaSheetBody({
    required this.currentCount,
    required this.effectiveLimit,
    required this.canEarnMoreBonus,
    required this.adsAllowed,
  });

  final int currentCount;
  final int effectiveLimit;
  final bool canEarnMoreBonus;
  final bool adsAllowed;

  @override
  State<_ChainQuotaSheetBody> createState() => _ChainQuotaSheetBodyState();
}

class _ChainQuotaSheetBodyState extends State<_ChainQuotaSheetBody> {
  bool _loading = false;

  bool get _atMaxLimit =>
      widget.effectiveLimit >= ChainQuotaService.maxTotalChains;

  String get _statusMessage {
    if (!widget.adsAllowed) {
      return '已达免费上限，请删除旧链路或等待 VIP';
    }
    if (!widget.canEarnMoreBonus || _atMaxLimit) {
      return '已达免费上限（${ChainQuotaService.maxTotalChains} 条），请删除旧链路或等待 VIP';
    }
    return '观看完整视频后可 +1 条链路额度';
  }

  Future<void> _watchAd() async {
    if (_loading || !widget.adsAllowed || !widget.canEarnMoreBonus) return;

    setState(() => _loading = true);
    final quota = Get.find<ChainQuotaService>();
    final rewarded = Get.find<AdRewardedService>();
    final granted = await rewarded.showAndGrant(quota, isVip: resolveIsVip());

    if (!mounted) return;
    setState(() => _loading = false);

    if (granted) {
      Navigator.of(context).pop(true);
    } else {
      MyUtils.showToast('广告暂不可用，请稍后再试', context: context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showAdButton = widget.adsAllowed && widget.canEarnMoreBonus;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '免费版链路额度',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: LianjiTokens.ink,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '当前已用 ${widget.currentCount} / ${widget.effectiveLimit} 条',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: LianjiTokens.muted,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: LianjiTokens.pinkSoft,
              borderRadius: BorderRadius.circular(LianjiTokens.radiusSm),
              border: Border.all(
                color: LianjiTokens.stroke,
              ),
            ),
            child: Text(
              _statusMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: LianjiTokens.ink,
              ),
            ),
          ),
          if (showAdButton) ...[
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading ? null : _watchAd,
                style: FilledButton.styleFrom(
                  backgroundColor: LianjiTokens.pinkDeep,
                  disabledBackgroundColor:
                      LianjiTokens.pinkDeep.withValues(alpha: 0.45),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('观看短视频，+1 条额度'),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _loading ? null : () => Navigator.of(context).pop(false),
              style: TextButton.styleFrom(
                foregroundColor: LianjiTokens.muted,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text('取消'),
            ),
          ),
        ],
      ),
    );
  }
}
