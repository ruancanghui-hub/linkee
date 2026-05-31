import 'package:flutter_test/flutter_test.dart';
import 'package:lianji/core/date/day_calculator.dart';
import 'package:lianji/core/today/today_summary.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';

DayEvent _e({
  required String id,
  required String title,
  required String isoDate,
  String type = DayEventType.countdown,
  String category = DayEventCategory.life,
  bool? pinned,
}) {
  return DayEvent(
    id: id,
    title: title,
    date: isoDate,
    category: category,
    type: type,
    isPinned: pinned,
  );
}

String _iso(DateTime d) {
  final l = d.toLocal();
  return DateTime.utc(l.year, l.month, l.day).toIso8601String();
}

void main() {
  final ref = DateTime(2026, 5, 10);

  test('includes countdown today and +7, excludes +8', () {
    final list = buildTodaySummary(
      [
        _e(id: 'a', title: 'T0', isoDate: _iso(ref)),
        _e(id: 'b', title: 'T7', isoDate: _iso(ref.add(const Duration(days: 7)))),
        _e(id: 'c', title: 'T8', isoDate: _iso(ref.add(const Duration(days: 8)))),
      ],
      referenceDay: ref,
    );
    expect(list.map((e) => e.id), ['a', 'b']);
  });

  test('excludes countup', () {
    final list = buildTodaySummary(
      [
        _e(
          id: 'u',
          title: 'Up',
          isoDate: _iso(ref),
          type: DayEventType.countup,
        ),
        _e(id: 'd', title: 'Down', isoDate: _iso(ref)),
      ],
      referenceDay: ref,
    );
    expect(list.map((e) => e.id), ['d']);
  });

  test('pinned sorts before same-day distance', () {
    final list = buildTodaySummary(
      [
        _e(id: 'far', title: 'Far', isoDate: _iso(ref.add(const Duration(days: 3)))),
        _e(
          id: 'pin',
          title: 'Pin',
          isoDate: _iso(ref.add(const Duration(days: 5))),
          pinned: true,
        ),
      ],
      referenceDay: ref,
    );
    expect(list.first.id, 'pin');
  });

  test('category filter', () {
    final list = buildTodaySummary(
      [
        _e(
          id: 'w',
          title: 'W',
          isoDate: _iso(ref.add(const Duration(days: 1))),
          category: DayEventCategory.work,
        ),
        _e(
          id: 'l',
          title: 'L',
          isoDate: _iso(ref.add(const Duration(days: 1))),
          category: DayEventCategory.life,
        ),
      ],
      categoryId: DayEventCategory.work,
      referenceDay: ref,
    );
    expect(list.map((e) => e.id), ['w']);
  });

  test('excludes past countdown', () {
    final list = buildTodaySummary(
      [
        _e(id: 'past', title: 'Past', isoDate: _iso(ref.subtract(const Duration(days: 1)))),
      ],
      referenceDay: ref,
    );
    expect(list, isEmpty);
  });
}
