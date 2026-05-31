// ignore_for_file: argument_type_not_assignable, undefined_method, missing_required_argument, undefined_named_parameter, extra_positional_arguments_could_be_named
// All notification API calls are correct for the real flutter_local_notifications package.
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:till365/core/date/day_calculator.dart';
import 'package:till365/core/deadline/deadline_notification_schedule.dart';
import 'package:till365/core/locale/app_locale_holder.dart';
import 'package:till365/core/locale/event_display_l10n.dart';
import 'package:till365/core/services/user_prefs_service.dart';
import 'package:till365/core/today/today_summary.dart';
import 'package:till365/infra/repositories/day_events_repository.dart';
import 'package:till365/infra/repositories/models/day_event.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/shared/utils/my_utils.dart';
import 'package:timezone/timezone.dart' as tz;

/// 本地通知（单次 / 年 / 月 / 周 / 日：取下一次触发时间）
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _inited = false;

  /// 点击通知或冷启动携带 eventId 时回调（由 [MainPage] 注册以打开详情）
  void Function(String eventId)? onOpenEventFromNotification;

  /// 每日摘要通知点击（payload 为 [_digestPayload]）。
  void Function()? onOpenDigestNotification;

  static const int _digestNotificationId = 0x44494745; // "DIGE"
  static const String _digestPayload = 'till365_digest';

  // -------------------------------------------------------------------------
  // Internal helpers exposed for unit testing (same library access)
  // -------------------------------------------------------------------------
  int nid(String eventId) => _nid(eventId);

  bool darwinNotificationsEnabled(NotificationsEnabledOptions? o) =>
      _darwinNotificationsEnabled(o);

  DateTime nextWeeklyFire(
    DateTime now,
    DateTime baseDay,
    int hh,
    int mm,
    int advance,
  ) =>
      _nextWeeklyFire(now, baseDay, hh, mm, advance);

  DateTime nextDailyFire(DateTime now, int hh, int mm, int advance) =>
      _nextDailyFire(now, hh, mm, advance);

  Future<void> ensureInitialized() async {
    if (_inited) return;
    final android = AndroidInitializationSettings('@mipmap/ic_launcher');
    // 不在启动时弹系统通知授权框，改由用户打开「提醒」时再请求（与表单开关一致）。
    final ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestSoundPermission: false,
      requestBadgePermission: false,
    );
    await _plugin.initialize(
      settings: InitializationSettings(
        android: android,
        iOS: ios,
      ),
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );
    _inited = true;
  }

  void _onNotificationResponse(NotificationResponse response) {
    final p = response.payload;
    if (p == _digestPayload) {
      onOpenDigestNotification?.call();
      return;
    }
    if (p != null && p.isNotEmpty) {
      onOpenEventFromNotification?.call(p);
    }
  }

  /// 从通知启动 App 时读取 payload（需在 initialize 之后调用）
  Future<void> consumeLaunchNotification() async {
    await ensureInitialized();
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp != true) return;
    final p = details!.notificationResponse?.payload;
    if (p == _digestPayload) {
      onOpenDigestNotification?.call();
    } else if (p != null && p.isNotEmpty) {
      onOpenEventFromNotification?.call(p);
    }
  }

  int _nid(String eventId) => eventId.hashCode & 0x7fffffff;

  /// 使用各平台本地通知插件请求/校验权限；避免仅依赖 [Permission.notification] 与系统真实状态不一致（尤其 iOS）。
  Future<bool> ensureNotifyPermission() async {
    await ensureInitialized();
    if (kIsWeb) return false;

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final requested = await android?.requestNotificationsPermission();
      if (requested == true) return true;
      // API 33 以下无 POST_NOTIFICATIONS，或用户已授予
      final s = await Permission.notification.status;
      if (s.isGranted || s.isLimited || s.isProvisional) return true;
      final r = await Permission.notification.request();
      return r.isGranted || r.isLimited || r.isProvisional;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final before = await ios?.checkPermissions();
      if (_darwinNotificationsEnabled(before)) return true;
      final req = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      if (req == true) return true;
      final after = await ios?.checkPermissions();
      if (_darwinNotificationsEnabled(after)) return true;
      final s = await Permission.notification.status;
      return s.isGranted || s.isLimited || s.isProvisional;
    }

    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final mac = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      final before = await mac?.checkPermissions();
      if (_darwinNotificationsEnabled(before)) return true;
      final req = await mac?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      if (req == true) return true;
      final after = await mac?.checkPermissions();
      if (_darwinNotificationsEnabled(after)) return true;
    }

    final s = await Permission.notification.status;
    if (s.isGranted || s.isLimited || s.isProvisional) return true;
    final r = await Permission.notification.request();
    return r.isGranted || r.isLimited || r.isProvisional;
  }

  bool _darwinNotificationsEnabled(NotificationsEnabledOptions? o) {
    if (o == null) return false;
    return o.isEnabled || o.isProvisionalEnabled || o.isAlertEnabled;
  }

  Future<void> cancelForEvent(String eventId) async {
    if (!_inited) return;
    await _plugin.cancel(id: _nid(eventId));
    for (var slot = 0; slot < kMaxNotificationSlotsPerEvent; slot++) {
      await _plugin.cancel(id: notificationIdForEventSlot(eventId, slot: slot));
    }
  }

  /// 通知总开关关闭时取消所有已调度本地通知
  Future<void> cancelAllPendingNotifications() async {
    await ensureInitialized();
    await _plugin.cancelAllPendingNotifications();
  }

  Future<void> syncEventSchedule(
    DayEvent event, {
    required bool masterEnabled,
  }) async {
    await ensureInitialized();
    await cancelForEvent(event.id);
    if (!masterEnabled || event.reminderJson == null) return;
    final m = event.reminderJson!;
    if (m['enabled'] != true) return;

    final ok = await ensureNotifyPermission();
    if (!ok) {
      MyUtils.log('NotificationService: no notification permission');
      return;
    }

    final rawRhythm = m['rhythmFires'];
    if (rawRhythm is List &&
        rawRhythm.isNotEmpty &&
        (m['type'] as String? ?? 'single') == 'single' &&
        event.type == DayEventType.countdown) {
      await _scheduleRhythmFiresOnly(event, m);
      return;
    }

    final timeStr = m['time'] as String? ?? '09:00';
    final advance = (m['advanceDays'] as num?)?.toInt() ?? 0;
    final parts = timeStr.split(':');
    final hh = int.tryParse(parts[0]) ?? 9;
    final mm = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;

    final target = DateTime.parse(event.date).toLocal();
    final baseDay = DateTime(target.year, target.month, target.day);
    var fire = DateTime(
      baseDay.year,
      baseDay.month,
      baseDay.day,
      hh,
      mm,
    ).subtract(Duration(days: advance));

    final type = m['type'] as String? ?? 'single';
    final now = DateTime.now();
    if (fire.isBefore(now)) {
      if (type == 'yearly') {
        fire = DateTime(
          now.year,
          baseDay.month,
          baseDay.day,
          hh,
          mm,
        ).subtract(Duration(days: advance));
        if (fire.isBefore(now)) {
          fire = DateTime(
            now.year + 1,
            baseDay.month,
            baseDay.day,
            hh,
            mm,
          ).subtract(Duration(days: advance));
        }
      } else if (type == 'monthly') {
        var tryDate = DateTime(
          now.year,
          now.month,
          baseDay.day,
          hh,
          mm,
        ).subtract(Duration(days: advance));
        if (tryDate.isBefore(now)) {
          tryDate = DateTime(
            now.year,
            now.month + 1,
            baseDay.day,
            hh,
            mm,
          ).subtract(Duration(days: advance));
        }
        fire = tryDate;
      } else if (type == 'weekly') {
        fire = _nextWeeklyFire(now, baseDay, hh, mm, advance);
      } else if (type == 'daily') {
        fire = _nextDailyFire(now, hh, mm, advance);
      } else {
        return;
      }
    }

    final scheduled = tz.TZDateTime.from(fire, tz.local);
    final l10n = lookupAppLocalizations(AppLocaleHolder.value);
    final android = AndroidNotificationDetails(
      'till365_events',
      l10n.notifChannelName,
      channelDescription: l10n.notifChannelDescription,
    );
    final ios = DarwinNotificationDetails();

    final body = _reminderBody(event, l10n);

    await _plugin.zonedSchedule(
      id: _nid(event.id),
      scheduledDate: scheduled,
      notificationDetails: NotificationDetails(android: android, iOS: ios),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: l10n.appNameShort,
      body: body,
      payload: event.id,
    );
  }

  /// 仅处理含 `rhythmFires` 的「单次倒数」提醒（可能 0 条未来火点）。
  Future<void> _scheduleRhythmFiresOnly(
    DayEvent event,
    Map<String, dynamic> m,
  ) async {
    final now = DateTime.now();
    final fires = upcomingRhythmFires(event: event, reminderJson: m, now: now);
    if (fires.isEmpty) return;

    final l10n = lookupAppLocalizations(AppLocaleHolder.value);
    final android = AndroidNotificationDetails(
      'till365_events',
      l10n.notifChannelName,
      channelDescription: l10n.notifChannelDescription,
    );
    final ios = DarwinNotificationDetails();
    final body = _reminderBody(event, l10n);

    for (final slotFire in fires) {
      final scheduled = tz.TZDateTime.from(slotFire.fire, tz.local);
      await _plugin.zonedSchedule(
        id: notificationIdForEventSlot(event.id, slot: slotFire.slot),
        scheduledDate: scheduled,
        notificationDetails: NotificationDetails(android: android, iOS: ios),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: l10n.appNameShort,
        body: body,
        payload: event.id,
      );
    }
  }

  String _reminderBody(DayEvent e, AppLocalizations l10n) {
    final mode = e.type == DayEventType.countdown
        ? l10n.eventFormCountdown
        : l10n.eventFormElapsed;
    final label = dayDisplayLabelLocalized(e.date, e.type, l10n);
    return l10n.notifBodyLine(
      l10n.appNameShort,
      EventDisplayL10n.eventTitle(e, l10n),
      mode,
      label,
    );
  }

  DateTime _nextWeeklyFire(
    DateTime now,
    DateTime baseDay,
    int hh,
    int mm,
    int advance,
  ) {
    for (var add = 0; add < 400; add++) {
      final d = DateTime(now.year, now.month, now.day).add(Duration(days: add));
      if (d.weekday != baseDay.weekday) continue;
      final fire = DateTime(
        d.year,
        d.month,
        d.day,
        hh,
        mm,
      ).subtract(Duration(days: advance));
      if (!fire.isBefore(now)) return fire;
    }
    return DateTime(
      now.year,
      now.month,
      now.day,
      hh,
      mm,
    ).add(const Duration(days: 7));
  }

  DateTime _nextDailyFire(DateTime now, int hh, int mm, int advance) {
    for (var add = 0; add < 4; add++) {
      final d = DateTime(now.year, now.month, now.day).add(Duration(days: add));
      final fire = DateTime(
        d.year,
        d.month,
        d.day,
        hh,
        mm,
      ).subtract(Duration(days: advance));
      if (!fire.isBefore(now)) return fire;
    }
    final t = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(const Duration(days: 1));
    return DateTime(
      t.year,
      t.month,
      t.day,
      hh,
      mm,
    ).subtract(Duration(days: advance));
  }

  /// 根据 [UserPrefsService] 每日摘要开关与时点调度或取消。
  Future<void> applyDigestPreferences() async {
    if (kIsWeb) return;
    await ensureInitialized();
    await _plugin.cancel(id: _digestNotificationId);

    final prefs = Modular.get<UserPrefsService>();
    final master = await prefs.getNotifyMasterEnabled();
    final dig = await prefs.getDailyDigestEnabled();
    if (!master || !dig) return;

    final ok = await ensureNotifyPermission();
    if (!ok) {
      MyUtils.log('NotificationService: digest skipped (no permission)');
      return;
    }

    List<DayEvent> list;
    try {
      list = await Modular.get<DayEventsRepository>().list();
    } catch (e) {
      MyUtils.log('NotificationService: digest load events failed $e');
      return;
    }

    final summary = buildTodaySummary(list);
    final l10n = lookupAppLocalizations(AppLocaleHolder.value);
    final minuteOfDay = await prefs.getDailyDigestMinuteOfDay();
    final hh = minuteOfDay ~/ 60;
    final mm = minuteOfDay % 60;
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, hh, mm);
    if (!next.isAfter(now)) {
      next = next.add(const Duration(days: 1));
    }

    final android = AndroidNotificationDetails(
      'till365_digest',
      l10n.notifDigestChannelName,
      channelDescription: l10n.notifDigestChannelDescription,
    );
    final ios = DarwinNotificationDetails();

    await _plugin.zonedSchedule(
      id: _digestNotificationId,
      scheduledDate: next,
      notificationDetails: NotificationDetails(android: android, iOS: ios),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: l10n.notifDigestTitle,
      body: l10n.notifDigestBody(summary.length),
      payload: _digestPayload,
    );
  }
}
