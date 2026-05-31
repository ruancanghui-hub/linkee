import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:lianji/core/date/day_calculator.dart';
import 'package:lianji/core/locale/app_locale_holder.dart';
import 'package:lianji/core/locale/event_display_l10n.dart';
import 'package:lianji/core/services/event_categories_service.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import 'package:lianji/shared/utils/my_utils.dart';

/// 将 [DayEvent] 写入系统日历（及可选提醒事项）。
/// 首版不持久化系统日历事件 id，编辑/删除不会自动同步。
///
/// - **iOS**：使用原生 EventKit MethodChannel 直写，避免 `add_2_calendar` 在 iOS 17+ 上的问题。
/// - **Android**：沿用 `add_2_calendar` 调起系统界面。
class SystemCalendarExportResult {
  const SystemCalendarExportResult({
    required this.calendarSaved,
    required this.remindersSaved,
    this.errorCode,
  });

  /// 是否成功写入系统「日历」中的日程。
  final bool calendarSaved;

  /// 是否成功写入「提醒事项」应用（仅 iOS 在开启同步时有效）。
  final bool remindersSaved;

  /// 原生返回的错误码，如 `CALENDAR_PERMISSION_DENIED`。
  final String? errorCode;
}

class CalendarExportService {
  /// 通过 Modular 解析，避免在 [AppModule.binds] 中用工厂注册时与 Injector 泛型推断冲突。
  EventCategoriesService get _categories =>
      Modular.get<EventCategoriesService>();

  static const MethodChannel _iosChannel =
      MethodChannel('till365/calendar_export');

  /// 在用户打开「保存后加入系统日历」时提前请求日历权限（iOS/macOS 需 EventKit；Android 多为 Intent 调起，一般无需读写权限）。
  Future<bool> ensureCalendarAccessForPreflight() async {
    if (kIsWeb) return true;
    if (defaultTargetPlatform == TargetPlatform.android) {
      return true;
    }
    const Permission perm = Permission.calendarWriteOnly;
    var s = await perm.status;
    if (s.isGranted || s.isLimited) return true;
    s = await perm.request();
    return s.isGranted || s.isLimited;
  }

  /// 在用户打开「同时写入提醒事项」时预请求提醒权限（仅 iOS 有效）。
  Future<bool> ensureRemindersAccessForPreflight() async {
    if (kIsWeb) return true;
    if (defaultTargetPlatform != TargetPlatform.iOS) return true;
    var s = await Permission.reminders.status;
    if (s.isGranted || s.isLimited) return true;
    s = await Permission.reminders.request();
    return s.isGranted || s.isLimited;
  }

  /// 写入系统日历；[syncReminders] 仅在 iOS 上尝试同步「提醒事项」应用。
  Future<SystemCalendarExportResult> addDayEventToSystemCalendar(
    DayEvent event, {
    bool syncReminders = false,
  }) async {
    try {
      if (kIsWeb) {
        return const SystemCalendarExportResult(
          calendarSaved: false,
          remindersSaved: false,
          errorCode: 'UNSUPPORTED',
        );
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return await _exportIos(event, syncReminders: syncReminders);
      }
      return await _exportAndroid(event);
    } catch (e, st) {
      MyUtils.log('CalendarExportService.addDayEventToSystemCalendar: $e $st');
      return const SystemCalendarExportResult(
        calendarSaved: false,
        remindersSaved: false,
        errorCode: 'EXCEPTION',
      );
    }
  }

  Future<SystemCalendarExportResult> _exportIos(
    DayEvent event, {
    required bool syncReminders,
  }) async {
    final map = await _iosExportMap(event, syncReminders: syncReminders);
    final raw = await _iosChannel.invokeMethod<dynamic>('export', map);
    if (raw is! Map) {
      return const SystemCalendarExportResult(
        calendarSaved: false,
        remindersSaved: false,
        errorCode: 'BAD_RESPONSE',
      );
    }
    final m = Map<String, dynamic>.from(raw);
    return SystemCalendarExportResult(
      calendarSaved: m['calendarSaved'] == true,
      remindersSaved: m['remindersSaved'] == true,
      errorCode: m['errorCode'] as String?,
    );
  }

