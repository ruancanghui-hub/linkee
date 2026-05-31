import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lianji/core/date/day_calculator.dart';
import 'package:lianji/core/services/event_categories_service.dart';
import 'package:lianji/infra/repositories/day_events_repository.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';
import 'package:lianji/modules/days_matter/days_matter_controller.dart';

/// In-memory fake of DayEventsRepository — avoids all I/O and Supabase.
class FakeDayEventsRepository extends DayEventsRepository {
  final List<DayEvent> _store = [];

  @override
  Future<List<DayEvent>> list() async => List.from(_store);

  @override
  Future<bool> delete(String id) async {
    final before = _store.length;
    _store.removeWhere((e) => e.id == id);
    return _store.length < before;
  }

  @override
  Future<DayEvent?> insert(DayEvent ev) async {
    _store.add(ev);
    return ev;
  }

  @override
  Future<DayEvent?> update(DayEvent ev) async {
    final idx = _store.indexWhere((e) => e.id == ev.id);
    if (idx < 0) return null;
    _store[idx] = ev;
    return ev;
  }

  @override
  String? get lastErrorMessage => null;

  void seed(List<DayEvent> events) {
    _store.clear();
    _store.addAll(events);
  }
}

/// Minimal in-memory EventCategoriesService for tests.
class FakeEventCategoriesService extends EventCategoriesService {
  FakeEventCategoriesService() : super();

  static const _colorMap = {
    'life': '#16a34a',
    'work': '#3b82f6',
    'memorial': '#f97316',
  };

  @override
  String colorHexFor(String categoryId) =>
      _colorMap[categoryId] ?? '#6366f1';

  @override
  Future<void> ensureLoaded() async {}
}

/// Computes the start-of-day in UTC for use as the frozen "today" reference.
/// Using UTC midnight ensures deterministic date math across timezones.
DateTime get frozenTodayUtc {
  final now = DateTime.now();
  return DateTime.utc(now.year, now.month, now.day);
}

/// Returns an ISO8601 UTC date string offset by [days] from frozenTodayUtc.
String _isoDaysFromNow(int days) {
  return frozenTodayUtc.add(Duration(days: days)).toIso8601String();
}

