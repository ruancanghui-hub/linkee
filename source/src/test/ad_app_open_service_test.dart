import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/ads/ad_config.dart';
import 'package:lianji/core/ads/app_open_frequency_policy.dart';

void main() {
  group('AppOpenFrequencyPolicy', () {
    const policy = AppOpenFrequencyPolicy();

    test('allows show when never shown and daily count is zero', () {
      final now = DateTime(2026, 6, 13, 12);

      expect(
        policy.canShow(
          now: now,
          lastShownAt: null,
          dailyCount: 0,
          dailyDate: null,
        ),
        isTrue,
      );
    });

    test('respects 6h interval from AdConfig', () {
      final now = DateTime(2026, 6, 13, 12);
      final tooSoon = now.subtract(const Duration(hours: 5, minutes: 59));
      final exactlySixHours = now.subtract(AdConfig.appOpenMinInterval);

      expect(
        policy.canShow(
          now: now,
          lastShownAt: tooSoon,
          dailyCount: 0,
          dailyDate: policy.dateKey(now),
        ),
        isFalse,
      );
      expect(
        policy.canShow(
          now: now,
          lastShownAt: exactlySixHours,
          dailyCount: 0,
          dailyDate: policy.dateKey(now),
        ),
        isTrue,
      );
    });

    test('daily cap 8 blocks further shows on same day', () {
      final now = DateTime(2026, 6, 13, 12);
      final today = policy.dateKey(now);

      expect(
        policy.canShow(
          now: now,
          lastShownAt: null,
          dailyCount: 7,
          dailyDate: today,
        ),
        isTrue,
      );
      expect(
        policy.canShow(
          now: now,
          lastShownAt: null,
          dailyCount: 8,
          dailyDate: today,
        ),
        isFalse,
      );
    });

    test('resets daily count when date changes', () {
      final now = DateTime(2026, 6, 13, 12);

      expect(
        policy.canShow(
          now: now,
          lastShownAt: null,
          dailyCount: 8,
          dailyDate: '2026-06-12',
        ),
        isTrue,
      );
      expect(
        policy.effectiveDailyCount(
          dailyCount: 8,
          dailyDate: '2026-06-12',
          now: now,
        ),
        0,
      );
    });
  });
}
