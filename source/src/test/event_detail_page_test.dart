import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:flutter_modular/flutter_modular.dart' as fm;
import 'package:lianji/core/date/day_calculator.dart';
import 'package:lianji/core/services/event_categories_service.dart';
import 'package:lianji/core/services/notification_service.dart';
import 'package:lianji/infra/repositories/day_events_repository.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import 'package:lianji/modules/days_matter/days_matter_controller.dart';
import 'package:lianji/modules/event/event_detail_page.dart';

// ---------------------------------------------------------------------------
// Fake implementations (mirrors days_matter_controller_test.dart pattern)
// ---------------------------------------------------------------------------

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

class FakeEventCategoriesService extends EventCategoriesService {
  FakeEventCategoriesService() : super();

  static const _colorMap = {
    'life': '#16a34a',
    'work': '#3b82f6',
    'memorial': '#f97316',
  };

  static const _iconMap = {
    'life': 'home',
    'work': 'work',
    'memorial': 'cake',
  };

  @override
  String colorHexFor(String categoryId) =>
      _colorMap[categoryId] ?? '#6366f1';

  @override
  String iconNameFor(String categoryId) =>
      _iconMap[categoryId] ?? 'event';

  @override
  Future<void> ensureLoaded() async {}
}

class FakeNotificationService extends NotificationService {
  @override
  Future<void> cancelForEvent(String eventId) async {}

  @override
  Future<void> ensureInitialized() async {}

  @override
  Future<void> consumeLaunchNotification() async {}

  @override
  set onOpenEventFromNotification(void Function(String)? f) {}

  @override
  Future<bool> syncEventSchedule(DayEvent event, {required bool masterEnabled}) async => true;
}

// ---------------------------------------------------------------------------
// Test helpers
// ---------------------------------------------------------------------------

class _TestModule extends fm.Module {
  final FakeDayEventsRepository _repo;
  final FakeEventCategoriesService _cats;
  final FakeNotificationService _notif;

  _TestModule(this._repo, this._cats, this._notif);

  @override
  void binds(i) {
    i.add<FakeDayEventsRepository>(() => _repo);
    i.add<FakeEventCategoriesService>(() => _cats);
    i.add<FakeNotificationService>(() => _notif);
    i.add<DayEventsRepository>(() => _repo);
    i.add<EventCategoriesService>(() => _cats);
    i.add<NotificationService>(() => _notif);
  }
}

/// Returns UTC midnight for the current date (deterministic across timezones).
DateTime _utcToday() => DateTime.utc(
  DateTime.now().year,
  DateTime.now().month,
  DateTime.now().day,
);

/// Returns ISO8601 UTC date string [days] from today.
String _isoDaysFromNow(int days) =>
    _utcToday().add(Duration(days: days)).toIso8601String();

