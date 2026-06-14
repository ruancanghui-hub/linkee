import '../../shared/utils/sp_utils.dart';

/// 免费用户链路配额（激励视频奖励 + VIP 绕过）。
class ChainQuotaService {
  static const int baseChainLimit = 5;
  static const int maxTotalChains = 10;
  static const int maxBonusChains = 5;
  static const String _storageKey = 'chain_quota_bonus';
  static const int _vipUnlimitedLimit = 1 << 30;

  ChainQuotaService._({
    required int bonusEarned,
    required bool persist,
  })  : _bonusEarned = bonusEarned.clamp(0, maxBonusChains),
        _persist = persist;

  final bool _persist;
  int _bonusEarned;

  /// 测试用内存实例，不读写 [SpUtils]。
  factory ChainQuotaService.inMemory({int bonusEarned = 0}) {
    return ChainQuotaService._(
      bonusEarned: bonusEarned,
      persist: false,
    );
  }

  /// 从本地存储加载（需在 [SpUtils.getInstance] 之后调用）。
  static Future<ChainQuotaService> load() async {
    final stored = SpUtils.getInt(_storageKey, defValue: 0) ?? 0;
    return ChainQuotaService._(
      bonusEarned: stored,
      persist: true,
    );
  }

  int get bonusEarned => _bonusEarned;

  bool get canEarnMoreBonus => _bonusEarned < maxBonusChains;

  int effectiveLimit({required bool isVip}) {
    if (isVip) return _vipUnlimitedLimit;
    final limit = baseChainLimit + _bonusEarned;
    return limit > maxTotalChains ? maxTotalChains : limit;
  }

  bool canCreateChain({required int currentCount, required bool isVip}) {
    return currentCount < effectiveLimit(isVip: isVip);
  }

  /// 激励视频完整观看后发放 +1 链路额度；已达上限返回 false。
  Future<bool> grantRewardBonus() async {
    if (!canEarnMoreBonus) return false;
    _bonusEarned++;
    if (_persist) {
      await SpUtils.putInt(_storageKey, _bonusEarned);
    }
    return true;
  }
}
