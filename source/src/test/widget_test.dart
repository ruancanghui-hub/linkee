// Basic app smoke tests — verify core model classes and utilities
// can be instantiated correctly without I/O or system dependencies.
//
// These complement the module-specific tests (day_calculator,
// days_matter_controller, event_detail_page, milestone_controller).

import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';
import 'package:lianji/core/date/day_calculator.dart';

void main() {
  group('DayEvent model', () {
    test('creates countdown event with required fields', () {
      final ev = DayEvent(
        id: 'test-1',
        title: 'Test Event',
        date: '2026-06-01T00:00:00.000Z',
        category: 'life',
        type: DayEventType.countdown,
        color: null,
        reminderJson: null,
      );
      expect(ev.id, 'test-1');
      expect(ev.title, 'Test Event');
      expect(ev.type, DayEventType.countdown);
      expect(ev.category, 'life');
    });

    test('creates countup event with reminder config', () {
      final ev = DayEvent(
        id: 'test-2',
        title: 'Anniversary',
        date: '2020-01-01T00:00:00.000Z',
        category: 'memorial',
        type: DayEventType.countup,
        color: '#f97316',
        reminderJson: {
          'enabled': true,
          'type': 'yearly',
          'time': '09:00',
          'advanceDays': 1,
        },
      );
      expect(ev.type, DayEventType.countup);
      expect(ev.reminderJson?['type'], 'yearly');
      expect(ev.reminderJson?['enabled'], true);
    });

    test('isReminderEnabledInJson returns correct values', () {
      expect(
        DayEvent.isReminderEnabledInJson({'enabled': true, 'type': 'single'}),
        true,
      );
      expect(
        DayEvent.isReminderEnabledInJson({'enabled': false, 'type': 'daily'}),
        false,
      );
      expect(DayEvent.isReminderEnabledInJson(null), false);
      expect(DayEvent.isReminderEnabledInJson({}), false);
    });

    test('copyWith creates modified copy', () {
      final original = DayEvent(
        id: 'orig',
        title: 'Original',
        date: '2026-01-01T00:00:00.000Z',
        category: 'work',
        type: DayEventType.countdown,
        color: null,
        reminderJson: null,
      );
      final modified = original.copyWith(title: 'Modified', category: 'life');
      expect(modified.title, 'Modified');
      expect(modified.category, 'life');
      expect(modified.id, 'orig'); // unchanged
      expect(modified.date, original.date); // unchanged
    });
  });

  group('DayEventCategory', () {
    test('normalizeFromDb returns same value for known categories', () {
      expect(DayEventCategory.normalizeFromDb('life'), 'life');
      expect(DayEventCategory.normalizeFromDb('work'), 'work');
      expect(DayEventCategory.normalizeFromDb('memorial'), 'memorial');
    });

    test('normalizeFromDb normalizes legacy string values', () {
      expect(DayEventCategory.normalizeFromDb('Anniversary'), 'memorial');
      expect(DayEventCategory.normalizeFromDb('Work'), 'work');
      expect(DayEventCategory.normalizeFromDb('Life'), 'life');
      expect(DayEventCategory.normalizeFromDb('Other'), 'life');
    });

    test('normalizeFromDb normalizes empty string to life', () {
      expect(DayEventCategory.normalizeFromDb(''), 'life');
    });

    test('normalizeFromDb passes unknown values through as-is', () {
      // Unknown categories are preserved (not normalized away)
      expect(DayEventCategory.normalizeFromDb('unknown'), 'unknown');
    });

    test('all returns all category keys', () {
      final all = DayEventCategory.all;
      expect(all, contains('life'));
      expect(all, contains('work'));
      expect(all, contains('memorial'));
    });
  });

  group('DayEventType', () {
    test('countdown and countup are distinct string values', () {
      expect(DayEventType.countdown, isNot(DayEventType.countup));
      expect(DayEventType.countdown, 'countdown');
      expect(DayEventType.countup, 'countup');
    });
  });
}
