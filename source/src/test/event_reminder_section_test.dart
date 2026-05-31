import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_modular/flutter_modular.dart' as fm;
import 'package:lianji/core/services/event_categories_service.dart';
import 'package:lianji/core/services/notification_service.dart';
import 'package:lianji/infra/repositories/day_events_repository.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import 'package:lianji/modules/event/event_reminder_section.dart';
import 'package:get/get.dart';

// ---------------------------------------------------------------------------
// Fake implementations (mirrors event_detail_page_test.dart pattern)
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
}

class FakeEventCategoriesService extends EventCategoriesService {
  FakeEventCategoriesService() : super();

  @override
  String colorHexFor(String categoryId) => '#6366f1';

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
// Test module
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

/// Wraps [child] with full dependency injection for EventFormReminderSection tests.
Widget buildTestableWidget({required Widget child}) {
  return fm.ModularApp(
    module: _TestModule(
      FakeDayEventsRepository(),
      FakeEventCategoriesService(),
      FakeNotificationService(),
    ),
    child: GetMaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      fallbackLocale: const Locale('en'),
      home: Scaffold(body: child),
    ),
  );
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  group('EventFormReminderSection — rendering', () {
    testWidgets('reminder off: summary line and configure subtitle are NOT visible', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          child: EventFormReminderSection(
            reminderOn: false,
            reminderType: 'single',
            reminderTime: const TimeOfDay(hour: 9, minute: 0),
            advanceDays: 0,
            syncCalendarAfterSave: false,
            syncRemindersAfterSave: false,
            onReminderSwitchChanged: (_) async {},
            onReminderDetailTap: () {},
            onCalendarSwitchChanged: (_) async {},
            onRemindersSwitchChanged: (_) async {},
            reminderSummaryLine: () => 'Single reminder at 09:00',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // When reminder is off, the detail row should not be shown
      // (its title is the summary line, and subtitle is "Tap to set repeat..." )
      expect(find.text('Single reminder at 09:00'), findsNothing);
      expect(find.text('Tap to set repeat, time, and advance notice.'), findsNothing);
    });

    testWidgets('reminder on: summary line and configure subtitle ARE visible', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          child: EventFormReminderSection(
            reminderOn: true,
            reminderType: 'single',
            reminderTime: const TimeOfDay(hour: 9, minute: 0),
            advanceDays: 0,
            syncCalendarAfterSave: false,
            syncRemindersAfterSave: false,
            onReminderSwitchChanged: (_) async {},
            onReminderDetailTap: () {},
            onCalendarSwitchChanged: (_) async {},
            onRemindersSwitchChanged: (_) async {},
            reminderSummaryLine: () => 'Single reminder at 09:00',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Detail row is visible with summary and configure subtitle
      expect(find.text('Single reminder at 09:00'), findsOneWidget);
      expect(find.text('Tap to set repeat, time, and advance notice.'), findsOneWidget);
    });

    testWidgets('calendar sync label is visible on non-web', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          child: EventFormReminderSection(
            reminderOn: false,
            reminderType: 'single',
            reminderTime: const TimeOfDay(hour: 9, minute: 0),
            advanceDays: 0,
            syncCalendarAfterSave: false,
            syncRemindersAfterSave: false,
            onReminderSwitchChanged: (_) async {},
            onReminderDetailTap: () {},
            onCalendarSwitchChanged: (_) async {},
            onRemindersSwitchChanged: (_) async {},
            reminderSummaryLine: () => 'summary',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Calendar sync switch label — exact English l10n string
      expect(find.text('Add to system calendar after save'), findsOneWidget);
    });

    testWidgets('detail row onTap callback fires', (tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventFormReminderSection(
            reminderOn: true,
            reminderType: 'single',
            reminderTime: const TimeOfDay(hour: 9, minute: 0),
            advanceDays: 0,
            syncCalendarAfterSave: false,
            syncRemindersAfterSave: false,
            onReminderSwitchChanged: (_) async {},
            onReminderDetailTap: () { tapped = true; },
            onCalendarSwitchChanged: (_) async {},
            onRemindersSwitchChanged: (_) async {},
            reminderSummaryLine: () => 'Single reminder at 09:00',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the detail row title
      await tester.tap(find.text('Single reminder at 09:00'));
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets('reminder switch onChanged is called with true', (tester) async {
      bool? changedValue;

      await tester.pumpWidget(
        buildTestableWidget(
          child: EventFormReminderSection(
            reminderOn: false,
            reminderType: 'single',
            reminderTime: const TimeOfDay(hour: 9, minute: 0),
            advanceDays: 0,
            syncCalendarAfterSave: false,
            syncRemindersAfterSave: false,
            onReminderSwitchChanged: (v) async { changedValue = v; },
            onReminderDetailTap: () {},
            onCalendarSwitchChanged: (_) async {},
            onRemindersSwitchChanged: (_) async {},
            reminderSummaryLine: () => 'summary',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the first SwitchListTile (reminder switch)
      final switchTiles = find.byType(SwitchListTile);
      expect(switchTiles, findsWidgets);

      await tester.tap(switchTiles.first);
      await tester.pump();

      expect(changedValue, isTrue);
    });
  });
}
