import 'dart:convert';

import '../../shared/utils/sp_utils.dart';

/// 每日签到状态（本地 SpUtils，与学习 Session 独立）
class CheckInState {
  const CheckInState({
    required this.checkedInToday,
    required this.streakDays,
    required this.totalDays,
    required this.last7Days,
  });

  final bool checkedInToday;
  final int streakDays;
  final int totalDays;
  final List<bool> last7Days;
}

/// 签到打卡服务
class CheckInService {
  static const _keyDates = 'lianji_check_in_dates';

  CheckInState _state = const CheckInState(
    checkedInToday: false,
    streakDays: 0,
    totalDays: 0,
    last7Days: [false, false, false, false, false, false, false],
  );

  CheckInState get state => _state;

  Future<CheckInState> load() async {
    final dates = _readDates();
    _state = _buildState(dates);
    return _state;
  }

  /// 今日签到；已签到返回 false
  Future<bool> checkInToday() async {
    final dates = _readDates();
    final today = _dayKey(DateTime.now());
    if (dates.contains(today)) return false;
    dates.add(today);
    final sorted = dates.toList()..sort();
    await _writeDates(sorted.toSet());
    _state = _buildState(dates);
    return true;
  }

  Set<String> _readDates() {
    final raw = SpUtils.getString(_keyDates);
    if (raw == null || raw.isEmpty) return {};
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => e.toString()).toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeDates(Set<String> dates) async {
    final sorted = dates.toList()..sort();
    await SpUtils.putString(_keyDates, jsonEncode(sorted));
  }

  CheckInState _buildState(Set<String> dates) {
    final today = _dayKey(DateTime.now());
    final checkedToday = dates.contains(today);

    final last7 = List<bool>.filled(7, false);
    final now = DateTime.now();
    for (var i = 0; i < 7; i++) {
      final d = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6 - i));
      last7[i] = dates.contains(_dayKey(d));
    }

    return CheckInState(
      checkedInToday: checkedToday,
      streakDays: _computeStreak(dates),
      totalDays: dates.length,
      last7Days: last7,
    );
  }

  int _computeStreak(Set<String> dates) {
    if (dates.isEmpty) return 0;
    var streak = 0;
    var cursor = DateTime.now();
    final today = DateTime(cursor.year, cursor.month, cursor.day);

    if (!dates.contains(_dayKey(today))) {
      cursor = today.subtract(const Duration(days: 1));
    } else {
      cursor = today;
    }

    while (dates.contains(_dayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
