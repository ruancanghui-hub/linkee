import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lianji/core/date/day_calculator.dart';
import 'package:lianji/core/services/builtin_holiday_events_service.dart';
import 'package:lianji/core/services/event_categories_service.dart';
import 'package:lianji/infra/repositories/day_events_repository.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';
import 'package:lianji/modules/days_matter/days_matter_controller.dart';
import 'package:lianji/modules/milestone/milestone_controller.dart';

// Fake repositories and controllers (same pattern as days_matter_controller_test)
class FakeDayEventsRepository extends DayEventsRepository {
  final List<DayEvent> _store = [];

  @override
  Future<List<DayEvent>> list() async => List.from(_store);

  @override
  Future<bool> delete(String id) async {
    _store.removeWhere((e) => e.id == id);
    return true;
  }

  @override
  Future<DayEvent?> insert(DayEvent ev) async {
    _store.add(ev);
    return ev;
  }

  @override
  Future<DayEvent?> update(DayEvent ev) async => ev;

  @override
  String? get lastErrorMessage => null;

  void seed(List<DayEvent> events) {
    _store.clear();
    _store.addAll(events);
  }
}

class FakeEventCategoriesService extends EventCategoriesService {
  FakeEventCategoriesService() : super();

  @override
  String colorHexFor(String categoryId) => '#6366f1';

  @override
  Future<void> ensureLoaded() async {}
}

// The assertions use a Sunday with six days to Saturday and 235 to year-end.
// Keep the built-in calendar and the seeded events on the same local day.
final _reference = DateTime(2026, 5, 10, 12);
String _isoDaysFromNow(int days) => DateTime(
  _reference.year, _reference.month, _reference.day + days,
).toIso8601String();

void bucketTest(String name, Future<void> Function() run) {
  test(name, () => withClock(Clock.fixed(_reference), run));
}