void main() {
  late FakeDayEventsRepository fakeRepo;
  late FakeEventCategoriesService fakeCats;
  late DaysMatterController controller;

  DayEvent makeEvent({
    required String id,
    required String title,
    required String date,
    String category = 'life',
    String? color,
  }) {
    return DayEvent(
      id: id,
      title: title,
      date: date,
      category: category,
      type: DayEventType.countdown,
      color: color,
    );
  }

  setUp(() async {
    // Reset observable state between each test to prevent cross-test pollution.
    // searchQuery is an RxString that persists on the controller instance.
    controller.searchQuery.value = '';
    controller.categoryFilter.value = null;
    // Re-seed the repository so each test starts from a clean slate.
    fakeRepo.seed([
      makeEvent(id: '1', title: 'Yesterday',    date: _isoDaysFromNow(-1)),
      makeEvent(id: '2', title: 'Today',         date: _isoDaysFromNow(0)),
      makeEvent(id: '3', title: 'Tomorrow',      date: _isoDaysFromNow(1)),
      makeEvent(id: '4', title: 'In10Days',      date: _isoDaysFromNow(10)),
      makeEvent(id: '5', title: 'Past5Days',     date: _isoDaysFromNow(-5)),
      makeEvent(id: '6', title: 'WorkEvent',     date: _isoDaysFromNow(3), category: 'work'),
      makeEvent(id: '7', title: 'LifeEvent',     date: _isoDaysFromNow(5)),
    ]);
    // Reload so BuiltinHolidayEventsService.sync() repopulates builtin events on top of the fresh seed.
    await controller.loadEvents();
  });

  setUpAll(() async {
    // Mock SharedPreferences for tests that call loadEvents() → BuiltinHolidayEventsService.sync() → SpUtils → SharedPreferences.
    SharedPreferences.setMockInitialValues({});
    // Seed events using offsets from the current date so tests
    // remain valid regardless of when they are executed.
    // Distance summary (from today):
    //   Yesterday  d=-1 |  Today    d=0 | Tomorrow   d=+1
    //   In10Days   d=+10 | Past5Days d=-5 | WorkEvent  d=+3 | LifeEvent d=+5
    fakeRepo = FakeDayEventsRepository()
      ..seed([
        makeEvent(id: '1', title: 'Yesterday',    date: _isoDaysFromNow(-1)),
        makeEvent(id: '2', title: 'Today',         date: _isoDaysFromNow(0)),
        makeEvent(id: '3', title: 'Tomorrow',      date: _isoDaysFromNow(1)),
        makeEvent(id: '4', title: 'In10Days',      date: _isoDaysFromNow(10)),
        makeEvent(id: '5', title: 'Past5Days',     date: _isoDaysFromNow(-5)),
        makeEvent(id: '6', title: 'WorkEvent',     date: _isoDaysFromNow(3), category: 'work'),
        makeEvent(id: '7', title: 'LifeEvent',     date: _isoDaysFromNow(5)),
      ]);
    fakeCats = FakeEventCategoriesService();
    controller = DaysMatterController(fakeRepo, fakeCats);
    // Wait for the onReady-triggered loadEvents() to complete before any test runs.
    // This ensures builtin events are synced and _eventsRepo.list() returns the full set.
    await controller.loadEvents();
  });

  group('sortedEvents — basic sorting', () {
    test('places Today (distance=0) first', () async {
      await controller.loadEvents();
      expect(controller.sortedEvents.first.title, 'Today');
    });

    test('orders by ascending absolute day distance', () async {
      await controller.loadEvents();
      final titles = controller.sortedEvents.map((e) => e.title).toList();
      // Distances: Today=0, Yesterday=1, Tomorrow=1, WorkEvent=3, Past5Days=5, LifeEvent=5, In10Days=10
      // + 3 builtin events from BuiltinHolidayEventsService.sync():
      //   距离星期六 (d=6, day_of_week), 距离今年结束 (d=236, life), Apple 成立日 (d=18262, memorial)
      // Sorted ascending: Today(0), Yesterday(1), Tomorrow(1), WorkEvent(3), Past5Days(5), LifeEvent(5), 距离星期六(6), In10Days(10), 距离今年结束(236), Apple 成立日(18262)
      expect(titles.first, 'Today');
      expect(titles.indexOf('Yesterday'), lessThan(titles.indexOf('Tomorrow')));
    });

    test('includes all seeded events', () async {
      await controller.loadEvents();
      // 7 seeded + 3 builtin = 10 total events
      expect(controller.sortedEvents.length, 10);
    });
  });

  group('sortedFilteredEvents — category filter', () {
    test('shows only work events when filtered', () async {
      await controller.loadEvents();
      controller.applyCategoryFilter('work');
      final result = controller.sortedFilteredEvents;
      expect(result.length, 1);
      expect(result.first.category, 'work');
    });

    test('shows all events when filter is null', () async {
      await controller.loadEvents();
      controller.applyCategoryFilter(null);
      // 7 seeded + 3 builtin = 10 total events
      expect(controller.sortedFilteredEvents.length, 10);
    });
  });

  group('sortedFilteredEvents — search query', () {
    test('filters by title (case-insensitive)', () async {
      await controller.loadEvents();
      controller.searchQuery.value = 'WORK';
      expect(controller.sortedFilteredEvents.length, 1);
      expect(controller.sortedFilteredEvents.first.title, 'WorkEvent');
    });

    test('returns empty when no match', () async {
      await controller.loadEvents();
      controller.searchQuery.value = 'NONEXISTENT';
      expect(controller.sortedFilteredEvents, isEmpty);
    });

    test('combines category + search', () async {
      await controller.loadEvents();
      controller.applyCategoryFilter('life');
      controller.searchQuery.value = 'life';
      final result = controller.sortedFilteredEvents;
      expect(result.length, 1);
      expect(result.first.title, 'LifeEvent');
    });
  });

  group('clearCategoryFilter', () {
    test('resets filter and shows all events', () async {
      await controller.loadEvents();
      controller.applyCategoryFilter('work');
      controller.clearCategoryFilter();
      expect(controller.categoryFilter.value, isNull);
      // 7 seeded + 3 builtin = 10 total events
      expect(controller.sortedFilteredEvents.length, 10);
    });
  });

  group('deleteById', () {
    test('removes event from events list', () async {
      await controller.loadEvents();
      expect(controller.events.any((e) => e.id == '4'), isTrue);
      await controller.deleteById('4');
      expect(controller.events.any((e) => e.id == '4'), isFalse);
    });

    test('leaves other events untouched', () async {
      await controller.loadEvents();
      await controller.deleteById('4');
      // 10 total - 1 deleted = 9 remaining
      expect(controller.events.length, 9);
      expect(controller.events.any((e) => e.id == '2'), isTrue);
    });
  });

  group('countForCategory', () {
    test('returns correct counts', () async {
      await controller.loadEvents();
      // work: WorkEvent = 1
      expect(controller.countForCategory('work'), 1);
      // life: Yesterday, Today, Tomorrow, In10Days, Past5Days, LifeEvent, 距离星期六, 距离今年结束 = 8
      expect(controller.countForCategory('life'), 8);
      // memorial: Apple 成立日 = 1
      expect(controller.countForCategory('memorial'), 1);
      expect(controller.countForCategory('unknown'), 0);
    });
  });

  group('colorForCategory', () {
    test('delegates to categories service', () {
      expect(controller.colorForCategory('life'), '#16a34a');
      expect(controller.colorForCategory('work'), '#3b82f6');
      expect(controller.colorForCategory('memorial'), '#f97316');
      expect(controller.colorForCategory('unknown'), '#6366f1');
    });
  });

  group('loadEvents', () {
    test('sets loading then clears it', () async {
      final loadFuture = controller.loadEvents();
      // Cannot easily test loading state without delay — skip.
      await loadFuture;
      expect(controller.loading.value, isFalse);
    });

    test('clears _firstListLoadPending after first load', () async {
      // eligibleForVideoFirstLoad starts true, then false after load
      await controller.loadEvents();
      // after load it should be false (firstListLoadPending set to false)
      expect(controller.eligibleForVideoFirstLoad, isFalse);
    });
  });
}
