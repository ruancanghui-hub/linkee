import 'ad_config.dart';

/// Pure Dart frequency rules for App Open ads (unit-testable).
class AppOpenFrequencyPolicy {
  const AppOpenFrequencyPolicy({
    this.minInterval = AdConfig.appOpenMinInterval,
    this.dailyCap = AdConfig.appOpenDailyCap,
  });

  final Duration minInterval;
  final int dailyCap;

  String dateKey(DateTime dateTime) {
    final month = dateTime.month.toString().padLeft(2, '0');
    final day = dateTime.day.toString().padLeft(2, '0');
    return '${dateTime.year}-$month-$day';
  }

  int effectiveDailyCount({
    required int dailyCount,
    required String? dailyDate,
    required DateTime now,
  }) {
    final today = dateKey(now);
    if (dailyDate == null || dailyDate.isEmpty || dailyDate != today) {
      return 0;
    }
    return dailyCount;
  }

  bool canShow({
    required DateTime now,
    DateTime? lastShownAt,
    required int dailyCount,
    required String? dailyDate,
  }) {
    final count = effectiveDailyCount(
      dailyCount: dailyCount,
      dailyDate: dailyDate,
      now: now,
    );
    if (count >= dailyCap) return false;

    if (lastShownAt != null && now.difference(lastShownAt) < minInterval) {
      return false;
    }

    return true;
  }
}