  Future<SystemCalendarExportResult> _exportAndroid(DayEvent event) async {
    final start = _localDateOnly(event.date);
    final end = start.add(const Duration(days: 1));
    final l10n = lookupAppLocalizations(AppLocaleHolder.value);
    await _categories.ensureLoaded();
    final mode = event.type == DayEventType.countup
        ? l10n.eventFormElapsed
        : l10n.eventFormCountdown;
    final catLabel = EventDisplayL10n.categoryLabel(
      event.category,
      l10n,
      _categories,
    );
    final desc = l10n.calExportNotesLine(
      l10n.appNameShort,
      mode,
      catLabel,
    );
    final recurrence = _recurrenceFromReminder(event.reminderJson);
    final calEvent = Event(
      title: EventDisplayL10n.eventTitle(event, l10n),
      description: desc,
      startDate: start,
      endDate: end,
      allDay: true,
      recurrence: recurrence,
    );
    final ok = await Add2Calendar.addEvent2Cal(calEvent);
    return SystemCalendarExportResult(
      calendarSaved: ok,
      remindersSaved: false,
      errorCode: ok ? null : 'ANDROID_FAILED',
    );
  }

  Future<Map<String, dynamic>> _iosExportMap(
    DayEvent event, {
    required bool syncReminders,
  }) async {
    await _categories.ensureLoaded();
    final start = _localDateOnly(event.date);
    final end = start.add(const Duration(days: 1));
    final l10n = lookupAppLocalizations(AppLocaleHolder.value);
    final catLabel = EventDisplayL10n.categoryLabel(
      event.category,
      l10n,
      _categories,
    );
    final mode = event.type == DayEventType.countup
        ? l10n.eventFormElapsed
        : l10n.eventFormCountdown;
    final desc = l10n.calExportNotesLine(
      l10n.appNameShort,
      mode,
      catLabel,
    );

    var reminderHour = 9;
    var reminderMinute = 0;
    final mj = event.reminderJson;
    if (mj != null) {
      final t = mj['time'] as String? ?? '09:00';
      final p = t.split(':');
      reminderHour = int.tryParse(p[0]) ?? 9;
      reminderMinute = p.length > 1 ? (int.tryParse(p[1]) ?? 0) : 0;
    }

    final recurrence = _recurrenceMapForIos(event.reminderJson);
    return <String, dynamic>{
      'title': EventDisplayL10n.eventTitle(event, l10n),
      'notes': desc,
      'startDateMs': start.millisecondsSinceEpoch,
      'endDateMs': end.millisecondsSinceEpoch,
      'allDay': true,
      'syncReminders': syncReminders,
      'reminderHour': reminderHour,
      'reminderMinute': reminderMinute,
      ...?recurrence == null ? null : {'recurrence': recurrence},
    };
  }

  static Map<String, dynamic>? _recurrenceMapForIos(
    Map<String, dynamic>? m,
  ) {
    if (m == null || m['enabled'] != true) return null;
    final t = m['type'] as String? ?? 'single';
    if (t == 'single') return null;
    return <String, dynamic>{'type': t};
  }

  static DateTime _localDateOnly(String isoDate) {
    final d = DateTime.parse(isoDate).toLocal();
    return DateTime(d.year, d.month, d.day);
  }

  /// 与提醒「重复方式」大致对齐；`single` 不重复。
  static Recurrence? _recurrenceFromReminder(Map<String, dynamic>? m) {
    if (m == null || m['enabled'] != true) return null;
    final t = m['type'] as String? ?? 'single';
    switch (t) {
      case 'yearly':
        return Recurrence(frequency: Frequency.yearly);
      case 'monthly':
        return Recurrence(frequency: Frequency.monthly);
      case 'weekly':
        return Recurrence(frequency: Frequency.weekly);
      case 'daily':
        return Recurrence(frequency: Frequency.daily);
      case 'single':
      default:
        return null;
    }
  }
}