/// Wraps [child] with full dependency injection for EventDetailPage tests.
Widget buildTestableWidget({
  required Widget child,
  required FakeDayEventsRepository repo,
  required FakeEventCategoriesService cats,
  required FakeNotificationService notif,
  DaysMatterController? controller,
}) {
  if (controller != null) {
    Get.put<DaysMatterController>(controller);
  }

  return fm.ModularApp(
    module: _TestModule(repo, cats, notif),
    child: GetMaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      fallbackLocale: const Locale('en'),
      home: child,
    ),
  );
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  late FakeDayEventsRepository fakeRepo;
  late FakeEventCategoriesService fakeCats;
  late FakeNotificationService fakeNotif;
  late DaysMatterController controller;

  DayEvent makeEvent({
    required String id,
    required String title,
    required String date,
    String category = 'life',
    String type = DayEventType.countdown,
    Map<String, dynamic>? reminderJson,
  }) {
    return DayEvent(
      id: id,
      title: title,
      date: date,
      category: category,
      type: type,
      color: null,
      reminderJson: reminderJson,
    );
  }

  setUp(() {
    fakeRepo = FakeDayEventsRepository();
    fakeCats = FakeEventCategoriesService();
    fakeNotif = FakeNotificationService();
    controller = DaysMatterController(fakeRepo, fakeCats);
  });

  tearDown(() {
    Get.reset();
  });

  group('EventDetailPage — rendering', () {
    testWidgets('displays event title in page', (tester) async {
      final event = makeEvent(
        id: 'e1',
        title: 'My Birthday',
        date: _isoDaysFromNow(30),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Birthday'), findsWidgets);
    });

    testWidgets('displays countdown days for future date', (tester) async {
      final event = makeEvent(
        id: 'e1',
        title: 'Future Event',
        date: _isoDaysFromNow(10),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      // Days display contains "10" for 10 days out
      expect(find.textContaining('10'), findsWidgets);
    });

    testWidgets('contains ListView with meta information', (tester) async {
      final event = makeEvent(
        id: 'e1',
        title: 'Test Event',
        date: _isoDaysFromNow(5),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ListView), findsOneWidget);
    });

    testWidgets('renders countdown type event', (tester) async {
      final event = makeEvent(
        id: 'e1',
        title: 'Countdown Event',
        date: _isoDaysFromNow(7),
        type: DayEventType.countdown,
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailPage), findsOneWidget);
    });

    testWidgets('renders countup type event', (tester) async {
      final event = makeEvent(
        id: 'e1',
        title: 'Elapsed Event',
        date: _isoDaysFromNow(-3),
        type: DayEventType.countup,
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailPage), findsOneWidget);
    });

    testWidgets('displays reminder list tile', (tester) async {
      final event = makeEvent(
        id: 'e1',
        title: 'Reminded Event',
        date: _isoDaysFromNow(14),
        reminderJson: {
          'enabled': true,
          'type': 'yearly',
          'time': '09:00',
          'advanceDays': 1,
        },
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ListTile), findsWidgets);
    });

    testWidgets('has edit button in app bar', (tester) async {
      final event = makeEvent(
        id: 'e1',
        title: 'Editable Event',
        date: _isoDaysFromNow(5),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    });

    testWidgets('has delete button in app bar', (tester) async {
      final event = makeEvent(
        id: 'e1',
        title: 'Deletable Event',
        date: _isoDaysFromNow(5),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    });

    testWidgets('shows milestone badge when event is exactly at milestone distance', (tester) async {
      // 7 days is a standard milestone
      final event = makeEvent(
        id: 'm1',
        title: 'Milestone Event',
        date: _isoDaysFromNow(7),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      // Trophy icon should appear for milestone events
      expect(find.byIcon(Icons.emoji_events), findsOneWidget);
      // Badge label should show "7d"
      expect(find.text('7d'), findsOneWidget);
    });

    testWidgets('shows milestone badge for 100-day milestone', (tester) async {
      final event = makeEvent(
        id: 'm2',
        title: 'Hundred Day Event',
        date: _isoDaysFromNow(100),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.emoji_events), findsOneWidget);
      expect(find.text('100d'), findsOneWidget);
    });

    testWidgets('shows milestone badge for 365-day milestone', (tester) async {
      final event = makeEvent(
        id: 'm3',
        title: 'One Year Event',
        date: _isoDaysFromNow(365),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.emoji_events), findsOneWidget);
      // 365 days shows as "1y"
      expect(find.text('1y'), findsOneWidget);
    });

    testWidgets('does not show milestone badge when not at milestone distance', (tester) async {
      // 5 days is NOT a milestone
      final event = makeEvent(
        id: 'n1',
        title: 'Non-Milestone Event',
        date: _isoDaysFromNow(5),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      // Trophy icon should NOT appear for non-milestone events
      expect(find.byIcon(Icons.emoji_events), findsNothing);
    });

    testWidgets('does not show milestone badge for today (d=0)', (tester) async {
      final event = makeEvent(
        id: 't1',
        title: 'Today Event',
        date: _isoDaysFromNow(0),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailPage(event: event),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      // Today is not a milestone, so no badge
      expect(find.byIcon(Icons.emoji_events), findsNothing);
    });
  });

  group('EventDetailByIdPage — event lookup', () {
    testWidgets('shows event detail after loading when event exists', (tester) async {
      final event = makeEvent(
        id: 'lookup-e1',
        title: 'Lookup Test',
        date: _isoDaysFromNow(100),
      );
      fakeRepo.seed([event]);

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailByIdPage(eventId: 'lookup-e1'),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lookup Test'), findsWidgets);
    });

    testWidgets('shows not found when event id does not exist', (tester) async {
      fakeRepo.seed([]);

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventDetailByIdPage(eventId: 'nonexistent-id'),
          repo: fakeRepo,
          cats: fakeCats,
          notif: fakeNotif,
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EventDetailPage), findsNothing);
    });
  });
}
