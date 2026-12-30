import 'package:clock/clock.dart';
import 'package:lianji/core/date/day_calculator.dart';
import 'package:lianji/infra/repositories/day_events_repository.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';
import 'package:lianji/shared/utils/sp_utils.dart';

/// 首页默认三条节日/倒数：下个周六、今年结束、Apple 成立日（已过天数）。
class BuiltinHolidayEventsService {
  BuiltinHolidayEventsService._();

  static const dismissedKey = 'builtin_holiday_events_dismissed_v1';

  static const nextSaturdayId = '00000000-0000-4000-8000-000000000001';
  static const yearEndId = '00000000-0000-4000-8000-000000000002';
  static const appleFoundedId = '00000000-0000-4000-8000-000000000003';

  static bool isBuiltinId(String id) =>
      id == nextSaturdayId || id == yearEndId || id == appleFoundedId;

  /// 用户删除内置事件后不再自动插入。
  static Future<void> recordDismiss(String id) async {
    if (!isBuiltinId(id)) return;
    await SpUtils.getInstance();
    final cur = SpUtils.getStringList(dismissedKey) ?? <String>[];
    if (cur.contains(id)) return;
    await SpUtils.putStringList(dismissedKey, [...cur, id]);
  }

  static Future<Set<String>> _dismissedIds() async {
    await SpUtils.getInstance();
    return (SpUtils.getStringList(dismissedKey) ?? const []).toSet();
  }

  static String _dateOnlyIso(DateTime d) =>
      DateTime(d.year, d.month, d.day).toIso8601String().split('T').first;

  /// 本地日历：即将到来的周六（若今天是周六则为今天）。
  static DateTime nextSaturdayLocal([DateTime? from]) {
    final n = from ?? clock.now();
    final day = DateTime(n.year, n.month, n.day);
    var ahead = DateTime.saturday - day.weekday;
    if (ahead < 0) ahead += 7;
    return day.add(Duration(days: ahead));
  }

  static DayEvent buildNextSaturday() {
    return DayEvent(
      id: nextSaturdayId,
      title: '距离星期六',
      date: _dateOnlyIso(nextSaturdayLocal()),
      category: DayEventCategory.life,
      type: DayEventType.countdown,
    );
  }

  /// 今年 12 月 31 日（「离一年结束」用公历年末）。
  static DayEvent buildYearEnd() {
    final now = clock.now();
    final end = DateTime(now.year, 12, 31);
    return DayEvent(
      id: yearEndId,
      title: '距离今年结束',
      date: _dateOnlyIso(end),
      category: DayEventCategory.life,
      type: DayEventType.countdown,
    );
  }

  /// Apple Computer 成立日（公历 1976-04-01），展示已过去天数。
  static DayEvent buildAppleFounded() {
    return DayEvent(
      id: appleFoundedId,
      title: 'Apple 成立日',
      date: _dateOnlyIso(DateTime(1976, 4, 1)),
      category: DayEventCategory.memorial,
      type: DayEventType.countup,
    );
  }

  static bool _needsUpdate(DayEvent old, DayEvent fresh) {
    return old.date != fresh.date ||
        old.title != fresh.title ||
        old.type != fresh.type ||
        old.category != fresh.category;
  }

  static DayEvent? _findById(List<DayEvent> list, String id) {
    for (final e in list) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// 插入或更新内置事件（周六、年末日期每次同步会刷新）。
  static Future<void> sync(DayEventsRepository repo) async {
    final dismissed = await _dismissedIds();
    var list = await repo.list();
    final targets = [
      buildNextSaturday(),
      buildYearEnd(),
      buildAppleFounded(),
    ];

    for (final e in targets) {
      if (dismissed.contains(e.id)) continue;
      final existing = _findById(list, e.id);
      if (existing == null) {
        final ins = await repo.insert(e);
        if (ins != null) {
          list = [...list, ins];
        }
      } else if (_needsUpdate(existing, e)) {
        final up = await repo.update(e);
        if (up != null) {
          list = [
            for (final x in list)
              if (x.id == e.id) up else x,
          ];
        }
      }
    }
  }
}
