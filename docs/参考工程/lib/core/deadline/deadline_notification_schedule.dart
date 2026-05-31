import 'package:till365/core/date/day_calculator.dart';
import 'package:till365/infra/repositories/models/day_event.dart';

/// 与 [NotificationService] 一致：slot 0 与历史单 id `eventId.hashCode & 0x7fffffff` 相同。
int notificationIdForEventSlot(String eventId, {required int slot}) {
  return (eventId.hashCode ^ (slot * 0x9e3779b9)) & 0x7fffffff;
}

/// 取消节奏通知时扫描的最大 slot（含单事件多火点）。
const int kMaxNotificationSlotsPerEvent = 8;

/// 解析 `reminderJson['rhythmFires']`，返回尚未过期、按 slot 索引的稳定触发时间（本地日历语义）。
///
/// [slot] 与 [rhythmFires] 列表下标一致，便于与 [notificationIdForEventSlot] 对齐。
List<({DateTime fire, int slot})> upcomingRhythmFires({
  required DayEvent event,
  required Map<String, dynamic> reminderJson,
  required DateTime now,
}) {
  final raw = reminderJson['rhythmFires'];
  if (raw is! List || raw.isEmpty) return [];
  if ((reminderJson['type'] as String? ?? 'single') != 'single') {
    return [];
  }
  if (event.type != DayEventType.countdown) return [];

  final target = DateTime.parse(event.date).toLocal();
  final baseDay = DateTime(target.year, target.month, target.day);
  final out = <({DateTime fire, int slot})>[];

  for (var i = 0; i < raw.length && i < kMaxNotificationSlotsPerEvent; i++) {
    final item = raw[i];
    if (item is! Map) continue;
    final m = Map<String, dynamic>.from(item);
    final offset = (m['offsetDays'] as num?)?.toInt() ?? 0;
    final hh = (m['hour'] as num?)?.toInt() ?? 9;
    final mm = (m['minute'] as num?)?.toInt() ?? 0;
    final day = baseDay.subtract(Duration(days: offset));
    final fire = DateTime(day.year, day.month, day.day, hh, mm);
    if (!fire.isAfter(now)) continue;
    out.add((fire: fire, slot: i));
  }
  return out;
}
