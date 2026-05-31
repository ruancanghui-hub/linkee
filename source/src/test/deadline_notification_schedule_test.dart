import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/date/day_calculator.dart';
import 'package:lianji/core/deadline/deadline_notification_schedule.dart';
import 'package:lianji/core/deadline/deadline_rhythm_template.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';

void main() {
  test('upcomingRhythmFires skips past fires, stable slot index', () {
    final event = DayEvent(
      id: 'e1',
      title: 'Due',
      date: DateTime.utc(2026, 5, 20).toIso8601String(),
      category: DayEventCategory.life,
      type: DayEventType.countdown,
      reminderJson: {
        'enabled': true,
        'type': 'single',
        'time': '09:00',
        'advanceDays': 0,
        ...DeadlineRhythmTemplate.buildReminderPatch(
          defaultTime: const TimeOfDay(hour: 9, minute: 0),
        ),
      },
    );
    final now = DateTime(2026, 5, 18, 10, 0);
    final fires = upcomingRhythmFires(
      event: event,
      reminderJson: event.reminderJson!,
      now: now,
    );
    // May 18: offset 7 -> May 13 (past), 3 -> May 17 (past), 1 -> May 19 @9 (future), 0 -> May 20 @9
    expect(fires.length, 2);
    expect(fires[0].slot, 2);
    expect(fires[0].fire, DateTime(2026, 5, 19, 9, 0));
    expect(fires[1].slot, 3);
    expect(fires[1].fire, DateTime(2026, 5, 20, 9, 0));
  });

  test('notificationIdForEventSlot slot 0 matches legacy single id', () {
    const id = 'abc';
    final legacy = id.hashCode & 0x7fffffff;
    expect(notificationIdForEventSlot(id, slot: 0), legacy);
  });
}
