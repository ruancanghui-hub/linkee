import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/ads/chain_quota_service.dart';

void main() {
  group('ChainQuotaService', () {
    test('free user base limit is 5', () {
      final service = ChainQuotaService.inMemory();

      expect(service.effectiveLimit(isVip: false), 5);
      expect(service.bonusEarned, 0);
      expect(service.canEarnMoreBonus, isTrue);
    });

    test('bonus increases limit up to 10', () {
      final service = ChainQuotaService.inMemory(bonusEarned: 3);

      expect(service.effectiveLimit(isVip: false), 8);

      final maxed = ChainQuotaService.inMemory(bonusEarned: 5);
      expect(maxed.effectiveLimit(isVip: false), 10);
      expect(maxed.canEarnMoreBonus, isFalse);
    });

    test('vip has unlimited', () {
      final service = ChainQuotaService.inMemory(bonusEarned: 5);

      expect(
        service.effectiveLimit(isVip: true),
        greaterThan(ChainQuotaService.maxTotalChains),
      );
      expect(
        service.canCreateChain(currentCount: 999, isVip: true),
        isTrue,
      );
    });

    test('canCreate when under limit', () {
      final service = ChainQuotaService.inMemory();

      expect(service.canCreateChain(currentCount: 4, isVip: false), isTrue);
      expect(service.canCreateChain(currentCount: 5, isVip: false), isFalse);
    });

    test('grantRewardBonus increments bonus up to max', () async {
      final service = ChainQuotaService.inMemory(bonusEarned: 4);

      expect(await service.grantRewardBonus(), isTrue);
      expect(service.bonusEarned, 5);
      expect(service.effectiveLimit(isVip: false), 10);
      expect(await service.grantRewardBonus(), isFalse);
      expect(service.bonusEarned, 5);
    });
  });
}
