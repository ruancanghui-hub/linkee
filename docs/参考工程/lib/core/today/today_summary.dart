import 'package:till365/core/date/day_calculator.dart';
import 'package:till365/infra/repositories/models/day_event.dart';

/// 今日摘要：仅 [DayEventType.countdown]，目标日在 [referenceDay, referenceDay+7]（含）本地日历日内。
/// [categoryId] 非 null 时仅保留该分类。
List<DayEvent> buildTodaySummary(
  List<DayEvent> all, {
  String? categoryId,
  DateTime? referenceDay,
}) {
  final ref = referenceDay ?? DateTime.now();
  var list = all.where((e) => e.type == DayEventType.countdown).toList();
  if (categoryId != null) {
    list = list.where((e) => e.category == categoryId).toList();
  }
  list = list.where((e) {
    final d = signedCalendarDaysUntilTarget(e.date, ref);
    return d >= 0 && d <= 7;
  }).toList();
  list.sort((a, b) {
    final pa = a.isPinned == true;
    final pb = b.isPinned == true;
    if (pa != pb) return pa ? -1 : 1;
    return signedCalendarDaysUntilTarget(
      a.date,
      ref,
    ).compareTo(signedCalendarDaysUntilTarget(b.date, ref));
  });
  return list;
}