void main() {
  late FakeDayEventsRepository fakeRepo;
  late FakeEventCategoriesService fakeCats;
  late DaysMatterController daysCtrl;
  late MilestoneController mc;

  DayEvent ev(String id, String title, String date, {String category = 'life'}) {
    return DayEvent(
      id: id, title: title, date: date,
      category: category, type: DayEventType.countdown,
    );
  }

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    // Seed events using offsets from the current date so tests
    // remain valid regardless of when they are executed.
    // Relative distances from today:
    //   Yesterday  d=-1 |  Today   d=0 | Tomorrow  d=+1
    //   WeekEnd    d=+6 | NextWeek d=+7 | MonthAway d=+30
    //   MonthPlus  d=+31 | YearAway d=+365 | YearPlus  d=+366
    //   Past       d=-18
    fakeRepo = FakeDayEventsRepository()
      ..seed([
        ev('0', 'Today',      _isoDaysFromNow(0)),      // d=0
        ev('1', 'Yesterday',  _isoDaysFromNow(-1)),     // d=-1 (past)
        ev('2', 'Tomorrow',   _isoDaysFromNow(1)),     // d=1
        ev('3', 'WeekEnd',    _isoDaysFromNow(6)),     // d=6
        ev('4', 'NextWeek',   _isoDaysFromNow(7)),     // d=7
        ev('5', 'MonthAway',  _isoDaysFromNow(30)),    // d=30
        ev('6', 'MonthPlus',  _isoDaysFromNow(31)),    // d=31
        ev('7', 'YearAway',   _isoDaysFromNow(365)),   // d=365
        ev('8', 'YearPlus',   _isoDaysFromNow(366)),   // d=366
        ev('9', 'Past',       _isoDaysFromNow(-18)),    // d=-18 (past)
      ]);
    fakeCats = FakeEventCategoriesService();
    daysCtrl = DaysMatterController(fakeRepo, fakeCats);
    mc = MilestoneController(daysCtrl);
  });

  group('MilestoneController.buckets', () {
    test('has 5 buckets defined', () {
      expect(MilestoneController.buckets.length, 5);
    });

    test('bucket maxDist values are ascending', () {
      for (int i = 1; i < MilestoneController.buckets.length; i++) {
        expect(
          MilestoneController.buckets[i].maxDistInclusive,
          greaterThan(MilestoneController.buckets[i - 1].maxDistInclusive),
        );
      }
    });
  });

  group('MilestoneController.bucketedEvents', () {
    bucketTest('Today bucket: only d=0', () async {
      await daysCtrl.loadEvents();
      final buckets = mc.bucketedEvents;
      expect(buckets[0].map((e) => e.title), ['Today']);
    });

    bucketTest('ThisWeek bucket: 1 < d <= 7', () async {
      await daysCtrl.loadEvents();
      final buckets = mc.bucketedEvents;
      // Labels: "1-7 days" in UI → bucket[1] contains events where 1 < d <= 7
      // Yesterday(d=1), Tomorrow(d=1), WeekEnd(d=6), 距离星期六(d=6), NextWeek(d=7)
      // Within bucket, sorted by distance ascending
      expect(buckets[1].map((e) => e.title),
        ['Yesterday', 'Tomorrow', 'WeekEnd', '距离星期六', 'NextWeek']);
    });

    bucketTest('ThisMonth bucket: 7 < d <= 30', () async {
      await daysCtrl.loadEvents();
      final buckets = mc.bucketedEvents;
      // MonthAway(d=30) + Past(d=18)
      expect(buckets[2].map((e) => e.title), ['Past', 'MonthAway']);
    });

    bucketTest('ThisYear bucket: 30 < d <= 365', () async {
      await daysCtrl.loadEvents();
      final buckets = mc.bucketedEvents;
      // MonthPlus(d=31) + 距离今年结束(d=235) + YearAway(d=365, boundary)
      expect(buckets[3].map((e) => e.title), ['MonthPlus', '距离今年结束', 'YearAway']);
    });

    bucketTest('Later bucket: d > 365', () async {
      await daysCtrl.loadEvents();
      final buckets = mc.bucketedEvents;
      // YearAway(d=365) is not > 365, YearPlus(d=366) is > 365
      // Apple 成立日 (d=18262) also > 365
      expect(buckets[4].map((e) => e.title), ['YearPlus', 'Apple 成立日']);
    });

    bucketTest('buckets are in ascending distance order', () async {
      await daysCtrl.loadEvents();
      final buckets = mc.bucketedEvents;
      for (final bucket in buckets) {
        for (int i = 1; i < bucket.length; i++) {
          final dPrev = daysDistanceFromToday(bucket[i - 1].date);
          final dCurr = daysDistanceFromToday(bucket[i].date);
          expect(dCurr, greaterThanOrEqualTo(dPrev));
        }
      }
    });

    test('named index constants map to correct bucket positions', () {
      // Verify MilestoneBucket.idx* constants align with bucket array indices.
      expect(MilestoneBucket.idxToday, 0);
      expect(MilestoneBucket.idxThisWeek, 1);
      expect(MilestoneBucket.idxThisMonth, 2);
      expect(MilestoneBucket.idxThisYear, 3);
      expect(MilestoneBucket.idxLater, 4);
      // All 5 indices cover all 5 buckets
      expect(MilestoneBucket.idxLater, MilestoneController.buckets.length - 1);
    });

    bucketTest('boundary: d=1 (Tomorrow) is in ThisWeek, not Today', () async {
      await daysCtrl.loadEvents();
      final buckets = mc.bucketedEvents;
      // d=0 → buckets[0], d=1 → buckets[1]
      final todayBucket = buckets[MilestoneBucket.idxToday];
      final thisWeekBucket = buckets[MilestoneBucket.idxThisWeek];
      expect(todayBucket.map((e) => e.title), ['Today']); // d=0 only
      expect(thisWeekBucket.map((e) => e.title).contains('Tomorrow'), isTrue);
    });

    bucketTest('boundary: d=7 (NextWeek) is in ThisWeek, not ThisMonth', () async {
      await daysCtrl.loadEvents();
      final buckets = mc.bucketedEvents;
      // maxDist for ThisWeek bucket = 7 (inclusive), so d=7 stays in bucket[1]
      final thisWeekBucket = buckets[MilestoneBucket.idxThisWeek];
      final thisMonthBucket = buckets[MilestoneBucket.idxThisMonth];
      expect(thisWeekBucket.map((e) => e.title).contains('NextWeek'), isTrue);
      expect(thisMonthBucket.map((e) => e.title).contains('NextWeek'), isFalse);
    });

    bucketTest('boundary: d=30 (MonthAway) is in ThisMonth, not ThisYear', () async {
      await daysCtrl.loadEvents();
      final buckets = mc.bucketedEvents;
      // maxDist for ThisMonth bucket = 30 (inclusive), so d=30 stays in bucket[2]
      final thisMonthBucket = buckets[MilestoneBucket.idxThisMonth];
      final thisYearBucket = buckets[MilestoneBucket.idxThisYear];
      expect(thisMonthBucket.map((e) => e.title).contains('MonthAway'), isTrue);
      expect(thisYearBucket.map((e) => e.title).contains('MonthAway'), isFalse);
    });

    bucketTest('boundary: d=365 (YearAway) is in ThisYear, not Later', () async {
      await daysCtrl.loadEvents();
      final buckets = mc.bucketedEvents;
      // maxDist for ThisYear bucket = 365 (inclusive), so d=365 stays in bucket[3]
      final thisYearBucket = buckets[MilestoneBucket.idxThisYear];
      final laterBucket = buckets[MilestoneBucket.idxLater];
      expect(thisYearBucket.map((e) => e.title).contains('YearAway'), isTrue);
      expect(laterBucket.map((e) => e.title).contains('YearAway'), isFalse);
    });

    bucketTest('empty bucket does not cause errors during bucketing', () async {
      // Use d=0 and d=400 so that after BuiltinHolidayEventsService.sync()
      // adds 3 builtin events (distances 6, 235, 18262), bucket[2] stays empty.
      // Note: nextSaturday (d=6) is skipped if dismissed in SharedPreferences,
      // so we include it directly in the seed to guarantee it exists.
      final nextSat = clock.now();
      final daysUntilSat = (DateTime.saturday - nextSat.weekday) % 7;
      final nextSatDate = DateTime(nextSat.year, nextSat.month, nextSat.day)
          .add(Duration(days: daysUntilSat));
      final nextSatIso = nextSatDate.toIso8601String().split('T').first;

      final sparseRepo = FakeDayEventsRepository()
        ..seed([
          ev('e0', 'OnlyToday', _isoDaysFromNow(0)),
          ev('e1', 'FarFuture', _isoDaysFromNow(400)),
          // Explicitly include nextSaturday so bucket[1] has a deterministic event
          // regardless of BuiltinHolidayEventsService dismissal state.
          DayEvent(
            id: BuiltinHolidayEventsService.nextSaturdayId,
            title: '距离星期六',
            date: nextSatIso,
            category: 'life',
            type: DayEventType.countdown,
          ),
        ]);
      final sparseDaysCtrl = DaysMatterController(sparseRepo, fakeCats);
      await sparseDaysCtrl.loadEvents();
      final buckets = MilestoneController(sparseDaysCtrl).bucketedEvents;
      // Should not throw; empty lists are valid.
      // bucket[0]: d=0 (OnlyToday)
      // bucket[1]: d=distance_of_saturday (from seed)
      // bucket[2]: empty (7 < d ≤ 30 has no events)
      // bucket[3]: d=235 (距离今年结束, from sync)
      // bucket[4]: d=400 (FarFuture) + d=18262 (Apple 成立日, from sync)
      expect(buckets[MilestoneBucket.idxToday].length, 1);
      expect(buckets[MilestoneBucket.idxThisMonth].length, 0); // empty by design
      // Verify no exception thrown during bucketing with empty bucket
      expect(buckets.length, 5);
    });
  });
}
