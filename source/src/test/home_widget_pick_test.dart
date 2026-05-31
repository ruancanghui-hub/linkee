import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/date/day_calculator.dart';
import 'package:lianji/core/prefs/widget_display_mode.dart';
import 'package:lianji/core/services/home_widget_sync_service.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';

DayEvent _cd({
  required String id,
  required String iso,
  bool pinned = false,
}) {
  return DayEvent(
    id: id,
    title: id,
    date: iso,
    category: DayEventCategory.life,
    type: DayEventType.countdown,
    isPinned: pinned,
  );
}

String _isoDaysFromToday(int days) {
  final t = DateTime.now();
  final d = DateTime(t.year, t.month, t.day).add(Duration(days: days));
  return DateTime.utc(d.year, d.month, d.day).toIso8601String();
}

void main() {
  test('pickFeatured todayWindowFirst prefers pinned in window', () {
    final events = [
      _cd(id: 'a', iso: _isoDaysFromToday(3)),
      _cd(id: 'b', iso: _isoDaysFromToday(2), pinned: true),
    ];
    final picked = pickFeaturedEvent(events, WidgetDisplayMode.todayWindowFirst);
    expect(picked?.id, 'b');
  });

  test('pickFeatured nearestDeadline picks smallest positive gap', () {
    final events = [
      _cd(id: 'far', iso: _isoDaysFromToday(30)),
      _cd(id: 'near', iso: _isoDaysFromToday(4)),
    ];
    final picked = pickFeaturedEvent(events, WidgetDisplayMode.nearestDeadline);
    expect(picked?.id, 'near');
  });
}
